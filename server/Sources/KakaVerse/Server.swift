import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Vapor

@main
struct VerseServer {
    enum ConfigurationError: Error { case missingServerSecrets }

    static func main() async throws {
        let environment = ProcessInfo.processInfo.environment
        guard let key = environment["GROQ_API_KEY"], !key.isEmpty,
              let gatewayToken = environment["KAKA_GATEWAY_TOKEN"], gatewayToken.utf8.count >= 32,
              gatewayToken != key else { throw ConfigurationError.missingServerSecrets }

        let app = try await Application.make(.detect())
        let session = URLSession(configuration: .ephemeral, delegate: NoRedirects(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        let limits = VerseLimits()
        app.routes.defaultMaxBodySize = "2kb"
        app.post("_v2", "kaka", "verse", "generate") { request async -> Response in
            // Only the authenticated Kaka gateway can supply this internal identity.
            guard let token = request.headers.bearerAuthorization?.token,
                  Self.matches(token, gatewayToken),
                  let rawID = request.headers.first(name: "X-Kaka-User-ID"),
                  let userID = Int64(rawID), userID > 0 else {
                return Self.failure(.forbidden)
            }
            guard let verse = try? request.content.decode(KakaGroqVerse.self), verse.isValid else {
                return Self.failure(.badRequest)
            }
            guard await limits.begin(userID) else { return Self.failure(.tooManyRequests) }
            let response: Response
            do {
                let data = try await verse.generate(using: session, key: key)
                response = Self.json(.ok, data)
            } catch KakaGroqVerse.Issue.busy {
                response = Self.failure(.tooManyRequests)
            } catch {
                // Never return or log the provider request, token, prompt or error body.
                response = Self.failure(.badGateway)
            }
            await limits.end(userID)
            return response
        }
        do {
            try await app.execute()
        } catch {
            try? await app.asyncShutdown()
            throw error
        }
        try await app.asyncShutdown()
    }

    private static func matches(_ candidate: String, _ secret: String) -> Bool {
        guard candidate.utf8.count == secret.utf8.count else { return false }
        var difference: UInt8 = 0
        for (lhs, rhs) in zip(candidate.utf8, secret.utf8) { difference |= lhs ^ rhs }
        return difference == 0
    }

    private static func failure(_ status: HTTPResponseStatus) -> Response {
        json(status, Data("{\"code\":\(status.code),\"result\":null}".utf8))
    }

    private static func json(_ status: HTTPResponseStatus, _ data: Data) -> Response {
        var headers = HTTPHeaders()
        headers.contentType = .json
        headers.replaceOrAdd(name: .cacheControl, value: "no-store")
        return Response(status: status, headers: headers, body: .init(data: data))
    }
}

private actor VerseLimits {
    private var windowStart = ProcessInfo.processInfo.systemUptime
    private var requests = [Int64: Int]()
    private var total = 0
    private var running = Set<Int64>()

    func begin(_ userID: Int64) -> Bool {
        let now = ProcessInfo.processInfo.systemUptime
        if now - windowStart >= 60 {
            windowStart = now
            requests.removeAll()
            total = 0
        }
        guard total < 60, requests[userID, default: 0] < 5,
              running.count < 8, running.insert(userID).inserted else { return false }
        requests[userID, default: 0] += 1
        total += 1
        return true
    }

    func end(_ userID: Int64) {
        running.remove(userID)
    }
}

private final class NoRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
