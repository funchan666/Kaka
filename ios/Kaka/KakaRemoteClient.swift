import CommonCrypto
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
                  value.relayURL.host?.hasSuffix(".supabase.co") == true,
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

    // An address and its key must come from the same validated configuration response.
    struct Heartbeat: Sendable {
        fileprivate let socket: URL
        fileprivate let key: String
    }

    struct Runtime: Sendable {
        let service: Service
        #if DEBUG
        let reviewCatalog: Bool
        #endif
        let rtcAppID: String
        let messagingAppKey: String?
        let messagingNoticeAccount: String?
        var heartbeat: Heartbeat?
        fileprivate let media: MediaDirectory?

        init(startup: [String: Any], scope: String) throws {
            service = try Service(startup["_service"], scope: scope)
            #if DEBUG
            reviewCatalog = KakaRemoteClient.userID(startup["targetFlag"]) == 0
            #endif
            guard let plan = startup["runtimeConfig"] as? [String: Any],
                  let rtc = plan["rtcAppId"] as? String, !rtc.isEmpty,
                  let im = plan["imAppKey"] as? String, !im.isEmpty,
                  let notice = plan["noticeAccount"] as? String, (1...128).contains(notice.utf8.count),
                  let address = plan["socketUrl"] as? String, let url = URL(string: address),
                  url.scheme?.lowercased() == "wss", url.host != nil, url.user == nil, url.password == nil,
                  let base = plan["sapiBaseUrl"] as? String, let sapi = URL(string: base),
                  KakaRemoteClient.isHTTPS(sapi),
                  (plan["sapiAesKey"] as? String)?.utf8.count == 16,
                  (plan["sapiAesIv"] as? String)?.utf8.count == 16 else { throw Fault.response }
            rtcAppID = rtc
            messagingAppKey = im
            messagingNoticeAccount = notice
            // Only an explicit socket key can authorize the Party heartbeat.
            if url.host?.isEmpty == false, url.fragment == nil,
               let key = plan["socketAesKey"] as? String, key.utf8.count == 16,
               !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                heartbeat = Heartbeat(socket: url, key: key)
            }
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

    // Party uses its own WebSocket authentication format, independent of the HTTP gateway.
    private static func heartbeatCiphertext(_ input: Data, secret: String) throws -> Data {
        let key = Data(secret.utf8)
        guard key.count == kCCKeySizeAES128 else { throw Fault.configuration }
        var written = 0
        let size = input.count + kCCBlockSizeAES128
        let options = CCOptions(kCCOptionPKCS7Padding | kCCOptionECBMode)
        var output = Data(count: size)
        let status = output.withUnsafeMutableBytes { outputBytes in
            input.withUnsafeBytes { inputBytes in
                key.withUnsafeBytes { keyBytes in
                    CCCrypt(CCOperation(kCCEncrypt), CCAlgorithm(kCCAlgorithmAES), options,
                            keyBytes.baseAddress, key.count, nil,
                            inputBytes.baseAddress, input.count, outputBytes.baseAddress, size, &written)
                }
            }
        }
        guard status == kCCSuccess else { throw Fault.response }
        output.count = written
        return output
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
        network = URLSession(configuration: ephemeral, delegate: DirectConnection(), delegateQueue: nil)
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

    func generateVerse(_ verse: KakaGroqVerse) async throws -> Data {
        // Reuse the ephemeral, redirect-blocking transport without applying gateway authentication.
        try await verse.generate(using: network)
    }

    func gateway(_ path: String, body: Data, bearer: String? = nil, renewalHint: String? = nil,
                 pushToken: String? = nil) async throws -> Data {
        guard let route = KakaV2Path(rawValue: path),
              let payload = try? Self.object(body), route.accepts(payload),
              let bundleID = Bundle.main.bundleIdentifier else { throw Fault.invalidBody }
        // Preserve Int64 query values across the JavaScript relay. POST bodies stay byte-for-byte JSON.
        let wire = route.method == "GET" ? try Self.json(payload.mapValues { String(describing: $0) }) : body
        var input: [String: Any] = [
            "path": path, "body": String(decoding: wire, as: UTF8.self), "deviceNo": device,
            "bundleID": bundleID, "scope": configuration.scope,
            "appVersion": Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0",
            "timeZone": TimeZone.current.identifier
        ]
        switch route {
        case .configOpen: input["renewal"] = renewalHint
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

    func heartbeatURL(token: String, heartbeat: Heartbeat) throws -> URL {
        guard var parts = URLComponents(url: heartbeat.socket, resolvingAgainstBaseURL: false) else {
            throw Fault.configuration
        }
        let body = try Self.json(["appToken": token])
        let encrypted = try Self.heartbeatCiphertext(body, secret: heartbeat.key)
        let query = (parts.queryItems ?? []).filter { $0.name != "ciphertext" }
        parts.queryItems = query + [URLQueryItem(name: "ciphertext",
                                               value: encrypted.map { String(format: "%02x", $0) }.joined())]
        guard let result = parts.url else { throw Fault.configuration }
        return result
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

    private func send(_ request: URLRequest, route: KakaV2Path) async throws -> Data {
        let response: (Data, URLResponse)
        do {
            response = try await network.data(for: request)
        } catch {
            throw Fault.network
        }
        guard let http = response.1 as? HTTPURLResponse else { throw Fault.response }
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
private final class DirectConnection: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
