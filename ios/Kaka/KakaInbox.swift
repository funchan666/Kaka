import SwiftUI

@MainActor
struct KakaInbox: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var channelSelection
    @State private var rows: [KakaRoomChat.InboxRow] = []
    @State private var visitedOffsets = Set<Int64>()
    @State private var nextOffset: Int64?
    @State private var opening: KakaRoomChat.InboxRow?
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
            && selected == nil && scenePhase == .active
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
                if !searching && !unreadOnly && !rows.isEmpty && !store.following.isEmpty {
                    KakaHostStrip()
                }
                if !feedback.isEmpty {
                    Text(feedback)
                        .font(.subheadline)
                        .foregroundStyle(KakaTheme.muted)
                        .accessibilityAddTraits(.updatesFrequently)
                }
                conversations
                if !searching && !unreadOnly && rows.isEmpty {
                    KakaHostStrip()
                }
            }
            .frame(maxWidth: 600, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(KakaTheme.ink)
        .refreshable { await load() }
        .task(id: visible) {
            guard visible else { return }
            await load()
        }
        .task(id: visible && ready) {
            guard visible, ready, let session = store.session?.token else { return }
            await KakaRoomChat.watchInbox(session: session) { await load() }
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
                requestID = nil
                searchFocused = false
            }
        }
        .sheet(isPresented: $showingPeople) { KakaMemberCenter() }
        .sheet(item: $selected) { recipient in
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
                ForEach(matches) { row in conversation(row) }
            }
        } else if ready && requestID == nil && feedback.isEmpty {
            if rows.isEmpty && !searching && !unreadOnly && nextOffset == nil {
                invitation
            } else {
                emptyState
            }
        }

        if requestID != nil {
            KakaRhythmProgress(title: "Loading messages").frame(maxWidth: .infinity)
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
            KakaEditorialPhoto(asset: "HostConversation", alignment: .center)
                .aspectRatio(2.05, contentMode: .fit)
            VStack(alignment: .leading, spacing: 9) {
                KakaSectionHeading("Who’s up for a chat?")
                Text("Meet a host in a live room or find someone in your circle.")
                    .font(.subheadline).foregroundStyle(KakaTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                KakaRoomActionGroup {
                    KakaRoomButton(title: "Live now", asset: "line-live.png", selected: true) {
                        store.select(.live)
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
            KakaNativeImage(asset: searching ? "line-search.png" : "line-chat.png")
                .scaledToFit().frame(width: 38, height: 38)
                .foregroundStyle(KakaTheme.voiceAccent)
                .accessibilityHidden(true)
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
            .background(row.unread > 0 ? KakaTheme.voiceAccent.opacity(0.07) : KakaTheme.surface,
                        in: RoundedRectangle(cornerRadius: 19, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaPressStyle())
        .disabled(opening != nil)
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
            rows = result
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
struct KakaDirectChatSheet: View {
    let recipient: KakaRoomChat.InboxRecipient
    var portrait: URL? = nil

    var body: some View {
        KakaRoomSheet(title: recipient.name, locked: false, scrolls: false, portrait: portrait) {
            KakaNativeChatView(recipient: recipient)
        }
    }
}
