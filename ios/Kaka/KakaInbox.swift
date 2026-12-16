import SwiftUI

@MainActor
struct KakaInbox: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var channelSelection
    @State private var rows: [KakaRoomChat.InboxRow] = []
    @State private var suggestions: [KakaNativeHost] = []
    @State private var visitedOffsets = Set<Int64>()
    @State private var nextOffset: Int64?
    @State private var opening: KakaRoomChat.InboxRow?
    @State private var safetyConversation: KakaRoomChat.InboxRow?
    @State private var selected: KakaRoomChat.InboxRecipient?
    @State private var requestID: UUID?
    @State private var failedOffset: Int64?
    @State private var ready = false
    @State private var feedback = ""
    @State private var unreadOnly = false
    @State private var showingPeople = false
    @State private var searching = false
    @State private var query = ""
    @FocusState private var searchFocused: Bool

    // The workspace keeps visited tabs mounted, including while a room covers the dock.
    private var visible: Bool {
        store.tab == .messages && store.route == nil && !store.hasOpenSheet
            && selected == nil && safetyConversation == nil && scenePhase == .active
    }

    private var filtered: [KakaRoomChat.InboxRow] {
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return rows.filter { row in
            (!unreadOnly || row.unread > 0) &&
                (keyword.isEmpty || row.name.localizedStandardContains(keyword)
                    || row.preview.localizedStandardContains(keyword))
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                filters
                if searching { searchField }
                if !feedback.isEmpty {
                    Text(feedback)
                        .font(.subheadline)
                        .foregroundStyle(KakaTheme.muted)
                        .accessibilityAddTraits(.updatesFrequently)
                }
                conversations
                if !searching && !unreadOnly && ready && feedback.isEmpty {
                    KakaHostStrip(suggested: suggestions)
                }
                if !searching && !unreadOnly {
                    HStack(spacing: 10) {
                        VavaFreestyleLink(compact: true)
                        Spacer(minLength: 0)
                        Button { store.openStudio() } label: {
                            Label {
                                Text("Write a verse").font(.subheadline.bold())
                            } icon: {
                                KakaGlyph("write", size: 19)
                            }
                            .foregroundStyle(KakaTheme.accent)
                            .frame(minHeight: 44)
                        }
                        .buttonStyle(KakaPressStyle())
                    }
                    .padding(.horizontal, 14)
                    .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 18))
                }
            }
            .frame(maxWidth: 600, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(KakaTheme.ink)
        .refreshable {
            await load()
            await loadSuggestions()
        }
        .task(id: visible) {
            guard visible else { return }
            await load()
        }
        .task(id: visible && ready) {
            guard visible, ready, let session = store.session?.token else { return }
            await KakaRoomChat.watchInbox(session: session) { await load() }
        }
        .task(id: visible && ready) {
            if visible && ready { await loadSuggestions() }
        }
        .task(id: visible && !store.followingLoaded) {
            guard visible, !store.followingLoaded else { return }
            do { try await store.loadFollowing() }
            catch { if !Task.isCancelled { store.expireIfNeeded(error) } }
        }
        .task(id: opening?.id) {
            if let opening { await open(opening) }
        }
        .onChange(of: visible) { active in
            if !active {
                opening = nil
                suggestions = []
                requestID = nil
                searchFocused = false
            }
        }
        .fullScreenCover(isPresented: $showingPeople) { KakaMemberCenter() }
        .fullScreenCover(item: $safetyConversation) { row in
            VavaConversationSafety(row: row) {
                rows.removeAll { $0.account == row.account }
            }
        }
        .fullScreenCover(item: $selected, onDismiss: {
            if let session = store.session?.token {
                rows = KakaRoomChat.visibleInboxRows(rows, session: session)
            }
        }) { recipient in
            KakaDirectChatSheet(recipient: recipient, portrait: rows.first { $0.account == recipient.id }?.portrait)
        }
    }

    private var filters: some View {
        let unread = rows.filter { $0.unread > 0 }.count
        return HStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 20) {
                    filterButton("All chats", unread: false)
                    filterButton(unread > 0 ? "Unread · \(unread.formatted())" : "Unread", unread: true)
                }
                .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: unreadOnly)
            }
            KakaStageIconButton(title: "Community", artwork: "line-people.png",
                                accent: KakaTheme.voiceAccent, floating: true) {
                searchFocused = false
                showingPeople = true
            }
            KakaStageIconButton(title: searching ? "Close search" : "Search chats",
                                artwork: searching ? "line-close.png" : "line-search.png", floating: true) {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { searching.toggle() }
                if !searching { query = "" }
            }
        }
    }

    private func filterButton(_ title: String, unread: Bool) -> some View {
        let active = unreadOnly == unread
        return Button { unreadOnly = unread } label: {
            KakaChannelLabel(title: title, selected: active, tint: KakaTheme.voiceAccent,
                             selection: channelSelection)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            KakaNativeImage(asset: "line-search.png")
                .scaledToFit().frame(width: 18, height: 18)
                .foregroundStyle(KakaTheme.muted)
                .accessibilityHidden(true)
            TextField("Name or last message", text: $query)
                .focused($searchFocused)
                .submitLabel(.search)
                .disableAutocorrection(true)
                .textInputAutocapitalization(.never)
                .onSubmit { searchFocused = false }
                .onAppear { searchFocused = true }
            if !query.isEmpty {
                KakaStageIconButton(title: "Clear search", artwork: "line-close.png") { query = "" }
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, 6)
        .frame(minHeight: 48)
        .modifier(KakaControlSurface(fill: KakaTheme.surface))
    }

    @ViewBuilder
    private var conversations: some View {
        let matches = filtered
        if !matches.isEmpty {
            LazyVStack(alignment: .leading, spacing: 8) {
                ForEach(matches) { row in
                    HStack(spacing: 0) {
                        conversation(row)
                        VavaSafetyTrigger(label: "Report conversation or block \(row.name)") {
                            searchFocused = false
                            safetyConversation = row
                        }
                        .disabled(opening != nil)
                    }
                    .padding(.trailing, 4)
                    .background(row.unread > 0 ? KakaTheme.voiceAccent.opacity(0.07) : KakaTheme.surface,
                                in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                }
            }
        } else if ready && feedback.isEmpty {
            if rows.isEmpty && !searching && !unreadOnly && nextOffset == nil {
                invitation
            } else if nextOffset == nil || requestID == nil {
                emptyState
            }
        }

        if requestID != nil {
            KakaRhythmProgress(title: "Loading messages", paused: !visible).frame(maxWidth: .infinity)
        } else if let failedOffset {
            KakaRoomButton(title: "Try again") { Task { await load(offset: failedOffset) } }
        } else if let nextOffset {
            KakaRoomButton(title: "Load more chats", asset: "line-more.png") {
                Task { await load(offset: nextOffset) }
            }
            .disabled(opening != nil)
            .frame(maxWidth: .infinity)
        }
    }

    private var invitation: some View {
        VStack(alignment: .leading, spacing: 0) {
            KakaEditorialPhoto(asset: "VavaFirstMessage")
                .aspectRatio(2.25, contentMode: .fit)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 9) {
                KakaSectionHeading("Find your people")
                Text("Join a room, say hi and keep the conversation going here.")
                    .font(.subheadline).foregroundStyle(KakaTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                KakaRoomActionGroup {
                    KakaRoomButton(title: "Join a Party", asset: "line-voice.png", selected: true) {
                        store.select(.voice)
                    }
                    KakaRoomButton(title: "My circle", asset: "line-people.png") {
                        showingPeople = true
                    }
                }
                .padding(.top, 4)
            }
            .padding(18)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KakaTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            if unreadOnly && !searching && query.isEmpty && nextOffset == nil {
                Image("VavaCaughtUp")
                    .resizable().scaledToFit()
                    .frame(maxWidth: 160)
                    .accessibilityHidden(true)
            } else {
                KakaNativeImage(asset: searching ? "line-search.png" : "line-chat.png")
                    .scaledToFit().frame(width: 38, height: 38)
                    .foregroundStyle(KakaTheme.voiceAccent)
                    .accessibilityHidden(true)
            }
            if nextOffset != nil {
                Text("No matches in these chats").font(.headline)
            } else if !query.isEmpty {
                Text("No chats found").font(.headline)
                KakaRoomButton(title: "Clear search") { query = "" }
            } else if unreadOnly {
                Text("You’re all caught up").font(.headline)
                KakaRoomButton(title: "See all chats") { unreadOnly = false }
            } else {
                Text("No messages yet").font(.headline)
                KakaRoomButton(title: "Close search", asset: "line-close.png") {
                    searching = false
                    searchFocused = false
                    query = ""
                }
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    private func conversation(_ row: KakaRoomChat.InboxRow) -> some View {
        Button {
            guard visible, opening == nil else { return }
            searchFocused = false
            opening = row
        } label: {
            HStack(alignment: .center, spacing: 12) {
                if !textSize.isAccessibilitySize {
                    KakaPortrait(url: row.portrait, size: 56)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(row.name)
                        .font(.body.weight(row.unread > 0 ? .bold : .semibold))
                        .foregroundStyle(KakaTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    if !row.preview.isEmpty {
                        Text(row.preview)
                            .font(.subheadline.weight(row.unread > 0 ? .medium : .regular))
                            .foregroundStyle(row.unread > 0 ? KakaTheme.ink : KakaTheme.muted)
                            .lineLimit(textSize.isAccessibilitySize ? 4 : 2)
                    }
                    if textSize.isAccessibilitySize, let date = row.updated {
                        Text(date, style: .relative).font(.caption).foregroundStyle(KakaTheme.muted)
                    }
                    if textSize.isAccessibilitySize, row.unread > 0 {
                        Text(row.unread > 999 ? "999+ unread" : "\(row.unread) unread")
                            .font(.caption.weight(.semibold)).foregroundStyle(KakaTheme.accent)
                    }
                    if opening?.id == row.id {
                        Text("Opening…").font(.caption).foregroundStyle(KakaTheme.muted)
                    }
                }
                Spacer(minLength: 3)
                if !textSize.isAccessibilitySize {
                    VStack(alignment: .trailing, spacing: 6) {
                        if let date = row.updated {
                            Text(date, style: .relative)
                                .font(.caption2)
                                .foregroundStyle(KakaTheme.muted)
                                .lineLimit(1)
                        }
                        if row.unread > 0 {
                            Text(row.unread > 999 ? "999+" : row.unread.formatted())
                                .font(.caption2.weight(.bold).monospacedDigit())
                                .foregroundStyle(KakaTheme.base)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(KakaTheme.voiceAccent, in: Capsule())
                                .accessibilityLabel(row.unread > 999 ? "More than 999 unread" : "\(row.unread) unread")
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 51, alignment: .leading)
            .padding(12)
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaPressStyle())
        .disabled(opening != nil)
    }

    // V2 returns three ordered sources. A missing optional list must never hide
    // conversations, and spending or call history never belongs in a profile chip.
    private func loadSuggestions() async {
        guard let token = store.session?.token, visible else { return }
        async let online = try? store.withAPI { try await $0.userFollowAnchorsOnline() }
        async let connections = try? store.withAPI { try await $0.imConnectionList() }
        async let live = try? store.withAPI { try await $0.imLiveList() }
        let sources = await (online, connections, live)
        guard visible, !Task.isCancelled, token == store.session?.token else { return }
        var people: [(id: Int64, account: String)] = []
        var seen = Set<Int64>()
        var profiles: [Int64: KakaNativeHost] = [:]
        let known = store.following + store.knownRooms.values.compactMap(\.host)
        func append(_ id: Int64?, _ account: String?, _ raw: Any) {
            guard let id, id > 0, people.count < 12, id != store.session?.userID,
                  !store.blockedMemberIDs.contains(id), seen.insert(id).inserted else { return }
            people.append((id, account ?? ""))
            if let fields = raw as? KakaMemberFields, !fields.string("nickname").isEmpty {
                profiles[id] = KakaNativeHost.parse(fields, expectedID: id)
            } else {
                profiles[id] = known.first { $0.id == id && $0.name != "Host" && $0.portrait != nil }
            }
        }
        for row in sources.0?.rows ?? [] where row.groupStatus != 3 {
            append(row.userId, row.yxAccid, row.raw)
        }
        for row in sources.1?.rows ?? [] { append(row.userId, row.yxAccid, row.raw) }
        for row in sources.2?.rows ?? [] {
            if let id = row.roomId, store.isHidden(String(id)) { continue }
            append(row.userId, row.userYxId, row.raw)
        }
        guard let allowed = try? await KakaRoomChat.visibleDiscoveryHosts(people, session: token) else {
            if token == store.session?.token && !Task.isCancelled { suggestions = [] }
            return
        }
        let missing = people.map(\.id).filter { allowed.contains($0) && profiles[$0] == nil }
        if !missing.isEmpty, let data = try? await store.request(.anchorBatchQueryYxStatByUid(userIds: missing)) {
            for fields in KakaRoomFields.rows(data, keys: ["rows", "data"]) {
                if let id = fields.number("userId"), missing.contains(id), !fields.string("nickname").isEmpty {
                    profiles[id] = KakaNativeHost.parse(fields, expectedID: id)
                }
            }
        }
        guard visible, !Task.isCancelled, token == store.session?.token else { return }
        suggestions = people.compactMap { person in
            guard allowed.contains(person.id), let host = profiles[person.id], host.name != "Host",
                  host.portrait != nil else { return nil }
            return host
        }
    }

    private func load(offset: Int64 = 0) async {
        guard visible, requestID == nil, let session = store.session?.token else { return }
        let id = UUID()
        requestID = id
        failedOffset = nil
        feedback = ""
        defer { if requestID == id { requestID = nil } }
        do {
            // Rebuild already visible pages together. Returning from a chat must not
            // remove the page containing that chat or reset the current search.
            let pageCount = offset == 0 ? max(1, visitedOffsets.count) : 1
            var seen = offset == 0 ? Set<Int64>() : visitedOffsets
            var result = offset == 0 ? [] : rows
            var ids = Set(result.map(\.id))
            var cursor: Int64? = offset
            for _ in 0..<pageCount {
                guard let start = cursor else { break }
                let page = try await KakaRoomChat.inboxPage(offset: start, session: session)
                guard !Task.isCancelled, visible, requestID == id, store.session?.token == session else { return }
                seen.insert(start)
                result += page.rows.filter { ids.insert($0.id).inserted }
                cursor = page.nextOffset.flatMap { seen.contains($0) ? nil : $0 }
            }
            visitedOffsets = seen
            rows = KakaRoomChat.visibleInboxRows(result, session: session)
            nextOffset = cursor
            ready = true
        } catch {
            guard !Task.isCancelled, visible, requestID == id, store.session?.token == session else { return }
            store.expireIfNeeded(error)
            failedOffset = offset
            feedback = store.message(error)
        }
    }

    private func open(_ row: KakaRoomChat.InboxRow) async {
        defer { if !Task.isCancelled { opening = nil } }
        guard visible, let session = store.session?.token else { return }
        feedback = ""
        do {
            let recipient = try await KakaRoomChat.inboxRecipient(for: row.account, session: session)
            guard !Task.isCancelled, visible, opening?.id == row.id, store.session?.token == session else { return }
            selected = recipient
        } catch {
            guard !Task.isCancelled, visible, opening?.id == row.id, store.session?.token == session else { return }
            store.expireIfNeeded(error)
            feedback = store.message(error)
        }
    }
}

@MainActor
struct KakaProfileConversation: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dismiss) private var dismiss
    let host: KakaNativeHost

    var body: some View {
        VavaSheetFrame(scrolls: false) {
            VavaSheetHeader(title: host.name, art: .voice, locked: false, portrait: host.portrait,
                            compact: true, showsBackButton: true) {
                VavaSafetyButton(userID: host.id, name: host.name, context: "Direct conversation",
                                 subject: "conversation", portrait: host.portrait, placement: .toolbar)
            }
        } content: {
            KakaNativeChatView(hostID: host.id, hostName: host.name, fillsConversation: true)
        }
        .accessibilityAction(.escape) { dismiss() }
        .onChange(of: store.blockedMemberIDs) { ids in
            if ids.contains(host.id) { dismiss() }
        }
    }
}

@MainActor
struct KakaDirectChatSheet: View {
    let recipient: KakaRoomChat.InboxRecipient
    var portrait: URL? = nil

    var body: some View {
        KakaRoomSheet(title: recipient.name, locked: false, scrolls: false, portrait: portrait, safetyContact: recipient) {
            KakaNativeChatView(recipient: recipient)
        }
    }
}


@MainActor
private struct VavaConversationSafety: View {
    @EnvironmentObject private var store: KakaNativeStore
    let row: KakaRoomChat.InboxRow
    let onBlock: () -> Void
    @State private var resolving = true
    @State private var recipient: KakaRoomChat.InboxRecipient?

    var body: some View {
        Group {
            if resolving {
                KakaRoomSheet(title: "Safety & reports", locked: false, art: .account,
                              subtitle: row.name, portrait: row.portrait) {
                    KakaRhythmProgress(title: "Checking conversation")
                }
                .modifier(VavaSheetPresentation(height: 276))
            } else {
                // An unknown correspondent may have no public creator profile. Keep
                // the confirmed P2P account usable even if opening that chat failed.
                let hostID = recipient?.hostID
                let support = recipient != nil && hostID == nil
                let blocked = hostID.map { store.blockedMemberIDs.contains($0) } ?? false
                VavaMemberSafety(userID: hostID, name: recipient?.name ?? row.name, account: row.account,
                                 context: "Conversation · \(row.account)", allowsBlock: !support && !blocked,
                                 subject: "conversation", portrait: row.portrait, conversation: row, onBlock: onBlock)
            }
        }
        .task {
            guard resolving, let session = store.session?.token else { return }
            do {
                recipient = try await KakaRoomChat.inboxRecipient(for: row.account, session: session)
            } catch {
                if !Task.isCancelled { store.expireIfNeeded(error) }
            }
            guard !Task.isCancelled, session == store.session?.token else { return }
            resolving = false
        }
    }
}

struct VavaRoomSender: Identifiable {
    let id: String
    let author: String
    let name: String
    let roomID: Int64
    let visit: UUID
    let reference: String
    let preview: String
}

struct VavaReportDetails: View {
    @Binding var text: String
    var limit = 200
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Details (optional)").font(.subheadline.bold())
                Spacer(minLength: 0)
                Text("\(text.utf16.count)/\(limit)").font(.caption.monospacedDigit())
                    .foregroundStyle(text.utf16.count > limit ? KakaTheme.liveAccent : KakaTheme.muted)
            }
            TextEditor(text: $text)
                .frame(minHeight: 84, maxHeight: 130)
                .padding(6)
                .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 14))
                .accessibilityLabel("Report details")
        }
    }
}

// Keep a full touch target even where a message only needs a quiet trailing glyph.
struct VavaSafetyTrigger: View {
    enum Placement { case row, inline, toolbar, profile }

    let label: String
    var placement: Placement = .row
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            switch placement {
            case .row, .inline:
                KakaGlyph("more", size: placement == .row ? 19 : 17)
                    .foregroundStyle(placement == .row ? KakaTheme.ink : KakaTheme.muted)
                    .frame(width: 36, height: 28)
                    .background(placement == .row ? KakaTheme.control : Color.clear, in: Capsule())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            case .toolbar:
                KakaGlyph("more", size: 21)
                    .foregroundStyle(KakaTheme.ink)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
                    .kakaGlass(Circle(), interactive: true)
            case .profile:
                HStack(spacing: 8) {
                    Text("Safety").font(.subheadline.weight(.semibold))
                    KakaGlyph("more", size: 18)
                }
                .foregroundStyle(KakaTheme.ink)
                .padding(.horizontal, 15)
                .frame(minHeight: 44)
                .contentShape(Capsule())
                .kakaGlass(Capsule(), interactive: true)
            }
        }
        .buttonStyle(KakaPressStyle())
        .accessibilityLabel(label)
    }
}

struct VavaSafetyButton: View {
    @EnvironmentObject private var store: KakaNativeStore
    let userID: Int64?
    let name: String
    var account: String? = nil
    var context: String? = nil
    var roomID: Int64? = nil
    var subject = "account"
    var portrait: URL? = nil
    var preview: String? = nil
    var placement: VavaSafetyTrigger.Placement = .row
    var caption: String? = nil
    @Environment(\.dynamicTypeSize) private var textSize
    var onBlock: () -> Void = {}
    @State private var presenting = false
    @State private var didBlock = false

    var body: some View {
        // Content with no author ID is reportable by reference, never blockable.
        if let viewer = store.session?.userID, userID != viewer,
           userID.map({ $0 > 0 }) ?? (context?.isEmpty == false) {
            let canBlock = userID.map { !store.blockedMemberIDs.contains($0) } ?? false
            let target = name.isEmpty ? "Vava member" : name
            let label = canBlock ? "Report \(subject) or block \(target)" : "Report \(subject), \(target)"
            let trigger = Group {
                if let caption {
                    Button { presenting = true } label: {
                        VStack(spacing: 2) {
                            Text(target).font(.caption.bold())
                                .lineLimit(textSize.isAccessibilitySize ? 3 : 1)
                                .foregroundStyle(KakaTheme.ink)
                            HStack(spacing: 4) {
                                Text(caption).font(.caption2.weight(.medium))
                                KakaGlyph("more", size: 16)
                            }
                            .foregroundStyle(KakaTheme.voiceAccent)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(KakaPressStyle())
                    .accessibilityLabel(label)
                    .accessibilityValue(caption)
                } else {
                    VavaSafetyTrigger(label: label, placement: placement) { presenting = true }
                }
            }
            let panel = VavaMemberSafety(userID: userID, name: target, account: account,
                                         context: context, allowsBlock: canBlock, roomID: roomID,
                                         subject: subject, portrait: portrait, preview: preview) { didBlock = true }
            // Active room and direct chat views end their connection on disappearance.
            if roomID != nil || subject == "message" || subject == "conversation" {
                trigger.sheet(isPresented: $presenting, onDismiss: didDismiss) { panel }
            } else {
                trigger.fullScreenCover(isPresented: $presenting, onDismiss: didDismiss) { panel }
            }
        }
    }

    private func didDismiss() {
        guard didBlock else { return }
        didBlock = false
        onBlock()
    }
}

struct VavaMemberSafety: View {
    private enum Step: Equatable { case options, report, block(afterReport: Bool), submitted }

    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dismiss) private var dismiss
    let userID: Int64?
    let name: String
    let account: String?
    let context: String?
    let allowsBlock: Bool
    var hostProfile = false
    var sender: VavaRoomSender? = nil
    var roomID: Int64? = nil
    var subject = "account"
    var portrait: URL? = nil
    var preview: String? = nil
    var conversation: KakaRoomChat.InboxRow? = nil
    var generalFeedback = false
    @StateObject private var presenter = KakaStudioPresenter()
    @State private var photos: [Data] = []
    @State private var email = ""
    let onBlock: () -> Void
    @State private var step: Step = .options
    @State private var owner: UUID?
    @State private var sending = false
    @State private var categoryRequest: UUID?
    @State private var categories: [(code: String, name: String)] = []
    @State private var selected = ""
    @State private var note = ""
    @State private var feedback = ""

    private var page: Step { step == .options && !allowsBlock ? .report : step }
    private var reportTitle: String { generalFeedback ? "Send feedback" : "Report \(sender == nil ? subject : "message")" }
    private var blockTitle: String { subject == "room" ? "Block host" : "Block account" }
    // Only the original reference and the user's note belong in the report payload.
    private var reportPreview: String? {
        guard let text = (sender?.preview ?? preview)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { return nil }
        let excerpt = text.prefix(64)
        return "“\(excerpt)\(excerpt.endIndex == text.endIndex ? "" : "…")”"
    }

    private var blockDetail: String {
        if subject == "room" { return "Leave this room and hide their messages" }
        if hostProfile { return "Hide their messages and rooms" }
        return userID == nil ? "Hide their messages" : "Hide their posts and messages"
    }

    private var title: String {
        switch page {
        case .options: return "Safety & reports"
        case .report: return reportTitle
        case .block: return blockTitle + "?"
        case .submitted: return generalFeedback ? "Feedback sent" : "Report submitted"
        }
    }

    private var sheetHeight: CGFloat? {
        switch page {
        case .options: return reportPreview == nil ? 232 : 248
        case .report: return nil
        case .block, .submitted: return 336
        }
    }

    private var blockExplanation: String {
        if subject == "room" {
            return "You’ll leave this room and hide the host’s messages. You can unblock them in Safety & reports."
        }
        if hostProfile {
            return "Their messages and rooms will be hidden. You can unblock them in Safety & reports."
        }
        if userID == nil {
            return "Their messages will be hidden. You can unblock them in Safety & reports."
        }
        return "Their posts, comments and messages will be hidden. You can unblock them in Safety & reports."
    }

    var body: some View {
        VavaSheetFrame {
            VavaSheetHeader(title: title, art: .account, locked: sending, subtitle: name, portrait: portrait,
                            onBack: page == .report && allowsBlock ? backToOptions : nil) { EmptyView() }
        } content: {
            switch page {
            case .options:
                VStack(spacing: 0) {
                    KakaStudioRow(title: reportTitle, detail: reportPreview ?? "Choose a reason for review",
                                  icon: "line-info.png", grouped: true) {
                        step = .report
                    }
                    KakaTheme.line.frame(height: 0.5).padding(.leading, 35)
                    blockRow
                }
                .padding(.horizontal, 16).padding(.vertical, 6)
                .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            case .report:
                reportForm
            case .block(let afterReport):
                Text(blockExplanation)
                    .font(.subheadline).foregroundStyle(KakaTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                KakaStudioButton(title: sending ? "Blocking…" : blockTitle, icon: "line-stop.png",
                                 emphasis: true, destructive: true) {
                    submit(block: true)
                }.disabled(sending || !allowsBlock)
                KakaStudioButton(title: "Cancel") {
                    feedback = ""
                    step = afterReport ? .submitted : .options
                }.disabled(sending)
            case .submitted:
                Text("You can follow up in My reports.")
                    .foregroundStyle(KakaTheme.voiceAccent)
                    .accessibilityAddTraits(.updatesFrequently)
                if allowsBlock {
                    blockRow.padding(.horizontal, 16)
                        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                KakaStudioButton(title: "Done", emphasis: true) { dismiss() }
            }
            if !feedback.isEmpty {
                Text(feedback).font(.subheadline).foregroundStyle(KakaTheme.liveAccent)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .background(KakaStudioPresenterAnchor(presenter: presenter).allowsHitTesting(false).accessibilityHidden(true))
        .modifier(VavaSheetPresentation(fraction: 0.95, height: sheetHeight, fullPage: page == .report))
        .task(id: page) {
            if owner == nil { owner = store.session?.token }
            if page == .report && categories.isEmpty { await loadCategories() }
        }
        .interactiveDismissDisabled(sending)
    }

    private var blockRow: some View {
        KakaStudioRow(title: blockTitle, detail: blockDetail,
                      icon: "line-stop.png", grouped: true, destructive: true) {
            feedback = ""
            step = .block(afterReport: page == .submitted)
        }
    }

    private func backToOptions() {
        categoryRequest = nil
        feedback = ""
        step = .options
    }

    @ViewBuilder private var reportForm: some View {
        if let reportPreview {
            Text(verbatim: reportPreview).font(.subheadline).foregroundStyle(KakaTheme.muted)
                .lineLimit(3).fixedSize(horizontal: false, vertical: true)
        }
        if categoryRequest != nil || (categories.isEmpty && feedback.isEmpty) {
            KakaRhythmProgress(title: "Loading report reasons")
        } else if categories.isEmpty {
            KakaStudioButton(title: "Reload report reasons") { Task { await loadCategories() } }
        } else {
            KakaSectionHeading(generalFeedback ? "Choose a topic" : "Choose a reason")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 138), spacing: 8)], spacing: 8) {
                ForEach(categories, id: \.code) { item in
                    Button { selected = item.code } label: {
                        HStack {
                            Text(item.name).font(.subheadline.weight(.semibold))
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 8)
                            if selected == item.code { KakaGlyph("check", size: 20) }
                        }
                        .padding(.horizontal, 14).frame(minHeight: 46)
                        .foregroundStyle(selected == item.code ? KakaTheme.accent : KakaTheme.ink)
                        .background(selected == item.code ? KakaTheme.control : KakaTheme.surface,
                                    in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(KakaPressStyle())
                    .accessibilityAddTraits(selected == item.code ? .isSelected : [])
                }
            }
            .disabled(sending)
            let limit = max(0, 200 - (context.map { $0.utf16.count + 1 } ?? 0))
            VavaReportDetails(text: $note, limit: limit).disabled(sending)
            attachments.disabled(sending)
            TextField("Contact email (optional)", text: $email)
                .keyboardType(.emailAddress).textInputAutocapitalization(.never).disableAutocorrection(true)
                .padding(13).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 15))
                .disabled(sending)
            if !validEmail { Text("Check the email address.").font(.caption).foregroundStyle(KakaTheme.liveAccent) }
            let ready = !sending && !selected.isEmpty && validEmail && details.utf16.count <= 200
            KakaStudioButton(title: sending ? "Sending…" : (generalFeedback ? "Send feedback" : "Send report"), icon: "line-send.png",
                             emphasis: ready) { submit(block: false) }
                .disabled(!ready)
        }
    }

    private var contact: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var validEmail: Bool {
        contact.isEmpty || contact.range(of: #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#, options: .regularExpression) != nil
    }

    @ViewBuilder private var attachments: some View {
        if !photos.isEmpty {
            HStack {
                ForEach(photos.indices, id: \.self) { index in
                    if let image = UIImage(data: photos[index]) {
                        Button { photos.remove(at: index) } label: {
                            Image(uiImage: image).resizable().scaledToFill()
                                .frame(width: 62, height: 62).clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(alignment: .topTrailing) {
                                    KakaGlyph("close", size: 12).padding(5).background(KakaTheme.surface, in: Circle())
                                }
                        }
                        .buttonStyle(KakaPressStyle()).accessibilityLabel("Remove photo \(index + 1)")
                    }
                }
            }
        }
        if photos.count < 3 {
            KakaStudioButton(title: "Attach photos · \(photos.count)/3", icon: "line-photo.png") {
                Task { await pickEvidence() }
            }
        }
        if !photos.isEmpty {
            Text("Photos upload when you send. Remove any private information first.")
                .font(.caption).foregroundStyle(KakaTheme.muted)
        }
    }

    private func pickEvidence() async {
        guard !sending, let owner, owner == store.session?.token, let controller = presenter.controller else { return }
        sending = true
        defer { sending = false }
        do {
            let providers = try await KakaAvatarUpload.shared.pickMomentPhotos(from: controller, limit: 3 - photos.count)
            for provider in providers.prefix(3 - photos.count) {
                let data = try await KakaAvatarUpload.image(from: provider, square: false)
                guard owner == store.session?.token, !Task.isCancelled else { return }
                photos.append(data)
            }
        } catch { feedback = store.message(error) }
    }

    private var details: String {
        [context, note].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "\n")
    }

    private func loadCategories() async {
        guard !Task.isCancelled, categoryRequest == nil, page == .report, let owner,
              owner == store.session?.token else { return }
        guard generalFeedback else {
            categories = KakaNativeStore.reportReasons
            return
        }
        let request = UUID()
        categoryRequest = request
        feedback = ""
        defer { if categoryRequest == request { categoryRequest = nil } }
        do {
            let result = try await store.withAPI { try await $0.feedbackGetFeedbackType() }
            guard !Task.isCancelled, categoryRequest == request, owner == store.session?.token else { return }
            var seen = Set<String>()
            categories = (result.rows ?? []).compactMap {
                guard let code = $0.value, let name = $0.name, !code.isEmpty, !name.isEmpty,
                      seen.insert(code).inserted else { return nil }
                return (code, name)
            }
            if categories.isEmpty { feedback = "Report reasons are unavailable." }
        } catch {
            if !Task.isCancelled, categoryRequest == request, owner == store.session?.token {
                feedback = store.message(error)
            }
        }
    }

    private func submit(block: Bool) {
        guard !sending, let token = store.session?.token, owner == token else { return }
        if block {
            guard allowsBlock, case .block = page else { return }
        } else {
            guard page == .report else { return }
        }
        sending = true
        feedback = ""
        Task { @MainActor in
            defer { sending = false }
            guard store.session?.token == token else { return }
            do {
                if block {
                    if let sender {
                        try await KakaNativeRoomRuntime.shared.chat.blockRoomSender(sender, session: token)
                    } else if hostProfile, let userID {
                        _ = try await store.request("creator.block", ["userID": userID, "blocked": true])
                    } else if let userID {
                        try await store.setMemberBlocked(userID, blocked: true, expectedAccount: account)
                    } else if let conversation {
                        try await KakaRoomChat.blockConversation(conversation, session: token)
                    } else if let account, let roomID {
                        try await KakaNativeRoomRuntime.shared.chat.blockParticipant(account, roomID: roomID, session: token)
                    } else {
                        throw KakaAccountStore.Failure.invalidInput
                    }
                    guard token == store.session?.token else { return }
                    if userID == nil {
                        Task { await store.refreshBlockedMembers() }
                    }
                    onBlock()
                    dismiss()
                    store.notify("Account blocked.")
                } else {
                    guard validEmail, details.utf16.count <= 200, categories.contains(where: { $0.code == selected }) else { return }
                    try await store.reportContent(userID, reason: selected, roomID: sender?.roomID ?? roomID,
                                                  context: context, note: note, email: contact,
                                                  photos: photos, generalFeedback: generalFeedback)
                    guard token == store.session?.token else { return }
                    photos = []
                    step = .submitted
                }
            } catch {
                if token == store.session?.token {
                    store.expireIfNeeded(error)
                    feedback = store.message(error)
                }
            }
        }
    }
}
