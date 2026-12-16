import CoreFoundation
import CryptoKit
import Foundation

/// Sends the original V2 contract to the gateway. The account actor owns all session state.
struct KakaRemoteClient: Sendable {
    enum Fault: Error {
        case configuration
        case invalidBody
        case response
        case network
        case rejected(Int)

        var isExpired: Bool {
            if case .rejected(let code) = self { return code == 401 || (40101...40105).contains(code) }
            return false
        }
    }

    struct Configuration: Decodable, Sendable {
        let relayURL: URL
        let publishableKey: String
        // Stable tenant identity keeps existing sessions, drafts and unfinished purchases isolated.
        let scope: String

        static let current: Configuration? = try? load()

        var transferURL: URL {
            relayURL.deletingLastPathComponent().appendingPathComponent("vava-relay", isDirectory: true)
        }

        func workspaceID(for userID: Int64) -> UUID {
            var bytes = Array(Self.digest("\(scope)\u{0}\(userID)").prefix(16))
            bytes[6] = (bytes[6] & 0x0f) | 0x80
            bytes[8] = (bytes[8] & 0x3f) | 0x80
            return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                               bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
        }

        fileprivate static func digest(_ value: String) -> SHA256.Digest {
            SHA256.hash(data: Data(value.utf8))
        }

        private static func load() throws -> Self {
            guard let file = Bundle.main.url(forResource: "KakaService.private", withExtension: "json"),
                  let data = try? Data(contentsOf: file),
                  let value = try? JSONDecoder().decode(Self.self, from: data),
                  KakaRemoteClient.isHTTPS(value.relayURL), value.relayURL.port == nil,
                  value.relayURL.host == "jkabpqpnbskzhwchzplu.supabase.co",
                  value.relayURL.path == "/functions/v1/vava-gateway", value.relayURL.query == nil,
                  value.publishableKey.range(of: #"^sb_publishable_[A-Za-z0-9_-]{25,}$"#, options: .regularExpression) != nil,
                  value.scope.range(of: #"^[0-9a-f]{64}$"#, options: .regularExpression) != nil else {
                throw Fault.configuration
            }
            return value
        }
    }

    struct Service: Sendable {
        let origin: URL
        let appId: String
        let available: Set<String>

        init(_ raw: Any?, scope: String) throws {
            guard let fields = raw as? [String: Any],
                  let address = fields["origin"] as? String, let origin = URL(string: address),
                  KakaRemoteClient.isHTTPS(origin), origin.query == nil, origin.path.isEmpty || origin.path == "/",
                  let appId = fields["appId"] as? String, !appId.isEmpty,
                  let paths = fields["available"] as? [String], paths.contains(KakaV2Path.configOpen.rawValue)
            else { throw Fault.response }
            let digest = Configuration.digest("\(address)\u{0}\(appId)").map { String(format: "%02x", $0) }.joined()
            guard digest == scope else { throw Fault.configuration }
            self.origin = origin
            self.appId = appId
            self.available = Set(paths)
        }
    }

    struct Runtime: Sendable {
        let service: Service
        #if DEBUG
        let reviewCatalog: Bool
        #endif
        let rtcAppID: String
        let messagingAppKey: String?
        let messagingNoticeAccount: String?
        fileprivate let media: MediaDirectory?

        init(startup: [String: Any], scope: String) throws {
            service = try Service(startup["_service"], scope: scope)
            #if DEBUG
            reviewCatalog = KakaRemoteClient.userID(startup["targetFlag"]) == 0
            #endif
            guard let plan = startup["runtimeConfig"] as? [String: Any],
                  let rtc = plan["rtcAppId"] as? String, !rtc.isEmpty,
                  let im = plan["imAppKey"] as? String, !im.isEmpty,
                  let notice = plan["noticeAccount"] as? String, (1...128).contains(notice.utf8.count) else { throw Fault.response }
            rtcAppID = rtc
            messagingAppKey = im
            messagingNoticeAccount = notice
            media = MediaDirectory(startup["cdnDomainConfig"])
        }
    }

    fileprivate struct MediaDirectory: Sendable {
        private let destination: URL
        private let sourceHosts: Set<String>
        private static let fields: Set<String> = [
            "cometGlyph", "spotlightFace", "relayLink", "cometImage", "orbitalStream", "mediaUrl", "fileUrl",
            "photoUrl", "imageUrl", "imgUrl", "coverUrl", "roomCover", "roomAvatar", "stageBackdrop", "bigImgUrl",
            "bgImgUrl", "nebulaCanvas", "nebulaTile", "orbitGlyph", "signalMotion", "giftEffect", "animUrl",
            "voyagerRoute", "minImage", "gifImage", "cipherPortal", "thumbUrl", "thumbnail", "itemSmallImg",
            "consoleBorder", "marqueePanel", "fanWhisper", "tierPortrait", "musicUrl", "nebulaLinks", "photos",
            "nebulaGallery", "mediaList", "photoList", "icon", "avatar", "url", "picUrl", "backgroundImgUrl",
            "giftImg", "giftSmallImg", "giftIcon", "giftSvga", "playUrl", "privateUrl", "headFrame", "cardFrame",
            "chatBubble", "medalImageUrl", "imgUrls", "picList", "avatarUrl", "itemImg", "iconUrl",
            "levelIcon", "clubAvatar", "roomCoverUrl", "leftAvatar", "rightAvatar", "coverImg", "coverVideoUrl"
        ]

        init?(_ raw: Any?) {
            let directory: [String: Any]?
            if let escaped = raw as? String {
                directory = try? KakaRemoteClient.object(Data(escaped.utf8))
            } else {
                directory = raw as? [String: Any]
            }
            guard let address = directory?["defaultCdnUrl"] as? String,
                  let destination = URL(string: address), KakaRemoteClient.isHTTPS(destination),
                  destination.query == nil,
                  let hosts = directory?["needReplaceCdnDomains"] as? [String] else { return nil }
            self.destination = destination
            sourceHosts = Set(hosts.compactMap { value in
                URL(string: value.contains("://") ? value : "https://" + value)?.host?.lowercased()
            })
        }

        func rewrite(_ value: Any, field: String? = nil) -> Any {
            if let object = value as? [String: Any] {
                return Dictionary(uniqueKeysWithValues: object.map { ($0.key, rewrite($0.value, field: $0.key)) })
            }
            if let collection = value as? [Any] { return collection.map { rewrite($0, field: field) } }
            guard let field, Self.fields.contains(field), let string = value as? String,
                  var uri = URLComponents(string: string), let host = uri.host,
                  let scheme = uri.scheme?.lowercased(), scheme == "http" || scheme == "https",
                  sourceHosts.contains(host.lowercased()), uri.user == nil, uri.password == nil,
                  let cdn = URLComponents(url: destination, resolvingAgainstBaseURL: false) else { return value }
            uri.host = cdn.host
            uri.scheme = cdn.scheme
            uri.port = cdn.port
            let prefix = cdn.percentEncodedPath.hasSuffix("/") ? String(cdn.percentEncodedPath.dropLast()) : cdn.percentEncodedPath
            uri.percentEncodedPath = prefix + uri.percentEncodedPath
            return uri.url?.absoluteString ?? string
        }
    }

    let configuration: Configuration
    private let device: String
    private let network: URLSession

    init(device: UUID) throws {
        guard let settings = Configuration.current else { throw Fault.configuration }
        configuration = settings
        self.device = device.uuidString.lowercased()
        let ephemeral = URLSessionConfiguration.ephemeral
        ephemeral.urlCache = nil
        ephemeral.requestCachePolicy = .reloadIgnoringLocalCacheData
        ephemeral.httpShouldSetCookies = false
        ephemeral.httpCookieStorage = nil
        ephemeral.urlCredentialStorage = nil
        network = URLSession(configuration: ephemeral, delegate: RejectRedirects(), delegateQueue: nil)
    }

    func signIn(_ method: KakaAccountStore.Login) async throws -> Data {
        switch method {
        case .email(let email, let password):
            guard KakaAccountStore.validEmail(email), (6...64).contains(password.count) else {
                throw KakaAccountStore.Failure.invalidInput
            }
            return try await gateway(.authEmailLogin(email: email, password: password))
        case let .apple(identityToken, rawNonce, userID, nickname):
            guard !identityToken.isEmpty, !rawNonce.isEmpty, !userID.isEmpty else {
                throw KakaAccountStore.Failure.invalidInput
            }
            return try await gateway(.authAppleLogin(identityToken: identityToken, rawNonce: rawNonce,
                                                     appleUserId: userID, nickname: nickname))
        }
    }

    func gateway(_ request: KakaV2Request, bearer: String? = nil, renewalHint: String? = nil) async throws -> Data {
        try await gateway(request.path.rawValue, body: request.body, bearer: bearer, renewalHint: renewalHint)
    }

    enum Transfer: Sendable {
        case verse(KakaGroqVerse)
        case upload(Data, suffix: String, contentType: String, account: Int64)
        case presence(roomID: Int64)
        case grant
    }

    private func context() throws -> [String: Any] {
        guard let bundle = Bundle.main.bundleIdentifier, !bundle.isEmpty,
              let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              !version.isEmpty else { throw Fault.configuration }
        return [
            "deviceNo": device, "bundleID": bundle, "scope": configuration.scope,
            "appVersion": version,
            "timeZone": TimeZone.current.identifier
        ]
    }

    private func transferRequest(_ path: String, fields: [String: Any], file: Data? = nil,
                                 timeout: TimeInterval) throws -> URLRequest {
        let address = configuration.transferURL.appendingPathComponent(path)
        var request = URLRequest(url: address, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue(configuration.publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        request.setValue(file == nil ? "application/json" : "application/octet-stream", forHTTPHeaderField: "Content-Type")
        var payload = try Self.json(fields)
        if let file {
            guard payload.count < 32768 else { throw Fault.invalidBody }
            payload.append(10)
            payload.append(file)
        }
        request.httpBody = payload
        return request
    }

    func transfer(_ operation: Transfer, bearer: String, legacy: String?) async throws -> Data {
        try Task.checkCancellation()
        var fields = try context()
        fields["bearer"] = bearer
        let request: URLRequest
        switch operation {
        case .verse(let verse):
            guard verse.isValid else { throw Fault.invalidBody }
            fields.merge(verse.options) { original, _ in original }
            request = try transferRequest("verse", fields: fields, timeout: 60)
        case let .upload(data, suffix, contentType, account):
            fields["account"] = String(account)
            fields["suffix"] = suffix
            fields["contentType"] = contentType
            request = try transferRequest("upload", fields: fields, file: data, timeout: 120)
        case .presence(let roomID):
            guard roomID > 0 else { throw Fault.invalidBody }
            fields["roomId"] = String(roomID)
            fields["legacyToken"] = legacy
            request = try transferRequest("presence", fields: fields, timeout: 50)
        case .grant:
            request = try transferRequest("grant", fields: fields, timeout: 100)
        }
        return try await send(request)
    }

    func presenceSocket(ticket: String) throws -> URLSessionWebSocketTask {
        let endpoint = configuration.transferURL.appendingPathComponent("presence")
        guard (64...8192).contains(ticket.utf8.count),
              ticket.range(of: #"[^A-Za-z0-9_-]"#, options: .regularExpression) == nil,
              var parts = URLComponents(url: endpoint, resolvingAgainstBaseURL: false),
              parts.scheme == "https", parts.path == "/functions/v1/vava-relay/presence",
              parts.query == nil else { throw Fault.response }
        parts.scheme = "wss"
        guard let address = parts.url, address.host == configuration.relayURL.host else { throw Fault.configuration }
        var request = URLRequest(url: address, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 40)
        request.setValue(configuration.publishableKey, forHTTPHeaderField: "apikey")
        request.setValue(ticket, forHTTPHeaderField: "x-vava-presence")
        request.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        let socket = network.webSocketTask(with: request)
        socket.maximumMessageSize = 64
        return socket
    }

    func media(_ url: URL, ticket: String, maximum: Int, timeout: TimeInterval) async throws -> Data {
        try Task.checkCancellation()
        guard Self.isHTTPS(url), url.absoluteString.utf8.count <= 4096, maximum > 0 else { throw Fault.invalidBody }
        let request = try transferRequest("media", fields: ["url": url.absoluteString, "ticket": ticket], timeout: timeout)
        let (bytes, response) = try await retryConnection {
            try await network.bytes(for: request)
        }
        guard let http = response as? HTTPURLResponse, http.url == request.url,
              http.statusCode == 200, http.expectedContentLength <= Int64(maximum) else {
            bytes.task.cancel()
            throw Fault.response
        }
        var data = Data()
        if http.expectedContentLength > 0 { data.reserveCapacity(Int(http.expectedContentLength)) }
        for try await byte in bytes {
            guard data.count < maximum else {
                bytes.task.cancel()
                throw URLError(.dataLengthExceedsMaximum)
            }
            data.append(byte)
        }
        try Task.checkCancellation()
        guard !data.isEmpty else { throw Fault.response }
        return data
    }

    func playbackURL(_ source: URL, ticket: String) async throws -> URL {
        guard Self.isHTTPS(source) else { throw Fault.invalidBody }
        let request = try transferRequest("play", fields: ["url": source.absoluteString, "ticket": ticket], timeout: 20)
        let result = try Self.object(await send(request))
        guard let value = result["url"] as? String, let url = URL(string: value), Self.isHTTPS(url),
              url.host == configuration.transferURL.host, url.port == nil, url.query == nil,
              url.path.hasPrefix("/functions/v1/vava-relay/stream/") else { throw Fault.response }
        return url
    }

    func gateway(_ path: String, body: Data, bearer: String? = nil, renewalHint: String? = nil,
                 pushToken: String? = nil) async throws -> Data {
        guard let route = KakaV2Path(rawValue: path),
              let payload = try? Self.object(body), route.accepts(payload) else { throw Fault.invalidBody }
        // Preserve Int64 query values across the JavaScript relay. POST bodies stay byte-for-byte JSON.
        let wire = route.method == "GET" ? try Self.json(payload.mapValues { String(describing: $0) }) : body
        var input = try context()
        input["path"] = path
        input["body"] = String(decoding: wire, as: UTF8.self)
        switch route {
        case .configOpen:
            input["renewal"] = renewalHint
            input["clientRuntimeOnly"] = true
        case .authAppleLogin, .authEmailLogin, .authTokenRefresh, .configEntry: break
        default:
            // publicChatroomId also belongs to the current authenticated session.
            guard let bearer, !bearer.isEmpty else { throw Fault.invalidBody }
            input["bearer"] = bearer
        }
        input["pushToken"] = pushToken
        var request = URLRequest(url: configuration.relayURL, cachePolicy: .reloadIgnoringLocalCacheData,
                                 timeoutInterval: 30)
        request.httpMethod = "POST"
        request.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(configuration.publishableKey, forHTTPHeaderField: "apikey")
        request.httpBody = try Self.json(input)
        return try await send(request, route: route)
    }

    func normalizedMedia(_ data: Data, runtime: Runtime?) throws -> Data {
        guard let directory = runtime?.media else { return data }
        let object = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        return try Self.json(directory.rewrite(object))
    }

    static func siteResource(path: String) async throws -> Data {
        guard let config = Configuration.current,
              let address = URL(string: "site" + path, relativeTo: config.transferURL)?.absoluteURL,
              address.host == config.relayURL.host, address.path.hasPrefix("/functions/v1/vava-relay/site") else {
            throw Fault.configuration
        }
        let options = URLSessionConfiguration.ephemeral
        options.urlCache = nil
        options.httpCookieStorage = nil
        options.httpShouldSetCookies = false
        options.urlCredentialStorage = nil
        let network = URLSession(configuration: options, delegate: RejectRedirects(), delegateQueue: nil)
        defer { network.invalidateAndCancel() }
        var request = URLRequest(url: address, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        let (data, response) = try await network.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200, http.url == address,
              (1...4194304).contains(data.count) else { throw Fault.response }
        return data
    }

    static func json(_ value: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: value, options: [.fragmentsAllowed])
    }

    static func object(_ data: Data) throws -> [String: Any] {
        guard let value = try? JSONSerialization.jsonObject(with: data),
              let object = value as? [String: Any] else { throw Fault.response }
        return object
    }

    static func userID(_ value: Any?) -> Int64? {
        if let string = value as? String { return Int64(string) }
        if let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() {
            return Int64(number.stringValue)
        }
        return nil
    }

    private static func isHTTPS(_ url: URL) -> Bool {
        url.scheme?.lowercased() == "https" && !(url.host?.isEmpty ?? true) &&
            url.user == nil && url.password == nil && url.fragment == nil
    }

    // A dropped handshake can happen as the network comes back on launch. Only
    // retry setup for reads. Never retry transactions or downgrade TLS validation.
    private func retryConnection<T>(_ operation: () async throws -> T) async throws -> T {
        do { return try await operation() }
        catch let error as URLError where [.secureConnectionFailed, .cannotConnectToHost,
                                            .cannotFindHost, .dnsLookupFailed].contains(error.code) {
            try await Task.sleep(nanoseconds: 750_000_000)
            try Task.checkCancellation()
            return try await operation()
        }
    }

    private func send(_ request: URLRequest, route: KakaV2Path? = nil) async throws -> Data {
        let response: (Data, URLResponse)
        do {
            if route == .configOpen || route == .userInfo || route == .configEntry {
                response = try await retryConnection { try await network.data(for: request) }
            } else {
                response = try await network.data(for: request)
            }
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            throw Fault.network
        }
        guard let http = response.1 as? HTTPURLResponse, http.url == request.url else { throw Fault.response }
        guard (200...299).contains(http.statusCode) else { throw Fault.rejected(http.statusCode) }
        let envelope = try Self.object(response.0)
        guard let status = Self.userID(envelope["code"]), let code = Int(exactly: status) else { throw Fault.response }
        guard code == 0 else { throw Fault.rejected(code) }
        guard let result = envelope["result"] else { throw Fault.response }
        if route == .configOpen {
            guard var startup = result as? [String: Any], let service = envelope["service"] as? [String: Any] else {
                throw Fault.response
            }
            startup["_service"] = service
            return try Self.json(startup)
        }
        return try Self.json(result)
    }
}

/// Never follow server redirects with credentials or user content.
private final class RejectRedirects: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
