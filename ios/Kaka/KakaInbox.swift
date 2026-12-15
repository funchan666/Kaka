import SwiftUI

@MainActor
struct KakaInbox: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var rows: [KakaRoomChat.InboxRow] = []
    @State private var visitedOffsets = Set<Int64>()
    @State private var nextOffset: Int64?
    @State private var opening: String?
    @State private var openingTask: Task<Void, Never>?
    @State private var selected: KakaRoomChat.InboxRecipient?
    @State private var loading = false
    @State private var ready = false
    @State private var feedback = ""

    var body: some View {
        KakaRoomSheet(title: "Messages", locked: false) {
            inboxSummary
            if !feedback.isEmpty {
                Text(feedback)
                    .font(.subheadline)
                    .foregroundStyle(KakaTheme.muted)
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 13))
                    .accessibilityAddTraits(.updatesFrequently)
            }
            if !rows.isEmpty {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(rows) { row in conversation(row) }
                }
            }
            if loading { KakaRhythmProgress(title: "Loading messages") }
            KakaRoomActionGroup {
                if let nextOffset {
                    KakaRoomButton(title: "Load more messages") { Task { await load(offset: nextOffset) } }
                        .disabled(loading || opening != nil)
                }
                KakaRoomButton(title: "Refresh messages") { Task { await load() } }
                    .disabled(loading || opening != nil)
            }
        }
        .task { await load() }
        .refreshable { await load() }
        .onDisappear {
            openingTask?.cancel()
            openingTask = nil
        }
        .sheet(item: $selected, onDismiss: { Task { await load() } }) { recipient in
            KakaDirectChatSheet(recipient: recipient, portrait: rows.first { $0.account == recipient.id }?.portrait)
        }
    }

    @ViewBuilder
    private var inboxSummary: some View {
        let unread = rows.filter { $0.unread > 0 }.count
        if ready && !loading && rows.isEmpty && nextOffset == nil && feedback.isEmpty {
            VStack(spacing: 10) {
                KakaNativeImage(asset: "line-chat.png")
                    .scaledToFit()
                    .frame(width: 32, height: 32)
                    .foregroundStyle(KakaTheme.muted)
                    .accessibilityHidden(true)
                Text("No messages yet").font(.headline)
                Text("Open a host’s profile and tap Message to start a conversation.")
                    .font(.subheadline)
                    .foregroundStyle(KakaTheme.muted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 270)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 36)
        } else if unread > 0 {
            Text(unread == 1 ? "1 unread conversation" : "\(unread.formatted()) unread conversations")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(KakaTheme.accent)
        }
    }

    private func conversation(_ row: KakaRoomChat.InboxRow) -> some View {
        Button {
            guard openingTask == nil else { return }
            openingTask = Task { await open(row) }
        } label: {
            HStack(alignment: .center, spacing: 12) {
                if !textSize.isAccessibilitySize {
                    KakaPortrait(url: row.portrait, size: 52)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(row.name)
                        .font(.body.weight(row.unread > 0 ? .bold : .medium))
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
                    if opening == row.id {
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
                                .background(KakaTheme.accent, in: Capsule())
                                .accessibilityLabel(row.unread > 999 ? "More than 999 unread" : "\(row.unread) unread")
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 51, alignment: .leading)
            .padding(.vertical, 11)
            .overlay(alignment: .bottom) {
                KakaTheme.line.frame(height: 0.5)
                    .padding(.leading, textSize.isAccessibilitySize ? 0 : 64)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(opening != nil)
    }

    private func load(offset: Int64 = 0) async {
        guard !loading, let session = store.session?.token else { return }
        loading = true
        feedback = ""
        defer { loading = false }
        do {
            let page = try await KakaRoomChat.inboxPage(offset: offset, session: session)
            guard !Task.isCancelled, store.session?.token == session else { return }
            if offset == 0 {
                visitedOffsets = []
                rows = []
            }
            visitedOffsets.insert(offset)
            var ids = Set(rows.map(\.id))
            rows += page.rows.filter { ids.insert($0.id).inserted }
            nextOffset = page.nextOffset.flatMap { visitedOffsets.contains($0) ? nil : $0 }
            ready = true
        } catch {
            guard !Task.isCancelled, store.session?.token == session else { return }
            store.expireIfNeeded(error)
            feedback = store.message(error)
        }
    }

    private func open(_ row: KakaRoomChat.InboxRow) async {
        defer {
            opening = nil
            openingTask = nil
        }
        guard let session = store.session?.token else { return }
        opening = row.id
        feedback = ""
        do {
            let recipient = try await KakaRoomChat.inboxRecipient(for: row.account, session: session)
            guard !Task.isCancelled, store.session?.token == session else { return }
            selected = recipient
        } catch {
            guard !Task.isCancelled, store.session?.token == session else { return }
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
