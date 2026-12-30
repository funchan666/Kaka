import SwiftUI
import UIKit

enum KakaNativeTab: String, CaseIterable {
    case live, voice, moments, messages, profile
}

enum KakaNativeRoute: Equatable {
    case room(KakaNativeRoom)
    case host(KakaNativeHost)
}

struct KakaBlockUpdates<ID: Hashable> {
    private var started: UInt64 = 0
    private var applied: UInt64 = 0
    private var pending: [ID: Bool] = [:]

    mutating func beginRead() -> UInt64 {
        started += 1
        return started
    }

    mutating func confirm(_ id: ID, blocked: Bool) {
        applied = started
        pending[id] = blocked
    }

    mutating func merge(_ snapshot: Set<ID>, read: UInt64) -> Set<ID>? {
        guard read > applied else { return nil }
        applied = read
        pending = pending.filter { snapshot.contains($0.key) != $0.value }
        var result = snapshot
        for (id, blocked) in pending {
            if blocked { result.insert(id) } else { result.remove(id) }
        }
        return result
    }
}

@MainActor
final class KakaNativeStore: ObservableObject {
    @Published private(set) var session: KakaAccountStore.Session?
    @Published private(set) var restoring = true
    @Published private(set) var pendingAdultConfirmation: KakaAccountStore.Session?
    @Published private(set) var busy = false
    @Published var error: String?
    @Published private(set) var startupError: String?
    @Published var tab: KakaNativeTab = .live
    @Published private(set) var route: KakaNativeRoute?
    @Published private(set) var notice: String?
    @Published private(set) var record: [String: Any] = [:]
    @Published private(set) var knownRooms: [String: KakaNativeRoom] = [:]
    @Published private var endedLiveRooms: [String: (channel: String, expires: Date)] = [:]
    @Published private(set) var following: [KakaNativeHost] = []
    @Published private(set) var studioVisited = false
    @Published var studioOpen = false
    @Published var studioChallenge: VavaChallenge?
    @Published var verseRoom: KakaNativeRoom?
    @Published var verseDraftID: String?
    @Published var practiceScore: [String: Any]?

    private var recordRevision = 0
    private var recordTail: Task<Void, Never>?
    private var followingLoad: Task<[KakaNativeHost], Error>?
    private(set) var followingLoaded = false
    @Published private(set) var blockedMemberIDs = Set<Int64>()
    private var blockUpdates = KakaBlockUpdates<Int64>()
    private var followChanges: Set<Int64> = []
    private var noticeTimer: Task<Void, Never>?
    private var history: [KakaNativeRoute] = []
    private var liveRoomOrder: [String] = []
    @Published private var openSheets: Set<UUID> = []
    private var restoreAttempt = false

    var followedIDs: Set<Int64> { Set(following.map(\.id)) }
    var hasOpenSheet: Bool { studioOpen || !openSheets.isEmpty }

    func setSheet(_ id: UUID, presented: Bool) {
        if presented { openSheets.insert(id) }
        else { openSheets.remove(id) }
    }

    func restore() async {
        guard !restoreAttempt, session == nil else { return }
        restoreAttempt = true
        restoring = true
        startupError = nil
        defer {
            restoreAttempt = false
            restoring = false
        }
        do {
            guard case .session(let stored) = try await KakaAccountStore.shared.perform(.session) else {
                throw KakaAccountStore.Failure.storage
            }
            if let stored {
                if stored.adultConfirmed { try await activate(stored) }
                else { pendingAdultConfirmation = stored }
            }
        } catch {
            startupError = message(error)
        }
    }

    func resolveAdultConfirmation(accepted: Bool) async {
        guard !busy, let account = pendingAdultConfirmation else { return }
        busy = true
        error = nil
        defer { busy = false }
        do {
            if accepted {
                try await KakaAccountStore.shared.confirmAdult(account.token)
                var confirmed = account
                confirmed.adultConfirmed = true
                try await activate(confirmed)
            } else {
                _ = try await KakaAccountStore.shared.perform(.signOut(account.token))
                await KakaRoomChat.signOut(session: account.token)
            }
            pendingAdultConfirmation = nil
        } catch {
            self.error = message(error)
        }
    }

    @discardableResult
    func signIn(_ method: KakaAccountStore.Login, accepted: Bool) async -> KakaAccountStore.Failure? {
        guard !busy, !restoring, session == nil, pendingAdultConfirmation == nil else { return .unavailable }
        error = nil
        guard accepted, KakaWebPage.terms.published != nil, KakaWebPage.privacy.published != nil else {
            error = "Confirm you’re 18 or older and accept the terms to continue."
            return .invalidInput
        }
        busy = true
        defer { busy = false }
        do {
            guard case .session(let account?) = try await KakaAccountStore.shared.perform(.login(method)) else {
                throw KakaAccountStore.Failure.authRejected
            }
            do {
                try await activate(account)
            } catch {
                _ = try? await KakaAccountStore.shared.perform(.signOut(account.token))
                throw error
            }
        } catch {
            if case .email = method, (error as? KakaAccountStore.Failure) == .authRejected {
                self.error = "Check your email and password. After five failed attempts, wait 15 minutes to try again."
            } else {
                self.error = message(error)
            }
            return (error as? KakaAccountStore.Failure) ?? .unavailable
        }
        return nil
    }

    private func activate(_ account: KakaAccountStore.Session) async throws {
        let result = try await KakaAccountStore.shared.perform(.read(account.token))
        guard case .record(let snapshot) = result else { throw KakaAccountStore.Failure.storage }
        if let serialized = snapshot.recordJSON {
            guard let saved = try JSONSerialization.jsonObject(with: Data(serialized.utf8)) as? [String: Any] else {
                throw KakaAccountStore.Failure.storage
            }
            record = saved
        } else {
            record = [
                "schema": 1,
                "profile": ["style": ""],
                "favorites": [String](),
                "notes": [[String: Any]](), "scores": [[String: Any]](), "reports": [[String: Any]](),
            ]
        }
        recordRevision = snapshot.revision
        tab = .live
        KakaServiceBridge.service = account.service
        session = account
        Task { [weak self] in
            guard self?.session?.token == account.token else { return }
            await self?.refreshBlockedMembers()
        }
        Task { await KakaCommerce.shared.resume(session: account.token) }
    }

    func select(_ tab: KakaNativeTab) {
        studioOpen = false
        self.tab = tab
        history.removeAll()
        route = nil
        practiceScore = nil
    }

    func open(_ route: KakaNativeRoute) {
        if route == self.route { return }
        if case .room(let room) = route, let host = room.host ?? knownRooms[room.id]?.host,
           blockedMemberIDs.contains(host.id) {
            notify("You blocked this host. Manage blocked accounts in Safety & reports.")
            return
        }
        if let current = self.route { history.append(current) }
        if case .room(let room) = route, practiceScore?["roomID"] as? String != room.id {
            practiceScore = nil
        }
        self.route = route
    }

    func resolveRoom(id: Int64, voice: Bool) async throws -> KakaNativeRoom? {
        guard id > 0 else { return nil }
        if voice {
            return knownRooms["party-\(id)"] ?? KakaNativeRoom.voiceInvitation(roomID: id)
        }
        let data = try await request("getLiveRoom", ["roomId": id])
        guard let fields = data as? [String: Any] else { return nil }
        return [fields, fields["detail"] as? [String: Any]].compactMap { $0 }
            .compactMap { KakaNativeRoom.parse($0, kind: .live) }.first { $0.serverID == id }
    }

    func openLive(_ room: KakaNativeRoom, lineup: [KakaNativeRoom]) {
        liveRoomOrder = lineup.flatMap { $0.kind == .live ? [$0.id] : [] }
        open(.room(room))
    }

    func adjacentLiveRoom(to room: KakaNativeRoom, forward: Bool) -> KakaNativeRoom? {
        guard room.kind == .live, let position = liveRoomOrder.firstIndex(of: room.id) else { return nil }
        let candidates = forward ? Array(liveRoomOrder.dropFirst(position + 1)) : Array(liveRoomOrder.prefix(position).reversed())
        return candidates.lazy.compactMap { id -> KakaNativeRoom? in
            guard !self.isHidden(id), let candidate = self.knownRooms[id], !self.isLiveEnded(candidate) else { return nil }
            return candidate
        }.first
    }

    func markLiveEnded(_ room: KakaNativeRoom) {
        guard room.kind == .live else { return }
        let now = Date()
        endedLiveRooms = endedLiveRooms.filter { $0.value.expires > now }
        endedLiveRooms[room.id] = (room.channel, now.addingTimeInterval(120))
    }

    func isLiveEnded(_ room: KakaNativeRoom) -> Bool {
        guard room.kind == .live, let ended = endedLiveRooms[room.id], ended.expires > Date() else { return false }
        return ended.channel.isEmpty || room.channel.isEmpty || ended.channel == room.channel
    }

    func switchLiveRoom(from room: KakaNativeRoom, forward: Bool) {
        guard case .room(let current) = route, current.id == room.id,
              let next = adjacentLiveRoom(to: room, forward: forward) else { return }
        route = .room(next)
        guard let host = next.host?.id, let token = session?.token else { return }
        Task { [weak self] in
            guard let self, let result = try? await self.withAPI({ try await $0.discoverLiveRoomRecommend(anchorId: host) }),
                  self.session?.token == token, case .room(let current) = self.route, current.id == next.id else { return }
            var known = Set(self.liveRoomOrder)
            for entry in result.rows ?? [] {
                guard let id = entry.roomId, id > 0, !self.isHidden(String(id)), known.insert(String(id)).inserted else { continue }
                var fields: [String: Any] = ["roomId": id]
                fields["icon"] = entry.icon
                guard let candidate = self.knownRooms[String(id)] ?? KakaNativeRoom.parse(fields, kind: .live),
                      !self.isLiveEnded(candidate) else { continue }
                self.remember([candidate])
                self.liveRoomOrder.append(candidate.id)
            }
        }
    }

    func back() {
        while case .room(let room)? = history.last,
              let host = room.host ?? knownRooms[room.id]?.host, blockedMemberIDs.contains(host.id) {
            history.removeLast()
        }
        route = history.popLast()
        if route == nil { practiceScore = nil }
    }

    func openStudio(challenge: VavaChallenge? = nil) {
        if route != nil { select(tab) }
        studioChallenge = challenge
        studioVisited = true
        studioOpen = true
    }

    func openVerse(_ room: KakaNativeRoom) {
        verseDraftID = nil
        verseRoom = room
        openStudio()
    }

    func openDraft(_ id: String) {
        verseRoom = nil
        verseDraftID = id
        openStudio()
    }

    func rehearse(_ score: [String: Any], in room: KakaNativeRoom) {
        guard room.kind == .voice, !isHidden(room.id) else { return }
        select(.voice)
        var copy = score
        copy["roomID"] = room.id
        practiceScore = copy
        open(.room(room))
    }

    func remember(_ rooms: [KakaNativeRoom]) {
        for room in rooms { knownRooms[room.id] = room }
    }

    func isHidden(_ roomID: String) -> Bool {
        if let host = knownRooms[roomID]?.host, blockedMemberIDs.contains(host.id) { return true }
        return (record["reports"] as? [[String: Any]] ?? []).contains { $0["roomID"] as? String == roomID }
    }

    func updateRecord(_ change: @escaping (inout [String: Any]) throws -> Void) async throws {
        guard let token = session?.token else { throw KakaAccountStore.Failure.sessionChanged }
        let next = enqueueRecordUpdate(session: token, change)
        do {
            try await next.value
        } catch {
            if session?.token == token { expireIfNeeded(error) }
            throw error
        }
    }

    @discardableResult
    private func enqueueRecordUpdate(session token: UUID,
                                     _ change: @escaping (inout [String: Any]) throws -> Void) -> Task<Void, Error> {
        let previous = recordTail
        let next = Task { @MainActor in
            await previous?.value
            guard self.session?.token == token else { throw KakaAccountStore.Failure.sessionChanged }
            var draft = self.record
            try change(&draft)
            guard JSONSerialization.isValidJSONObject(draft) else { throw KakaRecordStore.Failure.invalidRecord }
            let data = try JSONSerialization.data(withJSONObject: draft, options: [.sortedKeys])
            let result = try await KakaAccountStore.shared.perform(
                .write(token, revision: self.recordRevision, record: String(decoding: data, as: UTF8.self))
            )
            guard self.session?.token == token, case .record(let saved) = result else {
                throw KakaAccountStore.Failure.sessionChanged
            }
            self.recordRevision = saved.revision
            self.record = draft
        }
        recordTail = Task { _ = try? await next.value }
        return next
    }

    func withAPI<T>(_ work: (KakaV2API) async throws -> T) async throws -> T {
        guard let token = session?.token else { throw KakaAccountStore.Failure.sessionChanged }
        do {
            let result = try await work(KakaV2API(session: token))
            guard session?.token == token else { throw CancellationError() }
            try Task.checkCancellation()
            return result
        } catch {
            if session?.token == token { expireIfNeeded(error) }
            throw error
        }
    }

    func request(_ request: KakaV2Request) async throws -> Any {
        try await withAPI { api in
            let data = try await KakaAccountStore.shared.call(request, session: api.session)
            return try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        }
    }

    func refreshBlockedMembers() async {
        guard session != nil else { return }
        let read = blockUpdates.beginRead()
        guard let response = try? await withAPI({ try await $0.userBlockIds() }),
              let rows = response.rows else { return }
        var snapshot = Set<Int64>()
        for row in rows {
            guard let id = KakaRemoteClient.userID((row as? [String: Any])?["userId"] ?? row),
                  id > 0, id != session?.userID else { return }
            snapshot.insert(id)
        }
        guard let ids = blockUpdates.merge(snapshot, read: read) else { return }
        if blockedMemberIDs != ids { blockedMemberIDs = ids }
        if following.contains(where: { ids.contains($0.id) }) {
            following.removeAll { ids.contains($0.id) }
        }
    }

    static let reportReasons: [(code: String, name: String)] = [
        ("SPAM", "Spam"), ("NUDITY", "Nudity"), ("HARASS", "Harassment"),
        ("FRAUD", "Scam or fraud"), ("UNDERAGE", "Underage user"), ("OTHER", "Other")
    ]

    func reportContent(_ id: Int64?, reason: String, roomID: Int64?, context: String?, note: String,
                       email: String, photos: [Data], generalFeedback: Bool) async throws {
        let reference = context?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimmed = [reference, note.trimmingCharacters(in: .whitespacesAndNewlines)]
            .filter { !$0.isEmpty }.joined(separator: "\n")
        let validTarget = generalFeedback ? (id == nil && roomID == nil && reference.isEmpty)
            : (Self.reportReasons.contains { $0.code == reason } && (id.map { $0 > 0 } ?? !reference.isEmpty))
        guard let session, validTarget, id != session.userID, !reason.isEmpty,
              trimmed.utf16.count <= 200, photos.count <= 3 else {
            throw KakaAccountStore.Failure.invalidInput
        }
        var urls: [String] = []
        for jpeg in photos {
            try Task.checkCancellation()
            guard self.session?.token == session.token else { throw KakaAccountStore.Failure.sessionChanged }
            let url = try await KakaAvatarUpload.shared.uploadRoomCover(jpeg, session: session.token)
            urls.append(url)
        }
        try Task.checkCancellation()
        guard self.session?.token == session.token else { throw KakaAccountStore.Failure.sessionChanged }
        let result = try await withAPI {
            try await $0.feedbackSave(feedbackType: reason, targetUserId: id, roomId: roomID.flatMap { $0 > 0 ? $0 : nil },
                                      suggestion: trimmed.isEmpty ? nil : trimmed, email: email.isEmpty ? nil : email,
                                      pics: urls.isEmpty ? nil : urls)
        }
        if result.raw as? Bool == false || (result.raw as? [String: Any])?["success"] as? Bool == false {
            throw KakaAccountStore.Failure.rejected
        }
    }

    func setMemberBlocked(_ id: Int64, blocked: Bool, expectedAccount: String? = nil) async throws {
        guard let session, id > 0, id != session.userID else { throw KakaAccountStore.Failure.invalidInput }
        do {
            try await KakaRoomChat.setBlocked(userID: id, blocked: blocked, session: session.token,
                                               expectedAccount: expectedAccount)
            guard self.session?.token == session.token else { throw CancellationError() }
            blockUpdates.confirm(id, blocked: blocked)
            if blocked {
                blockedMemberIDs.insert(id)
                followingLoad?.cancel()
                following.removeAll { $0.id == id }
            } else {
                blockedMemberIDs.remove(id)
            }
            followingLoaded = false
        } catch {
            if self.session?.token == session.token { expireIfNeeded(error) }
            throw error
        }
    }

    func request(_ operation: String, _ input: [String: Any] = [:]) async throws -> Any {
        guard let token = session?.token else { throw KakaAccountStore.Failure.sessionChanged }
        do {
            let result: Any
            if operation == "creator.blocked" || operation == "creator.block" {
                guard let id = input["userID"] as? Int64, id > 0, let route else {
                    throw KakaAccountStore.Failure.invalidInput
                }
                let currentHostID: Int64?
                switch route {
                case .host(let host):
                    currentHostID = host.id
                case .room(let room) where operation == "creator.blocked":
                    currentHostID = room.host?.id ?? knownRooms[room.id]?.host?.id
                default:
                    currentHostID = nil
                }
                guard currentHostID == id else { throw KakaAccountStore.Failure.invalidInput }
                if operation == "creator.block" {
                    guard input.count == 2, let blocked = input["blocked"] as? Bool else {
                        throw KakaAccountStore.Failure.invalidInput
                    }
                    try await setMemberBlocked(id, blocked: blocked)
                    result = blocked
                } else {
                    guard input.count == 1 else { throw KakaAccountStore.Failure.invalidInput }
                    result = try await KakaRoomChat.isBlocked(userID: id, session: token)
                }
            } else {
                let data = try await KakaServiceBridge.perform(operation: operation, input: input, session: token)
                result = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
            }
            guard session?.token == token else { throw CancellationError() }
            try Task.checkCancellation()
            return result
        } catch {
            if session?.token == token { expireIfNeeded(error) }
            throw error
        }
    }

    func loadFollowing(force: Bool = false) async throws {
        if followingLoaded && !force { return }
        if let followingLoad {
            _ = try await followingLoad.value
            return
        }
        guard let token = session?.token else { throw KakaAccountStore.Failure.sessionChanged }
        let load = Task { @MainActor in
            var ids = Set<Int64>()
            var hosts: [KakaNativeHost] = []
            var page = 1
            while true {
                let response = try await self.withAPI { api in
                    try await api.userRelations(currentPage: page, pageSize: 20, type: 3)
                }
                guard let rows = response.rows, self.session?.token == token else { throw KakaAccountStore.Failure.rejected }
                let previous = ids.count
                for row in rows {
                    if let fields = row.raw as? [String: Any], let host = KakaNativeHost.parse(fields),
                       ids.insert(host.id).inserted { hosts.append(host) }
                }
                if rows.count < 20 || previous == ids.count { break }
                page += 1
            }
            try Task.checkCancellation()
            self.following = hosts.filter { !self.blockedMemberIDs.contains($0.id) }
            self.followingLoaded = true
            return hosts
        }
        followingLoad = load
        defer { if session?.token == token { followingLoad = nil } }
        _ = try await load.value
    }


    func toggleFollow(_ host: KakaNativeHost) async throws {
        guard let token = session?.token else { throw KakaAccountStore.Failure.sessionChanged }
        guard followChanges.insert(host.id).inserted else { return }
        defer { if session?.token == token { followChanges.remove(host.id) } }
        try await loadFollowing()
        guard !blockedMemberIDs.contains(host.id) else { throw KakaAccountStore.Failure.unavailable }
        let follow = !followedIDs.contains(host.id)
        _ = try await request("setRelationship", ["followUserId": host.id, "followType": follow ? 1 : 2])
        guard session?.token == token else { throw CancellationError() }
        if follow && !blockedMemberIDs.contains(host.id) { following.append(host) }
        else { following.removeAll { $0.id == host.id } }
    }

    func signOut(deleting: Bool = false) async throws {
        guard let token = session?.token else { return }
        await recordTail?.value
        guard session?.token == token else { return }
        let result = try await KakaAccountStore.shared.perform(deleting ? .delete(token) : .signOut(token))
        guard session?.token == token else { return }
        clearSession()
        if case .deleted(localRecordsRemoved: false) = result {
            error = "Account deletion accepted. Some drafts couldn’t be removed from this device. Contact vava_servicehelp@outlook.com for help."
        }
        await KakaRoomChat.signOut(session: token)
    }

    func expireIfNeeded(_ error: Error) {
        guard let token = session?.token, let failure = error as? KakaAccountStore.Failure,
              failure == .expired || failure == .sessionChanged else { return }
        Task { [weak self] in
            do {
                _ = try await KakaAccountStore.shared.remoteUserID(session: token)
            } catch KakaAccountStore.Failure.sessionChanged {
                guard let self, self.session?.token == token else { return }
                self.clearSession()
                self.error = "Your session ended. Please log in again."
                await KakaRoomChat.signOut(session: token)
            } catch {
                guard let self, self.session?.token == token else { return }
                self.notify(self.message(error))
            }
        }
    }

    private func clearSession() {
        if let token = session?.token { KakaPushNotifications.shared.end(token) }
        KakaAvatarUpload.shared.cancelPicker()
        KakaServiceBridge.service = nil
        session = nil
        blockUpdates = KakaBlockUpdates()
        blockedMemberIDs.removeAll()
        error = nil
        noticeTimer?.cancel()
        notice = nil
        record = [:]
        recordRevision = 0
        recordTail = nil
        knownRooms = [:]
        endedLiveRooms = [:]
        liveRoomOrder = []
        openSheets = []
        followingLoad?.cancel()
        followingLoad = nil
        followingLoaded = false
        following.removeAll()
        followChanges.removeAll()
        verseRoom = nil
        verseDraftID = nil
        studioVisited = false
        studioChallenge = nil
        select(.live)
    }

    func notify(_ text: String) {
        noticeTimer?.cancel()
        notice = text
        noticeTimer = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_200_000_000)
            if !Task.isCancelled { self?.notice = nil }
        }
    }

    func message(_ error: Error) -> String {
        let code: String
        switch error {
        case let failure as KakaAccountStore.Failure: code = failure.rawValue
        case let failure as KakaRealtimeMedia.Failure: code = failure.rawValue
        case let failure as KakaAvatarUpload.Failure: code = failure.rawValue
        case let failure as KakaLiveGifts.Failure: code = failure.rawValue
        case let detail as LocalizedError:
            if let message = detail.errorDescription, !message.isEmpty, !VavaEnglish.containsHan(message) {
                return message
            }
            return "The request could not be completed. Try again."
        default:
            return "The request could not be completed. Try again."
        }
        return Self.messages[code] ?? "The service couldn’t complete the request. Try again."
    }

    private static let messages = [
        "verse-busy": "You’ve reached the writing limit. Please try again in a minute.",
        "verse-unavailable": "Couldn’t generate a verse right now. Please try again later.",
        "auth-input": "Check your account details and try again.",
        "auth-rejected": "We couldn’t sign you in. Please try again.",
        "service-unconfigured": "The service connection has not been configured.",
        "service-network": "Couldn’t reach the service. Check your connection and try again.",
        "service-unavailable": "This service isn’t available right now.",
        "room-password-locked": "Too many password attempts. Try again later.",
        "room-unavailable": "This room is no longer available.",
        "room-restricted": "You can’t enter this room.",
        "live-room-ended": "This live has ended.",
        "service-session-expired": "Your session ended. Please log in again.",
        "session-changed": "Your session ended. Please log in again.",
        "storage-error": "Couldn’t open your saved work. Try again.",
        "media-unavailable": "Room audio and video aren’t available in this build.",
        "media-invalid-room": "This room is no longer available.",
        "media-busy": "Another room connection is in progress.",
        "media-connection": "Couldn’t connect to the room. Try joining again.",
        "media-timeout": "The room took too long to respond. Try joining again.",
        "media-cancelled": "The room connection ended.",
        "media-permission": "Allow microphone access in Settings to speak in a voice room.",
        "media-seat": "That seat is no longer available. Try another seat.",
        "media-heartbeat": "Your microphone connection ended. Join the seat again to speak.",
        "avatar-busy": "Finish the current photo update first.",
        "avatar-presentation": "Couldn’t open the photo picker. Please try again.",
        "avatar-camera-denied": "Camera access is off. Turn it on in Settings or choose a photo from your library.",
        "avatar-camera-restricted": "Camera access is restricted on this device. You can still choose a photo from your library.",
        "avatar-camera-unavailable": "The camera is unavailable. Try again later or choose a photo from your library.",
        "avatar-image": "We couldn’t open that photo. Try a different one.",
        "avatar-upload": "We couldn’t upload the photo. Check your connection and try again.",
        "avatar-response": "We couldn’t update your profile photo. Please try again.",
        "gift-unavailable": "Gifts aren’t available in this live room.",
        "gift-refresh": "The gift or its price changed. Refresh the list to review it again.",
        "gift-busy": "Another gift request is in progress.",
        "gift-balance": "Your balance is too low for this gift.",
    ]
}

enum KakaTheme {
    private static func adaptive(_ day: UInt32, _ night: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? night : day
            return UIColor(red: CGFloat(rgb >> 16) / 255,
                           green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }

    static let paper = Color(.sRGB, red: 242 / 255, green: 248 / 255, blue: 255 / 255)
    static let base = adaptive(0xF2F7FF, 0x101729)
    static let surface = adaptive(0xFFFFFF, 0x202C46)
    static let control = adaptive(0xE4EEFF, 0x324364)
    static let ink = adaptive(0x122345, 0xF8FBFF)
    static let muted = adaptive(0x526482, 0xC4D3EB)
    static let accent = adaptive(0x214ED1, 0xADC9FF)
    static let voiceAccent = adaptive(0x006786, 0x89E5FF)
    static let liveAccent = adaptive(0xB43642, 0xFFAD9E)
    static let gold = Color(.sRGB, red: 1, green: 0.82, blue: 0.31)
    static let rankInk = adaptive(0xA45A00, 0xFFD76A)
    static let sky = Color(.sRGB, red: 0.24, green: 0.68, blue: 1)
    static let cobalt = Color(.sRGB, red: 0.12, green: 0.30, blue: 0.86)
    static let line = ink.opacity(0.12)
}

extension View {
    @ViewBuilder
    func kakaGlass<S: InsettableShape>(_ shape: S, tint: Color? = nil, interactive: Bool = false) -> some View {
        modifier(KakaGlassSurface(shape: shape, tint: tint, interactive: interactive))
    }
}

private struct KakaGlassSurface<S: InsettableShape>: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.isEnabled) private var enabled
    let shape: S
    let tint: Color?
    let interactive: Bool

    func body(content: Content) -> some View {
        let solid = reduceTransparency || contrast == .increased
        let fill = tint ?? KakaTheme.control
        if #available(iOS 26.0, *) {
            content
                .background(solid ? fill : Color.clear, in: shape)
                .glassEffect(solid ? .identity : .regular.tint(tint).interactive(interactive && enabled), in: shape)
        } else {
            content.background {
                if solid || tint != nil {
                    shape.fill(fill)
                } else {
                    shape.fill(.ultraThinMaterial)
                        .overlay(shape.fill(KakaTheme.base.opacity(0.32)))
                }
            }
        }
    }
}

struct KakaGlassGroup<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 2) { content() }
        } else {
            content()
        }
    }
}

struct KakaControlSurface: ViewModifier {
    var fill = KakaTheme.control

    func body(content: Content) -> some View {
        content.background(fill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

struct KakaRelayImage<Content: View>: View {
    let url: URL?
    let content: (AsyncImagePhase) -> Content
    @State private var resolved: URL?
    @State private var phase: AsyncImagePhase = .empty

    init(url: URL?, @ViewBuilder content: @escaping (AsyncImagePhase) -> Content) {
        self.url = url
        self.content = content
    }

    var body: some View {
        ZStack { content(resolved == url ? phase : .empty) }
            .task(id: url) {
                resolved = nil
                phase = .empty
                guard let source = url else { return }
                do {
                    let data = try await KakaAccountStore.shared.imageData(source)
                    try Task.checkCancellation()
                    guard let image = UIImage(data: data) else { throw URLError(.cannotDecodeContentData) }
                    resolved = source
                    phase = .success(Image(uiImage: image))
                } catch {
                    guard !Task.isCancelled else { return }
                    resolved = source
                    phase = .failure(error)
                }
            }
    }
}

struct KakaNativeImage: View {
    let asset: String
    private let remote: URL?
    private let isMedia: Bool

    init(asset: String) {
        self.asset = asset
        remote = nil
        isMedia = false
    }

    init(asset: String, remote: URL?) {
        self.asset = asset
        self.remote = remote
        isMedia = true
    }

    static func canDisplay(_ url: URL) -> Bool {
        url.scheme?.lowercased() == "https" && url.host != nil && url.user == nil && url.password == nil
    }

    @ViewBuilder
    var body: some View {
        if let remote {
            if Self.canDisplay(remote) {
                KakaRelayImage(url: remote) { phase in
                    if let image = phase.image { image.resizable() }
                    else { KakaTheme.surface }
                }
            } else {
                KakaTheme.surface
            }
        } else {
            local
        }
    }

    @ViewBuilder
    private var local: some View {
        if let image = Self.bundled(asset) ?? UIImage(named: asset) {
            let glyph = Image(uiImage: image).renderingMode(.template).resizable()
            if isMedia {
                KakaTheme.surface.overlay {
                    glyph.scaledToFit()
                        .frame(maxWidth: 32, maxHeight: 32)
                        .padding(3)
                        .foregroundStyle(KakaTheme.muted)
                }
            } else {
                glyph.flipsForRightToLeftLayoutDirection(asset == "line-next.png")
            }
        } else {
            KakaTheme.surface
        }
    }

    private static let cache = NSCache<NSString, UIImage>()

    private static func bundled(_ name: String) -> UIImage? {
        if let cached = cache.object(forKey: name as NSString) { return cached }
        guard let url = Bundle.main.url(forResource: name, withExtension: nil, subdirectory: "controls"),
              let image = UIImage(contentsOfFile: url.path) else { return nil }
        cache.setObject(image, forKey: name as NSString)
        return image
    }
}

struct KakaPortrait: View {
    let url: URL?
    let size: CGFloat

    var body: some View {
        KakaNativeImage(asset: "line-profile.png", remote: url)
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(Circle())
            .accessibilityHidden(true)
    }
}
