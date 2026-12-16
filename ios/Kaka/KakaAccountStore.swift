import Foundation
import Security

actor KakaAccountStore {
    static let shared = KakaAccountStore()

    enum Login: Sendable {
        case email(String, String)
        case apple(identityToken: String, rawNonce: String, userID: String, nickname: String?)
    }

    nonisolated static func validEmail(_ email: String) -> Bool {
        email.utf8.count <= 254 && email.range(of: #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#,
                                                options: .regularExpression) != nil
    }

    enum Request: Sendable {
        case session
        case login(Login)
        case signOut(UUID)
        case delete(UUID)
        case read(UUID)
        case write(UUID, revision: Int, record: String)
    }

    struct Session: Sendable {
        let token: UUID
        let name: String
        let bio: String
        let userID: Int64
        let email: String?
        let service: KakaRemoteClient.Service
    }

    struct RoomMessagingIdentity: Sendable {
        let appKey: String
        let account: String
        let token: String
        let userID: Int64
        let name: String
    }

    enum Response: Sendable {
        case session(Session?)
        case record(KakaRecordStore.Snapshot)
    }

    enum Failure: String, Error {
        case invalidInput = "auth-input"
        case authRejected = "auth-rejected"
        case sessionChanged = "session-changed"
        case storage = "storage-error"
        case unavailable = "service-unavailable"
        case unconfigured = "service-unconfigured"
        case network = "service-network"
        case rejected = "service-rejected"
        case expired = "service-session-expired"
        case roomPasswordRequired = "room-password-required"
        case roomPasswordLocked = "room-password-locked"
        case roomUnavailable = "room-unavailable"
        case roomRestricted = "room-restricted"
        case liveRoomEnded = "live-room-ended"
        case verseBusy = "verse-busy"
        case verseUnavailable = "verse-unavailable"

        var code: String { rawValue }
    }

    private struct Credentials: Codable, Sendable {
        let userID: Int64
        let access: String
        let refresh: String
        let relay: String?
        let messagingToken: String?
        let messagingAccount: String?

        init(_ document: [String: Any], replacing previous: Self? = nil) throws {
            func field(_ key: String) -> String? {
                guard let text = document[key] as? String, !text.isEmpty else { return nil }
                return text
            }
            let identifier = KakaRemoteClient.userID(document["userId"])
            guard let access = field("accessToken"),
                  let refresh = field("refreshToken") ?? previous?.refresh,
                  let user = identifier ?? previous?.userID, user > 0 else {
                throw KakaRemoteClient.Fault.response
            }
            if let previous, previous.userID != user { throw Failure.sessionChanged }
            self.userID = user
            self.access = access
            self.refresh = refresh
            // Startup and refresh responses may omit login-only fields.
            relay = field("legacyToken") ?? previous?.relay
            messagingToken = field("imToken") ?? previous?.messagingToken
            messagingAccount = field("yxAccid") ?? previous?.messagingAccount
        }
    }

    private struct Workspace: Codable, Sendable {
        let scope: String
        let token: UUID
        let email: String?
        // Before V2 email sign-in, only the legacy gateway stored an email address.
        var v2: Bool? = nil
        var usesV2: Bool { v2 ?? (email == nil) }
        var credentials: Credentials
    }

    private struct Pending<Value: Sendable> {
        let session: UUID
        let attempt = UUID()
        let task: Task<Value, Error>
    }

    private static let keychainService = "kaka.service-auth.v1"
    private var client: KakaRemoteClient?
    private var runtime: KakaRemoteClient.Runtime?
    private var verifiedSession: Session?
    private var pushRegistration: (session: UUID, token: String)?
    private var opening = false
    private var renewal: Pending<Credentials>?
    private var verseRequest: Pending<Data>?
    private var verseStarts: [Date] = []
    private var mediaGrant: (owner: UUID, issued: Date, ticket: String)?
    private var granting: Pending<Data>?
    private var imageRequests: [URL: Pending<Data>] = [:]

    func perform(_ request: Request) async throws -> Response {
        do {
            switch request {
            case .session:
                return .session(try await restore())
            case .login(let method):
                return .session(try await signIn(method))
            case .signOut(let session):
                try await signOut(session)
                return .session(nil)
            case .delete(let session):
                try await deleteAccount(session)
                return .session(nil)
            case .read(let session):
                let account = try localID(session)
                return .record(try KakaRecordStore.read(accountID: account))
            case .write(let session, let revision, let record):
                let account = try localID(session)
                return .record(try KakaRecordStore.write(record, ifRevision: revision, accountID: account))
            }
        } catch {
            throw failure(for: error)
        }
    }

    func generateVerse(_ verse: KakaGroqVerse, session: UUID) async throws -> Data {
        try Task.checkCancellation()
        _ = try active(session)
        guard verse.isValid else { throw Failure.invalidInput }
        let client = try transport()
        let now = Date()
        verseStarts.removeAll { now.timeIntervalSince($0) >= 60 || $0 > now }
        guard verseRequest == nil, verseStarts.count < 5 else { throw Failure.verseBusy }
        verseStarts.append(now)
        let task = Task {
            let result = try await transfer(.verse(verse), session: session, client: client)
            return try verse.score(from: result)
        }
        let pending = Pending(session: session, task: task)
        verseRequest = pending
        defer { if verseRequest?.attempt == pending.attempt { verseRequest = nil } }

        let data: Data
        do {
            data = try await withTaskCancellationHandler {
                try await task.value
            } onCancel: {
                task.cancel()
            }
        } catch KakaRemoteClient.Fault.rejected(429) {
            throw Failure.verseBusy
        } catch is CancellationError {
            throw CancellationError()
        } catch KakaRemoteClient.Fault.network {
            throw Failure.network
        } catch let failure as Failure {
            throw failure
        } catch {
            // Provider errors are isolated from Vava authentication by the relay.
            throw Failure.verseUnavailable
        }
        try Task.checkCancellation()
        _ = try active(session)
        return data
    }

    func call(_ request: KakaV2Request, session: UUID) async throws -> Data {
        try await call(path: request.path.rawValue, body: request.body, session: session)
    }

    func call(path: String, body: Data, session: UUID) async throws -> Data {
        guard body.count <= 512 * 1024, (try? KakaRemoteClient.object(body)) != nil,
              !path.hasPrefix("/_v2/auth/"), path != KakaV2Path.configOpen.rawValue,
              KakaV2Path(rawValue: path) != nil else {
            throw Failure.invalidInput
        }
        do {
            _ = try active(session)
            guard runtime?.service.available.contains(path) == true else { throw Failure.unavailable }
            let client = try transport()
            let data = try await authenticated(path, body: body, session: session, client: client)
            _ = try active(session)
            if path == KakaV2Path.discoverLiveRoomGet.rawValue {
                guard let room = try? KakaRemoteClient.object(data),
                      KakaRemoteClient.userID(room["liveRoomState"]) != 1 else { throw Failure.liveRoomEnded }
            }
            // Several Party mutations return a root Boolean even when the envelope succeeded.
            if path.hasPrefix("/_v2/party/"), data == Data("false".utf8) { throw Failure.rejected }
            return try client.normalizedMedia(data, runtime: runtime)
        } catch KakaRemoteClient.Fault.rejected(let code) where path == "/_v2/party/room/enter" {
            _ = try active(session)
            switch code {
            case 10006: throw Failure.roomPasswordRequired
            case 10025: throw Failure.roomPasswordLocked
            case 10005, 10018: throw Failure.roomUnavailable
            case 10011: throw Failure.roomRestricted
            default: throw failure(for: KakaRemoteClient.Fault.rejected(code))
            }
        } catch KakaRemoteClient.Fault.rejected(410) where path == "/_v2/live/room-status" || path == "/_v2/discover/live/room/get" {
            _ = try active(session)
            throw Failure.liveRoomEnded
        } catch {
            throw failure(for: error)
        }
    }

    func remoteUserID(session: UUID) throws -> Int64 {
        try active(session).credentials.userID
    }

    func setPushToken(_ data: Data?, session: UUID) throws {
        try Task.checkCancellation()
        _ = try active(session)
        if let data, (1...256).contains(data.count) {
            pushRegistration = (session, data.map { String(format: "%02x", $0) }.joined())
        } else if pushRegistration?.session == session {
            pushRegistration = nil
        }
    }

    func remoteCommerceScope(session: UUID) throws -> String {
        try active(session).scope
    }

    #if DEBUG
    func hasReviewCatalog(session: UUID) throws -> Bool {
        _ = try active(session)
        return runtime?.reviewCatalog == true
    }
    #endif

    func rtcAppID(session: UUID) throws -> String {
        _ = try active(session)
        guard let runtime else { throw Failure.unavailable }
        return runtime.rtcAppID
    }

    func roomMessagingIdentity(session: UUID) throws -> RoomMessagingIdentity {
        let workspace = try active(session)
        guard let name = verifiedSession?.name, let key = runtime?.messagingAppKey, !key.isEmpty,
              let account = workspace.credentials.messagingAccount, !account.isEmpty,
              let token = workspace.credentials.messagingToken, !token.isEmpty else { throw Failure.unavailable }
        return RoomMessagingIdentity(appKey: key, account: account, token: token,
                                     userID: workspace.credentials.userID, name: name)
    }

    func messagingNoticeAccount(session: UUID) throws -> String {
        _ = try active(session)
        guard let account = runtime?.messagingNoticeAccount else { throw Failure.unavailable }
        return account
    }

    private func transfer(_ operation: KakaRemoteClient.Transfer, session: UUID,
                          client: KakaRemoteClient) async throws -> Data {
        _ = try active(session)
        let result = try await authenticated(session: session, client: client) { credentials in
            try await client.transfer(operation, bearer: credentials.access, legacy: credentials.relay)
        }
        try Task.checkCancellation()
        _ = try active(session)
        return result
    }

    func voiceHeartbeatURL(session: UUID) async throws -> URL {
        do {
            // Each reconnect resolves a fresh, matching address and key on the server.
            let data = try await transfer(.heartbeat, session: session, client: transport())
            guard let address = try KakaRemoteClient.object(data)["url"] as? String,
                  let url = URL(string: address), url.scheme?.lowercased() == "wss",
                  url.host?.isEmpty == false, url.user == nil, url.password == nil, url.fragment == nil,
                  URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.contains(where: {
                      $0.name == "ciphertext" && $0.value?.isEmpty == false
                  }) == true else { throw Failure.unconfigured }
            return url
        } catch {
            throw failure(for: error)
        }
    }

    func upload(_ data: Data, suffix: String, contentType: String, account: Int64, session: UUID) async throws -> URL {
        guard try remoteUserID(session: session) == account,
              runtime?.service.available.contains(KakaV2Path.userOssParam.rawValue) == true else {
            throw Failure.unavailable
        }
        let result = try await transfer(.upload(data, suffix: suffix, contentType: contentType, account: account),
                                        session: session, client: transport())
        guard let address = try KakaRemoteClient.object(result)["url"] as? String,
              let url = KakaChatAttachment.remoteURL(address), url.query == nil,
              url.deletingLastPathComponent().lastPathComponent == String(account),
              url.pathExtension == suffix else { throw Failure.rejected }
        return url
    }

    // One in-flight grant per login, shared by all visible rows. No media or grants go to disk.
    private func mediaAccess() async throws -> (KakaRemoteClient, UUID, String) {
        try Task.checkCancellation()
        guard let session = verifiedSession?.token else { throw Failure.sessionChanged }
        let client = try transport()
        let start = Date()
        if let grant = mediaGrant, grant.owner == session, (0..<780).contains(start.timeIntervalSince(grant.issued)) {
            return (client, session, grant.ticket)
        }
        let pending: Pending<Data>
        if let granting, granting.session == session {
            pending = granting
        } else {
            let task = Task { try await transfer(.grant, session: session, client: client) }
            pending = Pending(session: session, task: task)
            granting = pending
        }
        defer { if granting?.attempt == pending.attempt { granting = nil } }
        let result = try await pending.task.value
        guard session == verifiedSession?.token,
              let ticket = try KakaRemoteClient.object(result)["ticket"] as? String,
              !ticket.isEmpty else { throw Failure.sessionChanged }
        mediaGrant = (session, start, ticket)
        try Task.checkCancellation()
        return (client, session, ticket)
    }

    // A featured room, its card and its portrait can request the same URL
    // simultaneously. Only share the in-flight read, never store its result.
    func imageData(_ url: URL) async throws -> Data {
        try Task.checkCancellation()
        guard let session = verifiedSession?.token else { throw Failure.sessionChanged }
        let pending: Pending<Data>
        if let active = imageRequests[url], active.session == session {
            pending = active
        } else {
            let task = Task {
                guard verifiedSession?.token == session else { throw Failure.sessionChanged }
                return try await download(url, maximum: 12 * 1024 * 1024)
            }
            pending = Pending(session: session, task: task)
            imageRequests[url] = pending
        }
        defer { if imageRequests[url]?.attempt == pending.attempt { imageRequests[url] = nil } }
        let data = try await pending.task.value
        try Task.checkCancellation()
        guard verifiedSession?.token == session else { throw Failure.sessionChanged }
        return data
    }

    func download(_ url: URL, maximum: Int, timeout: TimeInterval = 20) async throws -> Data {
        let (client, session, ticket) = try await mediaAccess()
        let data = try await client.media(url, ticket: ticket, maximum: maximum, timeout: timeout)
        guard verifiedSession?.token == session else { throw Failure.sessionChanged }
        return data
    }

    func playbackURL(_ url: URL) async throws -> URL {
        let (client, session, ticket) = try await mediaAccess()
        let link = try await client.playbackURL(url, ticket: ticket)
        try Task.checkCancellation()
        guard verifiedSession?.token == session else { throw Failure.sessionChanged }
        return link
    }

    private func signIn(_ method: Login) async throws -> Session {
        guard !opening else { throw Failure.sessionChanged }
        let client = try transport()
        if let stored = try loadWorkspace(), stored.scope == client.configuration.scope, stored.usesV2 {
            // Never return a previously verified identity for a different login method.
            throw Failure.sessionChanged
        }
        opening = true
        defer { opening = false }

        let runtime = try await bootstrap(client).runtime
        let login: Data
        do {
            login = try await client.signIn(method)
        } catch let fault as KakaRemoteClient.Fault {
            if case .rejected(let code) = fault, code != 429 && !(500...599).contains(code) {
                throw Failure.authRejected
            }
            throw fault
        }
        let credentials = try Credentials(KakaRemoteClient.object(login))
        let profile = try KakaRemoteClient.object(
            await client.gateway(.userInfo(), bearer: credentials.access)
        )
        try verifyProfile(profile, expectedUser: credentials.userID)
        try Task.checkCancellation()
        let email: String?
        if case .email(let address, _) = method { email = address } else { email = nil }
        let workspace = Workspace(scope: client.configuration.scope, token: UUID(), email: email,
                                  v2: true, credentials: credentials)
        return try activate(workspace, profile: profile, runtime: runtime)
    }

    private func activate(_ workspace: Workspace, profile: [String: Any], runtime: KakaRemoteClient.Runtime) throws -> Session {
        // Keep the server profile and runtime settings in this verified session only.
        let account = Session(token: workspace.token, name: profileName(profile) ?? "New artist",
                              bio: profile["signature"] as? String ?? "", userID: workspace.credentials.userID,
                              email: workspace.email, service: runtime.service)
        try saveWorkspace(workspace)
        self.runtime = runtime
        verifiedSession = account
        return account
    }

    private func restore() async throws -> Session? {
        guard let stored = try loadWorkspace() else { return nil }
        let client = try transport()
        guard stored.scope == client.configuration.scope, stored.usesV2 else { return nil }
        if let verifiedSession, stored.token == verifiedSession.token { return verifiedSession }
        guard !opening else { throw Failure.sessionChanged }
        opening = true
        defer { opening = false }

        do {
            let boot = try await bootstrap(client, previous: stored.credentials)
            var workspace = try matchingWorkspace(stored.token, client: client)
            if let rotated = boot.credentials {
                workspace.credentials = rotated
                try saveWorkspace(workspace)
            }
            let empty = try KakaRemoteClient.json([String: String]())
            let profile = try KakaRemoteClient.object(
                await authenticated(KakaV2Path.userInfo.rawValue,
                                    body: empty, session: stored.token, client: client)
            )
            workspace = try matchingWorkspace(stored.token, client: client)
            try verifyProfile(profile, expectedUser: workspace.credentials.userID)
            return try activate(workspace, profile: profile, runtime: boot.runtime)
        } catch let fault as KakaRemoteClient.Fault where fault.isExpired {
            try expire(stored.token)
            return nil
        } catch Failure.expired {
            return nil
        }
    }

    private func openConfiguration(_ client: KakaRemoteClient, renewalHint: String? = nil) async throws -> [String: Any] {
        let request = try KakaV2Request.configOpen(language: ["en"], timezone: TimeZone.current.identifier)
        return try KakaRemoteClient.object(await client.gateway(request, renewalHint: renewalHint))
    }

    private func bootstrap(_ client: KakaRemoteClient, previous: Credentials? = nil) async throws
        -> (runtime: KakaRemoteClient.Runtime, credentials: Credentials?) {
        var result = try await openConfiguration(client, renewalHint: previous?.refresh)
        let updated: Credentials?
        if let previous, let access = result["accessToken"] as? String, !access.isEmpty {
            updated = try Credentials(result, replacing: previous)
        } else {
            updated = nil
        }
        if !(result["cdnDomainConfig"] is [String: Any]),
           (result["cdnDomainConfig"] as? String)?.isEmpty != false,
           let entry = try? KakaRemoteClient.object(await client.gateway(.configEntry())) {
            result["cdnDomainConfig"] = entry["cdnDomainConfig"]
        }
        guard result["runtimeConfig"] is [String: Any] else { throw Failure.unconfigured }
        return (try KakaRemoteClient.Runtime(startup: result, scope: client.configuration.scope), updated)
    }

    private func signOut(_ session: UUID) async throws {
        guard !opening else { throw Failure.sessionChanged }
        let workspace = try active(session)
        let client = try transport()
        opening = true
        defer { opening = false }

        try expire(session)
        let body = try KakaRemoteClient.json([String: String]())
        // The device still signs out if it loses connectivity during server revocation.
        let path = KakaV2Path.authLogout.rawValue
        _ = try? await client.gateway(path, body: body, bearer: workspace.credentials.access)
    }

    private func deleteAccount(_ session: UUID) async throws {
        guard !opening else { throw Failure.sessionChanged }
        _ = try active(session)
        opening = true
        defer { opening = false }
        let request = try KakaV2Request.authAccountDelete()
        let result = try await authenticated(request.path.rawValue, body: request.body,
                                             session: session, client: transport())
        guard result == Data("true".utf8) else { throw Failure.rejected }
        try expire(session)
    }

    private func authenticated(_ path: String, body: Data, session: UUID, client: KakaRemoteClient) async throws -> Data {
        try await authenticated(session: session, client: client) { credentials in
            let pushToken = pushRegistration?.session == session ? pushRegistration?.token : nil
            return try await client.gateway(path, body: body, bearer: credentials.access, pushToken: pushToken)
        }
    }

    private func authenticated(session: UUID, client: KakaRemoteClient,
                               perform: (Credentials) async throws -> Data) async throws -> Data {
        let workspace = try matchingWorkspace(session, client: client)
        do {
            let result = try await perform(workspace.credentials)
            _ = try matchingWorkspace(session, client: client)
            return result
        } catch let fault as KakaRemoteClient.Fault where fault.isExpired {
            try Task.checkCancellation()
            let updated = try await renew(workspace, client: client)
            do {
                try Task.checkCancellation()
                let result = try await perform(updated)
                _ = try matchingWorkspace(session, client: client)
                return result
            } catch let retryFault as KakaRemoteClient.Fault where retryFault.isExpired {
                // A concurrent refresh may have already installed a newer credential.
                let current = try matchingWorkspace(session, client: client)
                guard current.credentials.access == updated.access else { throw Failure.rejected }
                try expire(session)
                throw Failure.expired
            }
        }
    }

    private func renew(_ rejected: Workspace, client: KakaRemoteClient) async throws -> Credentials {
        let current = try matchingWorkspace(rejected.token, client: client)
        guard current.credentials.access == rejected.credentials.access else { return current.credentials }

        let pending: Pending<Credentials>
        if let renewal, renewal.session == current.token {
            pending = renewal
        } else {
            let original = current.credentials
            let body = try KakaRemoteClient.json(["refreshToken": original.refresh])
            let task = Task {
                let content = try await client.gateway(KakaV2Path.authTokenRefresh.rawValue, body: body)
                return try Credentials(KakaRemoteClient.object(content), replacing: original)
            }
            pending = Pending(session: current.token, task: task)
            renewal = pending
        }
        defer { if renewal?.attempt == pending.attempt { renewal = nil } }
        let updated: Credentials
        do {
            updated = try await pending.task.value
        } catch let fault as KakaRemoteClient.Fault where fault.isExpired {
            let latest = try matchingWorkspace(current.token, client: client)
            guard latest.credentials.access == current.credentials.access else { return latest.credentials }
            try expire(current.token)
            throw Failure.expired
        }
        var latest = try matchingWorkspace(current.token, client: client)
        guard latest.credentials.access == current.credentials.access else { return latest.credentials }
        latest.credentials = updated
        try saveWorkspace(latest)
        return updated
    }

    private func profileName(_ profile: [String: Any]) -> String? {
        guard let value = profile["nickname"] as? String else { return nil }
        let name = value.trimmingCharacters(in: .whitespacesAndNewlines)
        var available = 24
        let prefix = name.prefix { character in
            let size = String(character).utf16.count
            guard size <= available else { return false }
            available -= size
            return true
        }
        return prefix.isEmpty ? nil : String(prefix)
    }

    private func verifyProfile(_ profile: [String: Any], expectedUser: Int64) throws {
        if let marker = profile["userId"], !(marker is NSNull) {
            guard let identifier = KakaRemoteClient.userID(marker), identifier == 0 || identifier == expectedUser else {
                throw Failure.sessionChanged
            }
        }
    }

    private func matchingWorkspace(_ token: UUID, client: KakaRemoteClient) throws -> Workspace {
        guard let workspace = try loadWorkspace(), workspace.token == token,
              workspace.scope == client.configuration.scope, workspace.usesV2 else { throw Failure.sessionChanged }
        return workspace
    }

    private func active(_ token: UUID) throws -> Workspace {
        guard token == verifiedSession?.token else { throw Failure.sessionChanged }
        return try matchingWorkspace(token, client: transport())
    }

    private func localID(_ token: UUID) throws -> UUID {
        let workspace = try active(token)
        return try transport().configuration.workspaceID(for: workspace.credentials.userID)
    }

    private func transport() throws -> KakaRemoteClient {
        if let client { return client }
        let device: UUID
        if let stored = try readKeychain("device") {
            guard let value = UUID(uuidString: String(decoding: stored, as: UTF8.self)) else {
                throw Failure.storage
            }
            device = value
        } else {
            device = UUID()
            try writeKeychain(Data(device.uuidString.utf8), account: "device")
        }
        let service = try KakaRemoteClient(device: device)
        // Retire the previous installation's runtime snapshot without ever reading it.
        try writeKeychain(nil, account: "runtime." + service.configuration.scope)
        client = service
        return service
    }

    private func expire(_ token: UUID) throws {
        guard try loadWorkspace()?.token == token else { return }
        try writeKeychain(nil, account: "session")
        verifiedSession = nil
        if pushRegistration?.session == token { pushRegistration = nil }
        runtime = nil
        imageRequests.values.forEach { $0.task.cancel() }
        imageRequests.removeAll()
        granting?.task.cancel()
        granting = nil
        mediaGrant = nil
        renewal?.task.cancel()
        renewal = nil
        verseRequest?.task.cancel()
        verseRequest = nil
        verseStarts.removeAll()
    }

    private func failure(for error: Error) -> Error {
        guard let fault = error as? KakaRemoteClient.Fault else { return error }
        switch fault {
        case .configuration: return Failure.unconfigured
        case .invalidBody: return Failure.invalidInput
        case .network: return Failure.network
        case .response: return Failure.rejected
        case .rejected: return fault.isExpired ? Failure.expired : Failure.rejected
        }
    }

    private func loadWorkspace() throws -> Workspace? {
        guard let data = try readKeychain("session") else { return nil }
        guard let stored = try? JSONDecoder().decode(Workspace.self, from: data),
              stored.credentials.userID > 0 else { throw Failure.storage }
        return stored
    }

    private func saveWorkspace(_ workspace: Workspace) throws {
        try writeKeychain(JSONEncoder().encode(workspace), account: "session")
    }

    private func keychainQuery(_ account: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: Self.keychainService,
         kSecAttrAccount as String: account]
    }

    private func readKeychain(_ account: String) throws -> Data? {
        var query = keychainQuery(account)
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        query[kSecReturnData as String] = true
        var value: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &value)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = value as? Data else { throw Failure.storage }
        return data
    }

    private func writeKeychain(_ data: Data?, account: String) throws {
        let query = keychainQuery(account)
        guard let data else {
            let status = SecItemDelete(query as CFDictionary)
            guard status == errSecSuccess || status == errSecItemNotFound else { throw Failure.storage }
            return
        }
        let updates = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, updates as CFDictionary)
        if status == errSecItemNotFound {
            var item = query
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw Failure.storage }
        } else if status != errSecSuccess {
            throw Failure.storage
        }
    }
}
