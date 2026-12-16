import SwiftUI

extension KakaVoiceManagementContext {
    enum ModerationSection: String, CaseIterable {
        case members = "Members"
        case blocklist = "Room bans"
    }

    enum ModerationAction: Equatable {
        case administrator(Bool)
        case kick
        case block
        case unblock

        var title: String {
            switch self {
            case .administrator(let add): return add ? "Make administrator" : "Remove administrator"
            case .kick: return "Remove from room"
            case .block: return "Ban from this room"
            case .unblock: return "Lift room ban"
            }
        }
    }

    struct ModerationMember: Identifiable {
        let id: Int64
        let name: String
        let portrait: URL?
        let offset: Int64

        init?(_ fields: [String: Any], offset: Int64) {
            guard let id = KakaRoomFields.id(fields, keys: ["userId"]) else { return nil }
            self.id = id
            self.offset = offset
            let name = KakaRoomFields.text(fields, "nickname", "nickName", "name")
            self.name = name.isEmpty ? "Member \(id)" : String(name.prefix(80))
            self.portrait = KakaRoomFields.url(KakaRoomFields.text(fields, "avatar", "icon"))
        }
    }

    enum ModerationFailure: LocalizedError {
        case targetChanged, seatChanged

        var errorDescription: String? {
            switch self {
            case .targetChanged: return "This member’s room status changed. Refresh the list and try again."
            case .seatChanged: return "This mic seat changed. Refresh the list and try again."
            }
        }
    }

    enum SeatAction: Equatable {
        case lock(Bool)
        case mute(Bool)
        case host(Bool)
        case removeOccupant

        var title: String {
            switch self {
            case .lock(let locked): return locked ? "Lock seat" : "Unlock seat"
            case .mute(let mute): return mute ? "Mute seat" : "Unmute seat"
            case .host(let enable): return enable ? "Make host seat" : "Clear host seat"
            case .removeOccupant: return "Remove from seat"
            }
        }
    }

    @MainActor
    func loadManagedSeats(in store: KakaNativeStore) async throws -> [KakaRealtimeMedia.VoiceStageSeat] {
        try await requirePermission(in: store)
        return try await currentSeats(in: store)
    }

    @MainActor
    func seatActions(for expected: KakaRealtimeMedia.VoiceStageSeat, in store: KakaNativeStore) async throws -> [SeatAction] {
        let actor = try await requirePermission(in: store)
        return try await verifiedSeatActions(for: expected, actor: actor, in: store)
    }

    @MainActor
    func changeSeat(_ expected: KakaRealtimeMedia.VoiceStageSeat, action: SeatAction, in store: KakaNativeStore) async throws {
        let actor = try await requirePermission(in: store)
        guard let entered = state(in: store) else { throw CancellationError() }
        let latest = try await verifiedSeatActions(for: expected, actor: actor, in: store)
        guard latest.contains(action) else { throw ModerationFailure.seatChanged }
        guard let room = state(in: store) else { throw CancellationError() }
        guard room.hasRoomIdentity, entered.sameRoom(as: room) else { throw Failure.layoutChanged }
        var fields: [String: Any] = ["roomId": roomID, "yxRoomId": room.messagingRoom,
                                     "roomTempId": room.templateID, "seatIndex": expected.index]
        let operation: String
        switch action {
        case .lock(let locked):
            operation = "voice.management.lockSeat"
            fields["operatorType"] = locked ? 8 : 9
        case .mute(let mute):
            operation = "voice.management.muteSeat"
            fields["operatorType"] = mute ? 6 : 7
        case .host(let enable):
            operation = enable ? "voice.management.setHostSeat" : "voice.management.closeHostSeat"
        case .removeOccupant:
            guard let userID = expected.occupant else { throw ModerationFailure.seatChanged }
            operation = "voice.management.removeOccupant"
            fields["targetUserId"] = userID
            fields["operatorType"] = 3
        }
        _ = try await store.request(operation, fields)
        guard state(in: store) != nil else { throw CancellationError() }
    }

    @MainActor
    private func verifiedSeatActions(for expected: KakaRealtimeMedia.VoiceStageSeat, actor: MemberRole,
                                    in store: KakaNativeStore) async throws -> [SeatAction] {
        let seats = try await currentSeats(in: store)
        guard let seat = seats.first(where: { $0.index == expected.index }),
              seat.occupant == expected.occupant, seat.locked == expected.locked,
              seat.seatMicEnabled == expected.seatMicEnabled, seat.hostSeat == expected.hostSeat,
              seat.audioSeat, expected.audioSeat else { throw ModerationFailure.seatChanged }
        var actions: [SeatAction] = []
        if let userID = seat.occupant, userID != actor.userID {
            let target = try await roomRole(for: userID, in: store)
            guard !target.isProtected else { throw Failure.permission }
            actions.append(.removeOccupant)
        } else if seat.occupant == nil {
            actions.append(.lock(!seat.locked))
        }
        if !seat.locked, let enabled = seat.seatMicEnabled { actions.append(.mute(enabled)) }
        if actor.canAssignAdministrators, let host = seat.hostSeat, host || (!seat.locked && seat.occupant == nil) {
            actions.append(.host(!host))
        }
        guard !actions.isEmpty else { throw Failure.permission }
        return actions
    }

    @MainActor
    private func currentSeats(in store: KakaNativeStore) async throws -> [KakaRealtimeMedia.VoiceStageSeat] {
        guard state(in: store) != nil else { throw CancellationError() }
        let seats = try await KakaNativeRoomRuntime.shared.media.voiceModerationSeats(roomID: roomID, session: session)
        guard state(in: store) != nil else { throw CancellationError() }
        return seats
    }

    @MainActor
    func loadModerationPage(_ section: ModerationSection, offset: Int64, in store: KakaNativeStore)
        async throws -> (members: [ModerationMember], nextOffset: Int64?) {
        let manager = try await requirePermission(in: store)
        return try await moderationPage(section, offset: offset, manager: manager, in: store)
    }

    @MainActor
    func moderationActions(for member: ModerationMember, in section: ModerationSection,
                           store: KakaNativeStore) async throws -> [ModerationAction] {
        let manager = try await requirePermission(in: store)
        guard member.id != manager.userID else { throw Failure.permission }
        if section == .blocklist { return [.unblock] }
        let target = try await roomRole(for: member.id, in: store)
        guard !target.isProtected else { return [] }
        if manager.canAssignAdministrators { return [.administrator(!target.isRoomAdmin), .kick, .block] }
        return [.kick, .block]
    }

    @MainActor
    func moderate(_ action: ModerationAction, member: ModerationMember, section: ModerationSection,
                  in store: KakaNativeStore) async throws {
        let manager = try await requirePermission(in: store)
        guard let entered = state(in: store) else { throw CancellationError() }
        let roster = try await moderationPage(section, offset: member.offset, manager: manager, in: store)
        guard let latest = roster.members.first(where: { $0.id == member.id }) else {
            throw ModerationFailure.targetChanged
        }
        if section == .members {
            let target = try await roomRole(for: latest.id, in: store)
            guard !target.isProtected else { throw Failure.permission }
            if case .administrator(let add) = action {
                guard manager.canAssignAdministrators else { throw Failure.permission }
                guard add != target.isRoomAdmin else { throw ModerationFailure.targetChanged }
            }
        }
        guard let current = state(in: store) else { throw CancellationError() }
        guard entered.hasRoomIdentity, entered.sameRoom(as: current) else { throw Failure.layoutChanged }
        let operation: String
        var fields: [String: Any] = ["roomId": roomID]
        switch (section, action) {
        case (.members, .administrator(let add)):
            operation = "voice.management.administrator"
            fields["userId"] = latest.id
            fields["operationType"] = add ? 1 : 2
        case (.members, .kick), (.members, .block):
            operation = "voice.management.kick"
            fields["targetUserId"] = latest.id
            let seats = try await currentSeats(in: store)
            guard let active = state(in: store), active.sameRoom(as: current) else { throw Failure.layoutChanged }
            fields["yxRoomId"] = current.messagingRoom
            fields["seatIndex"] = seats.first { $0.occupant == latest.id }?.index ?? -1
            fields["banType"] = action == .block ? 2 : 1
        case (.blocklist, .unblock):
            operation = "voice.management.unblock"
            fields["targetUserId"] = latest.id
        default:
            throw Failure.permission
        }
        _ = try await store.request(operation, fields)
        guard state(in: store) != nil else { throw CancellationError() }
    }

    @MainActor
    private func moderationPage(_ section: ModerationSection, offset: Int64, manager: MemberRole, in store: KakaNativeStore)
        async throws -> (members: [ModerationMember], nextOffset: Int64?) {
        guard state(in: store) != nil else { throw CancellationError() }
        let operation = section == .members ? "voice.management.members" : "voice.management.blocklist"
        var input: [String: Any] = ["roomId": roomID]
        if section == .members {
            if offset > 0 { input["offset"] = offset }
            input["type"] = manager.value == 1 ? 1 : 0
            input["pageSize"] = 20
        }
        let source = try await store.request(operation, input)
        guard state(in: store) != nil else { throw CancellationError() }
        guard source is [[String: Any]] || source is [String: Any] else { throw KakaRemoteClient.Fault.response }
        let rows = KakaRoomFields.rows(source, keys: ["rows", "records", "list", "data", "result", "items", "viewers"])
        var seen = Set<Int64>()
        let members = rows.compactMap { ModerationMember($0, offset: offset) }
            .filter { $0.id != manager.userID && seen.insert($0.id).inserted }
        let cursor = KakaRemoteClient.userID(rows.last?["score"]) ?? 0
        let more = section == .members && rows.count >= 20 && cursor > 0 && cursor != offset
        return (members, more ? cursor : nil)
    }
}

@MainActor
struct KakaVoiceRoomModeration: View {
    @EnvironmentObject private var store: KakaNativeStore
    let context: KakaVoiceManagementContext

    @State private var section: KakaVoiceManagementContext.ModerationSection = .members
    @State private var members: [KakaVoiceManagementContext.ModerationMember] = []
    @State private var selected: KakaVoiceManagementContext.ModerationMember?
    @State private var actions: [KakaVoiceManagementContext.ModerationAction] = []
    @State private var confirming: KakaVoiceManagementContext.ModerationAction?
    @State private var offset: Int64 = 0
    @State private var hasMore = false
    @State private var busy = false
    @State private var feedback = ""

    var body: some View {
        KakaRoomSheet(title: selected?.name ?? "Manage members", locked: busy) {
            if busy { KakaRhythmProgress(title: "Updating room members") }
            if !feedback.isEmpty {
                KakaVoiceControlNotice(message: feedback)
            }
            if let selected {
                memberActions(selected)
            } else {
                roster
            }
        }
        .interactiveDismissDisabled(busy)
        .task(id: section) { await load(reset: true) }
    }

    private var roster: some View {
        VStack(alignment: .leading, spacing: 10) {
            let sections = KakaVoiceManagementContext.ModerationSection.allCases
            KakaSectionPicker(titles: sections.map(\.rawValue), selected: sections.firstIndex(of: section) ?? 0) { index in
                guard !busy, sections.indices.contains(index) else { return }
                members = []
                hasMore = false
                feedback = ""
                section = sections[index]
            }
            .disabled(busy)
            if !busy, members.isEmpty, feedback.isEmpty {
                KakaVoiceControlNotice(message: section == .members ? "No members to manage." : "The room blocklist is empty.")
            }
            ForEach(members) { member in
                Button {
                    Task { await inspect(member) }
                } label: {
                    HStack(spacing: 10) {
                        KakaVoiceControlIdentity(name: member.name, portrait: member.portrait,
                                                 subtitle: nil)
                        Spacer(minLength: 4)
                        KakaNativeImage(asset: "line-next.png")
                            .frame(width: 18, height: 18)
                            .accessibilityHidden(true)
                    }
                    .frame(minHeight: 44)
                    .padding(10)
                    .modifier(KakaVoiceControlSurface())
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(busy)
            }
            if hasMore {
                KakaRoomButton(title: "Show more") { Task { await load(reset: false) } }.disabled(busy)
            }
            KakaRoomButton(title: "Refresh") { Task { await load(reset: true) } }.disabled(busy)
        }
    }

    @ViewBuilder
    private func memberActions(_ member: KakaVoiceManagementContext.ModerationMember) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                KakaVoiceControlIdentity(name: member.name, portrait: member.portrait, subtitle: nil)
                Spacer(minLength: 4)
                if confirming == nil {
                    VavaSafetyButton(userID: member.id, name: member.name, context: "Party member",
                                     roomID: context.roomID, portrait: member.portrait)
                        .disabled(busy)
                }
            }
            if let confirming {
                Text("\(confirming.title) for \(member.name)?").font(.subheadline.weight(.semibold))
                KakaRoomActionGroup {
                    KakaRoomButton(title: confirming.title, asset: actionArtwork(confirming)) {
                        Task { await execute(confirming, member: member) }
                    }
                    KakaRoomButton(title: "Cancel") { self.confirming = nil }
                }
            } else {
                if actions.isEmpty, !busy, feedback.isEmpty {
                    Text("No actions available for this member.").font(.subheadline).foregroundStyle(KakaTheme.muted)
                }
                ForEach(actions.indices, id: \.self) { index in
                    let action = actions[index]
                    KakaRoomButton(title: action.title, asset: actionArtwork(action)) { confirming = action }
                }
                KakaRoomButton(title: "Back to list") {
                    selected = nil
                    feedback = ""
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(KakaVoiceControlSurface())
        .disabled(busy)
    }

    private func actionArtwork(_ action: KakaVoiceManagementContext.ModerationAction) -> String {
        switch action {
        case .administrator: return "line-ranks.png"
        case .kick, .block: return "line-stop.png"
        case .unblock: return "line-check.png"
        }
    }

    private func load(reset: Bool) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        feedback = ""
        let requested = reset ? 0 : offset
        do {
            let result = try await context.loadModerationPage(section, offset: requested, in: store)
            if reset { members = [] }
            var seen = Set(members.map(\.id))
            members += result.members.filter { seen.insert($0.id).inserted }
            hasMore = result.nextOffset != nil
            offset = result.nextOffset ?? 0
        } catch is CancellationError {
            return
        } catch {
            feedback = store.message(error)
        }
    }

    private func inspect(_ member: KakaVoiceManagementContext.ModerationMember) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        feedback = ""
        selected = member
        actions = []
        do {
            actions = try await context.moderationActions(for: member, in: section, store: store)
        } catch is CancellationError {
            return
        } catch {
            feedback = store.message(error)
        }
    }

    private func execute(_ action: KakaVoiceManagementContext.ModerationAction,
                         member: KakaVoiceManagementContext.ModerationMember) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        feedback = ""
        do {
            try await context.moderate(action, member: member, section: section, in: store)
            switch action {
            case .administrator: break
            case .kick, .block, .unblock: members.removeAll { $0.id == member.id }
            }
            selected = nil
            feedback = "Room updated."
        } catch is CancellationError {
            return
        } catch {
            feedback = store.message(error)
        }
        confirming = nil
    }
}

@MainActor
struct KakaVoiceRoomSeatControls: View {
    private typealias Seat = KakaRealtimeMedia.VoiceStageSeat
    private typealias Action = KakaVoiceManagementContext.SeatAction

    @EnvironmentObject private var store: KakaNativeStore
    let context: KakaVoiceManagementContext

    @State private var seats: [Seat] = []
    @State private var placing: Seat?
    @State private var candidates: [KakaVoiceManagementContext.ModerationMember] = []
    @State private var candidateOffset: Int64?
    @State private var selectedMember: KakaVoiceManagementContext.ModerationMember?
    @State private var pending: (Seat, Action)?
    @State private var choices: (Seat, [Action])?
    @State private var busy = false
    @State private var loaded = false
    @State private var feedback = ""

    var body: some View {
        KakaRoomSheet(title: "Manage mic seats", locked: busy) {
            if busy { KakaRhythmProgress(title: "Updating mic seats") }
            if !feedback.isEmpty {
                KakaVoiceControlNotice(message: feedback)
            }
            if let seat = placing {
                seatIdentity(seat)
                if let member = selectedMember {
                    KakaRoomButton(title: "Move \(member.name) to mic \(seat.index)") {
                        Task { await place(member, seat: seat) }
                    }.disabled(busy)
                } else {
                    ForEach(candidates) { member in
                        KakaStudioButton(title: member.name) { selectedMember = member }
                    }
                    if let offset = candidateOffset {
                        KakaRoomButton(title: "More members") { Task { await roster(seat, offset: offset) } }
                    } else if candidates.isEmpty && !busy { Text("No members available.") }
                }
                KakaRoomButton(title: "Cancel") { placing = nil; selectedMember = nil }.disabled(busy)
            } else if let (seat, action) = pending {
                VStack(alignment: .leading, spacing: 12) {
                    Text("\(action.title) \(seat.index)?").font(.headline)
                    seatIdentity(seat)
                    KakaRoomActionGroup {
                        KakaRoomButton(title: action.title, asset: "line-seat.png") { Task { await commit(seat, action: action) } }
                        KakaRoomButton(title: "Cancel") { pending = nil }
                    }
                    .disabled(busy)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .modifier(KakaVoiceControlSurface())
            } else if let (seat, actions) = choices {
                seatIdentity(seat)
                ForEach(actions.indices, id: \.self) { index in
                    KakaRoomButton(title: actions[index].title, asset: "line-seat.png") {
                        pending = (seat, actions[index])
                        choices = nil
                    }
                }
                KakaRoomButton(title: "Cancel") { choices = nil }
            } else {
                if loaded, !seats.contains(where: { $0.audioSeat }) {
                    KakaVoiceControlNotice(message: "No mic seats available.")
                }
                ForEach(seats.filter { $0.audioSeat }) { seat in
                    HStack(spacing: 10) {
                        seatIdentity(seat)
                        Spacer(minLength: 0)
                        if !seat.locked && seat.occupant == nil && seat.hostSeat != true {
                            KakaStageIconButton(title: "Move a member to mic \(seat.index)", artwork: "line-seat.png") {
                                Task { await roster(seat, offset: 0) }
                            }.disabled(busy)
                        }
                        KakaStageIconButton(title: "Manage seat \(seat.index)", artwork: "line-sliders.png",
                                            accent: KakaTheme.voiceAccent) {
                            Task { await select(seat) }
                        }
                        .disabled(busy)
                        if let user = seat.occupant {
                            VavaSafetyButton(userID: user, name: seat.name.isEmpty ? "Seat \(seat.index)" : seat.name,
                                             context: "Party seat #\(seat.index)", roomID: context.roomID, portrait: seat.portrait)
                                .id(user)
                                .disabled(busy)
                        }
                    }
                    .padding(10)
                    .modifier(KakaVoiceControlSurface())
                }
                KakaRoomButton(title: "Refresh seats") { Task { await load() } }.disabled(busy)
            }
        }
        .interactiveDismissDisabled(busy)
        .task { await load() }
    }

    private func seatIdentity(_ seat: Seat) -> some View {
        HStack(spacing: 10) {
            if let portrait = seat.portrait {
                KakaPortrait(url: portrait, size: 44)
            } else {
                KakaNativeImage(asset: "line-seat.png")
                    .scaledToFit()
                    .frame(width: 25, height: 25)
                    .frame(width: 44, height: 44)
                    .foregroundStyle(KakaTheme.accent)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(seat.hostSeat == true ? "Host seat \(seat.index)" : "Seat \(seat.index)")
                    .font(.subheadline.weight(.semibold))
                if seat.seatMicEnabled == false {
                    Text("Seat muted").font(.caption).foregroundStyle(KakaTheme.muted)
                }
                Text(occupantName(seat) ?? (seat.locked ? "Locked" : "Open"))
                    .font(.caption).foregroundStyle(KakaTheme.muted)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private func occupantName(_ seat: Seat) -> String? {
        guard let userID = seat.occupant else { return nil }
        return seat.name.isEmpty ? "Member \(userID)" : seat.name
    }

    private func load() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        feedback = ""
        do {
            seats = try await context.loadManagedSeats(in: store)
            loaded = true
        } catch is CancellationError {
            return
        } catch {
            feedback = store.message(error)
        }
    }

    private func roster(_ seat: Seat, offset: Int64) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        if offset == 0 { placing = seat; selectedMember = nil; candidates = []; candidateOffset = nil }
        do {
            let page = try await context.loadModerationPage(.members, offset: offset, in: store)
            var excluded = Set(seats.compactMap(\.occupant) + candidates.map(\.id))
            if let user = store.session?.userID { excluded.insert(user) }
            candidates += page.members.filter { excluded.insert($0.id).inserted }
            candidateOffset = page.nextOffset
            feedback = ""
        } catch { feedback = store.message(error) }
    }

    private func place(_ member: KakaVoiceManagementContext.ModerationMember, seat: Seat) async {
        guard !busy, let identity = context.state(in: store), identity.hasRoomIdentity else { return }
        busy = true
        defer { busy = false; placing = nil; selectedMember = nil }
        do {
            let available = try await context.loadManagedSeats(in: store)
            guard available.contains(where: { $0.index == seat.index && $0.audioSeat && !$0.locked && $0.occupant == nil && $0.hostSeat != true }),
                  !available.contains(where: { $0.occupant == member.id }),
                  context.state(in: store)?.sameRoom(as: identity) == true else {
                throw KakaVoiceManagementContext.Failure.layoutChanged
            }
            let result = try await store.withAPI { api in
                try await api.partySeatInviteOnSeat(roomId: context.roomID, seatIndex: Int(seat.index),
                    targetUserId: member.id, operatorType: 4, yxRoomId: identity.messagingRoom, roomTempId: identity.templateID)
            }
            guard result.success == true else { throw KakaAccountStore.Failure.rejected }
            feedback = ""
            seats = try await context.loadManagedSeats(in: store)
        } catch { feedback = store.message(error) }
    }

    private func select(_ seat: Seat) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        feedback = ""
        do {
            let actions = try await context.seatActions(for: seat, in: store)
            if actions.count == 1, let action = actions.first { pending = (seat, action) }
            else { choices = (seat, actions) }
        } catch is CancellationError {
            return
        } catch {
            feedback = store.message(error)
        }
    }

    private func commit(_ seat: Seat, action: Action) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        feedback = ""
        pending = nil
        do {
            try await context.changeSeat(seat, action: action, in: store)
            seats.removeAll { $0.index == seat.index }
            do {
                seats = try await context.loadManagedSeats(in: store)
                feedback = "Mic seat updated."
            } catch is CancellationError {
                return
            } catch {
                feedback = "Mic seat updated. Refresh to see the latest seat list."
            }
        } catch is CancellationError {
            return
        } catch {
            feedback = store.message(error)
        }
    }
}
