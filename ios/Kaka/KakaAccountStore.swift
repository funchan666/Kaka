import Foundation
import Security

actor KakaAccountStore {
    static let shared = KakaAccountStore()

    enum Login: Sendable {
        case device
        case quick(password: String?)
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
        let userID: Int64
        let email: String?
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
        case quickRejected = "quick-rejected"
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

        init(_ document: [String: Any], replacing previous: Self? = nil, v2: Bool = false) throws {
            func field(_ key: String) -> String? {
                guard let text = document[key] as? String, !text.isEmpty else { return nil }
                return text
            }
            let identifier = KakaRemoteClient.userID(document[v2 ? "userId" : "voyagerBadge"])
            guard let access = field(v2 ? "accessToken" : "encorePass"),
                  let refresh = field(v2 ? "refreshToken" : "renewalPass") ?? previous?.refresh,
                  let user = identifier ?? previous?.userID, user > 0 else {
                throw KakaRemoteClient.Fault.response
            }
            if let previous, previous.userID != user { throw Failure.sessionChanged }
            self.userID = user
            self.access = access
            self.refresh = refresh
            // A v2 token refresh omits both IM fields and the Party heartbeat token.
            relay = field(v2 ? "legacyToken" : "relicPass") ?? previous?.relay
            messagingToken = field(v2 ? "imToken" : "transitPass") ?? previous?.messagingToken
            messagingAccount = field(v2 ? "yxAccid" : "relayCode") ?? previous?.messagingAccount
        }
    }

    private struct Workspace: Codable, Sendable {
        let scope: String
        let token: UUID
        let email: String?
        // Before V2 email sign-in, only the legacy gateway stored an email address.
        var v2: Bool? = nil
        var usesV2: Bool { v2 ?? (email == nil) }
        var name: String
        var credentials: Credentials

        var session: Session { Session(token: token, name: name, userID: credentials.userID, email: email) }
    }

    private struct Pending<Value: Sendable> {
        let session: UUID
        let attempt = UUID()
        let task: Task<Value, Error>
    }

    private static let keychainService = "kaka.service-auth.v1"
    private var client: KakaRemoteClient?
    private var runtime: KakaRemoteClient.Runtime?
    private var verifiedSession: UUID?
    private var pushRegistration: (session: UUID, token: String)?
    private var opening = false
    private var renewal: Pending<Credentials>?
    private var verseRequest: Pending<Data>?
    private var verseStarts: [Date] = []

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
        let task = Task { try await client.generateVerse(verse) }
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
        } catch KakaGroqVerse.Issue.busy {
            throw Failure.verseBusy
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError {
            if error.code == .cancelled { throw CancellationError() }
            throw Failure.network
        } catch {
            // Provider errors (including 401) must never expire the Kaka session.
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
        guard let key = runtime?.messagingAppKey, !key.isEmpty,
              let account = workspace.credentials.messagingAccount, !account.isEmpty,
              let token = workspace.credentials.messagingToken, !token.isEmpty else { throw Failure.unavailable }
        return RoomMessagingIdentity(appKey: key, account: account, token: token,
                                     userID: workspace.credentials.userID, name: workspace.name)
    }

    func messagingNoticeAccount(session: UUID) throws -> String {
        _ = try active(session)
        guard let account = runtime?.messagingNoticeAccount else { throw Failure.unavailable }
        return account
    }

    func voiceHeartbeatURL(session: UUID) throws -> URL {
        let workspace = try active(session)
        guard let runtime else { throw Failure.unavailable }
        do {
            let credential = workspace.credentials
            return try transport().heartbeatURL(token: credential.relay ?? credential.access, runtime: runtime)
        } catch {
            throw failure(for: error)
        }
    }

    private func signIn(_ method: Login) async throws -> Session {
        guard !opening else { throw Failure.sessionChanged }
        let client = try transport()
        if let stored = try loadWorkspace(), stored.scope == client.configuration.scope {
            // Never return a previously verified identity for a different login method.
            throw Failure.sessionChanged
        }
        opening = true
        defer { opening = false }

        let runtime = try await bootstrap(client, legacy: false).runtime
        let login: Data
        do {
            login = try await client.signIn(method)
        } catch let fault as KakaRemoteClient.Fault {
            if case .rejected(let code) = fault, code != 429 && !(500...599).contains(code) {
                throw Failure.authRejected
            }
            throw fault
        }
        let credentials = try Credentials(KakaRemoteClient.object(login), v2: true)
        let profile = try KakaRemoteClient.object(
            await client.gateway(.userInfo(), bearer: credentials.access)
        )
        try verifyProfile(profile, expectedUser: credentials.userID)
        try Task.checkCancellation()
        let email: String?
        if case .email(let address, _) = method { email = address } else { email = nil }
        let workspace = Workspace(scope: client.configuration.scope, token: UUID(), email: email, v2: true,
                                  name: profileName(profile) ?? "New artist", credentials: credentials)
        try saveWorkspace(workspace)
        self.runtime = runtime
        verifiedSession = workspace.token
        return workspace.session
    }

    private func restore() async throws -> Session? {
        guard let stored = try loadWorkspace() else { return nil }
        let client = try transport()
        guard stored.scope == client.configuration.scope else { return nil }
        if stored.token == verifiedSession { return stored.session }
        guard !opening else { throw Failure.sessionChanged }
        opening = true
        defer { opening = false }

        do {
            let boot = try await bootstrap(client, legacy: !stored.usesV2, previous: stored.credentials)
            var workspace = try matchingWorkspace(stored.token, client: client)
            if let rotated = boot.credentials {
                workspace.credentials = rotated
                try saveWorkspace(workspace)
            }
            let empty = try KakaRemoteClient.json([String: String]())
            let profile = try KakaRemoteClient.object(
                await authenticated(stored.usesV2 ? KakaV2Path.userInfo.rawValue : "/r2/voyager/brief",
                                    body: empty, session: stored.token, client: client)
            )
            workspace = try matchingWorkspace(stored.token, client: client)
            try verifyProfile(profile, expectedUser: workspace.credentials.userID)
            workspace.name = profileName(profile) ?? "New artist"
            try saveWorkspace(workspace)
            runtime = boot.runtime
            verifiedSession = workspace.token
            return workspace.session
        } catch let fault as KakaRemoteClient.Fault where fault.isExpired {
            try expire(stored.token)
            return nil
        } catch Failure.expired {
            return nil
        }
    }

    private func bootstrap(_ client: KakaRemoteClient, legacy: Bool, previous: Credentials? = nil) async throws
        -> (runtime: KakaRemoteClient.Runtime, credentials: Credentials?) {
        if !legacy {
            let request = try KakaV2Request.configOpen(language: ["en"], timezone: TimeZone.current.identifier)
            var result = try KakaRemoteClient.object(await client.gateway(request, renewalHint: previous?.refresh))
            let updated: Credentials?
            if let previous, let access = result["accessToken"] as? String, !access.isEmpty {
                updated = try Credentials(result, replacing: previous, v2: true)
            } else {
                updated = nil
            }
            if (result["cdnDomainConfig"] as? String)?.isEmpty != false,
               let entry = try? KakaRemoteClient.object(await client.gateway(.configEntry())) {
                result["cdnDomainConfig"] = entry["cdnDomainConfig"]
            }
            let key = "runtime." + client.configuration.scope
            let socketKey = client.configuration.socketAesKey
            if let runtime = try? KakaRemoteClient.Runtime(startup: result, fallbackSocketKey: socketKey) {
                // Only cache the validated configuration, never the login response or rotated access token.
                if let plan = result["runtimeConfig"] as? [String: Any] {
                    try? writeKeychain(KakaRemoteClient.json(plan), account: key)
                }
                return (runtime, updated)
            }
            guard let saved = try readKeychain(key) else { throw Failure.unconfigured }
            result["runtimeConfig"] = try KakaRemoteClient.object(saved)
            return (try KakaRemoteClient.Runtime(startup: result, fallbackSocketKey: socketKey), updated)
        }
        let settings: [String: Any] = ["consoleDialect": ["en"], "orbitZone": TimeZone.current.identifier]
        let body = try KakaRemoteClient.json(settings)
        let result = try KakaRemoteClient.object(await client.gateway("/console/unseal", body: body, renewalHint: previous?.refresh))
        let updated: Credentials?
        if let previous, let access = result["encorePass"] as? String, !access.isEmpty {
            updated = try Credentials(result, replacing: previous)
        } else {
            updated = nil
        }
        return (try KakaRemoteClient.Runtime(startup: result, fallbackSocketKey: client.configuration.socketAesKey), updated)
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
        let path = workspace.usesV2 ? KakaV2Path.authLogout.rawValue : "/cipher/exit"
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
        let workspace = try matchingWorkspace(session, client: client)
        do {
            let pushToken = pushRegistration?.session == session ? pushRegistration?.token : nil
            let result = try await client.gateway(path, body: body, bearer: workspace.credentials.access, pushToken: pushToken)
            _ = try matchingWorkspace(session, client: client)
            return result
        } catch let fault as KakaRemoteClient.Fault where fault.isExpired {
            let updated = try await renew(workspace, client: client)
            do {
                let pushToken = pushRegistration?.session == session ? pushRegistration?.token : nil
                let result = try await client.gateway(path, body: body, bearer: updated.access, pushToken: pushToken)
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
            let v2 = current.usesV2
            let path = v2 ? KakaV2Path.authTokenRefresh.rawValue : "/cipher/pass/renew"
            let key = v2 ? "refreshToken" : "renewalPass"
            let body = try KakaRemoteClient.json([key: original.refresh])
            let task = Task {
                let content = try await client.gateway(path, body: body)
                return try Credentials(KakaRemoteClient.object(content), replacing: original, v2: v2)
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
        for field in ["nickname", "castMoniker"] {
            if let value = profile[field] as? String {
                let name = value.trimmingCharacters(in: .whitespacesAndNewlines)
                var available = 24
                let prefix = name.prefix { character in
                    let size = String(character).utf16.count
                    guard size <= available else { return false }
                    available -= size
                    return true
                }
                if !prefix.isEmpty { return String(prefix) }
            }
        }
        return nil
    }

    private func verifyProfile(_ profile: [String: Any], expectedUser: Int64) throws {
        if let marker = profile["userId"] ?? profile["voyagerBadge"], !(marker is NSNull) {
            guard let identifier = KakaRemoteClient.userID(marker), identifier == 0 || identifier == expectedUser else {
                throw Failure.sessionChanged
            }
        }
    }

    private func matchingWorkspace(_ token: UUID, client: KakaRemoteClient) throws -> Workspace {
        guard let workspace = try loadWorkspace(), workspace.token == token,
              workspace.scope == client.configuration.scope else { throw Failure.sessionChanged }
        return workspace
    }

    private func active(_ token: UUID) throws -> Workspace {
        guard token == verifiedSession else { throw Failure.sessionChanged }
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
        client = service
        return service
    }

    private func expire(_ token: UUID) throws {
        guard try loadWorkspace()?.token == token else { return }
        try writeKeychain(nil, account: "session")
        verifiedSession = nil
        if pushRegistration?.session == token { pushRegistration = nil }
        runtime = nil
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
