import SwiftUI
import UIKit

private enum MomentFilter: Hashable {
    case feed, photos, official, mine, author(Int64, String)

    static let tabs: [MomentFilter] = [.feed, .photos, .official, .mine]

    var title: String {
        switch self {
        case .feed: return "Feed"
        case .photos: return "Photos"
        case .official: return "Official"
        case .mine: return "My posts"
        case .author(_, let name): return name
        }
    }

    @MainActor
    func page(api: KakaV2API, viewer: Int64, index: Int, cursor: Int64?, size: Int) async throws -> MomentPage {
        let type: Int
        var authorID: Int64?
        switch self {
        case .feed:
            let feed = try await api.momentsFeed(cursorId: cursor, size: size)
            guard let rows = feed.list?.rows else { throw KakaAccountStore.Failure.rejected }
            return MomentPage(rows: rows.compactMap { $0.raw as? KakaMemberFields }, cursor: feed.nextCursor)
        case .photos: type = 2
        case .official: type = 1
        case .mine: type = 3; authorID = viewer
        case .author(let id, _): type = 3; authorID = id
        }
        let result = try await api.momentsQueryList(officalType: type, keyword: authorID, currentPage: index,
                                                    pageSize: size, onlyImgFlag: self == .photos ? 1 : nil)
        guard let rows = result.rows else { throw KakaAccountStore.Failure.rejected }
        return MomentPage(rows: rows.compactMap { $0.raw as? KakaMemberFields }, cursor: nil)
    }
}

private struct MomentPage {
    let rows: [KakaMemberFields]
    let cursor: Int64?
}

private struct Moment: Identifiable {
    let id: Int64
    var data: KakaMemberFields
    var author: Int64? { data.number("userId") }
    var name: String { data.string("nickname").isEmpty ? "Vava member" : data.string("nickname") }
    var isOfficial: Bool { data.string("appId") == "0" }
    var liked: Bool { data.flag("likeFlag") }
    var photos: [URL] {
        var seen = Set<URL>()
        return (data["imgUrls"] as? [String] ?? []).prefix(9)
            .compactMap { KakaRoomFields.url($0) }.filter { seen.insert($0).inserted }
    }
    var caption: String { data.string("textContent") }
    var liveID: Int64? { (data["agoraLiveSimpleVO"] as? KakaMemberFields)?.number("id") }
    var partyID: Int64? { data.number("partyRoomId") }

    init?(_ fields: KakaMemberFields) {
        guard let id = fields.number("id"), id > 0 else { return nil }
        self.id = id
        data = fields
    }

    mutating func toggleLike() {
        let count = max(0, data.number("likeNum") ?? 0)
        data["likeNum"] = liked ? max(0, count - 1) : min(count, Int64.max - 1) + 1
        data["likeFlag"] = liked ? 0 : 1
    }
}

@MainActor
private final class MomentTimeline: ObservableObject {
    @Published private(set) var filter: MomentFilter = .feed
    @Published private(set) var posts: [Moment] = []
    @Published private(set) var blocked = Set<Int64>()
    @Published private(set) var pendingLikes = Set<Int64>()
    @Published private(set) var loading = false
    @Published private(set) var more = false
    @Published private(set) var error = ""
    private var page = 0
    private var cursor: Int64?
    private var requestID = UUID()
    private var blocksRequestID = UUID()
    private(set) var retryNext = false
    private var backFilter: MomentFilter = .feed
    private let pageSize = 20

    func select(_ destination: MomentFilter) {
        guard filter != destination else { return }
        if case .author(let id, _) = destination {
            if case .author(let activeID, _) = filter, id == activeID { return }
            backFilter = filter
        }
        requestID = UUID()
        filter = destination
        posts = []
        error = ""
        page = 0
        cursor = nil
        more = false
        loading = false
    }

    func back() { select(backFilter) }

    // A tab change invalidates the previous request, including a slow pull-to-refresh.
    func load(_ store: KakaNativeStore, next: Bool = false) async {
        guard let session = store.session, !next || (more && !loading) else { return }
        let id = UUID()
        retryNext = next
        requestID = id
        let scope = filter
        let currentPage = next ? page + 1 : 1
        let after = next ? cursor : nil
        loading = true
        error = ""
        defer { if requestID == id { loading = false } }
        do {
            let slice = try await store.withAPI { api in
                try await scope.page(api: api, viewer: session.userID, index: currentPage, cursor: after, size: pageSize)
            }
            guard requestID == id, !Task.isCancelled else { return }
            var seen = next ? Set(posts.map(\.id)) : Set<Int64>()
            let unique = slice.rows.compactMap(Moment.init).filter { seen.insert($0.id).inserted }
            let visible = unique.filter { !blocked.contains($0.author ?? 0) }
            posts = next ? posts + visible : visible
            page = currentPage
            // Both totals are per-page. The merged feed also requires a fresh cursor.
            cursor = slice.cursor
            more = slice.rows.count == pageSize && !unique.isEmpty
                && (scope != .feed || ((cursor ?? 0) > 0 && cursor != after))
        } catch {
            if requestID == id && !Task.isCancelled { self.error = store.message(error) }
        }
    }

    func updateBlocks(_ store: KakaNativeStore) async {
        let id = UUID()
        blocksRequestID = id
        guard let result = try? await store.withAPI({ try await $0.userBlockIds() }),
              id == blocksRequestID, let ids = result.rows else { return }
        let exclusions = Set(ids.compactMap { KakaRemoteClient.userID(($0 as? KakaMemberFields)?["userId"] ?? $0) })
        guard exclusions.count == ids.count else { return }
        blocked = exclusions
        posts.removeAll { exclusions.contains($0.author ?? 0) }
    }

    func hide(_ author: Int64) {
        blocksRequestID = UUID()
        blocked.insert(author)
        posts.removeAll { $0.author == author }
    }

    func changed(_ post: Moment, to replacement: Moment?) {
        guard let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        if let replacement { posts[index] = replacement }
        else { posts.remove(at: index) }
    }

    func like(_ post: Moment, in store: KakaNativeStore) async {
        guard !post.isOfficial, !loading, pendingLikes.insert(post.id).inserted else { return }
        defer { pendingLikes.remove(post.id) }
        do {
            let response = try await store.withAPI { try await $0.momentsLike(id: post.id, optionType: post.liked ? 0 : 1) }
            guard response.success == true else { throw KakaAccountStore.Failure.rejected }
            if let index = posts.firstIndex(where: { $0.id == post.id }), posts[index].liked == post.liked {
                posts[index].toggleLike()
            }
        } catch { store.notify(store.message(error)) }
    }
}

@MainActor
struct VavaMoments: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var timeline = MomentTimeline()
    @State private var selected: Moment?
    @State private var composing = false
    @State private var draft = MomentDraft()
    @State private var config: KakaV2API.MomentsPublishConfigResult?
    @State private var configFailed = false
    @State private var configRequestID = UUID()
    @State private var openingRoom = false

    private var visible: Bool {
        scenePhase == .active && store.tab == .moments && store.route == nil && !store.studioOpen
    }

    var body: some View {
        VStack(spacing: 8) {
            toolbar
            ScrollView {
                LazyVStack(spacing: 12) {
                    if configFailed {
                        Button("Retry posting options") { Task { await loadConfig() } }
                            .buttonStyle(KakaPressStyle()).foregroundStyle(KakaTheme.accent)
                            .frame(minHeight: 44)
                    }
                    ForEach(timeline.posts) { post in
                        postCard(post)
                    }
                    footer
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
            }
            .id(timeline.filter)
            .refreshable {
                await timeline.load(store)
                await loadConfig()
            }
        }
        .frame(maxWidth: 620)
        .frame(maxWidth: .infinity)
        .foregroundStyle(KakaTheme.ink)
        .task(id: timeline.filter) { await timeline.load(store) }
        .task(id: visible) {
            guard visible else { return }
            await loadConfig()
            await timeline.updateBlocks(store)
        }
        .sheet(isPresented: $composing) {
            MomentComposer(draft: $draft, allowsPosting: config?.publishEnabled == true,
                           allowsImages: config?.imageUploadEnabled == true) {
                composing = false
                store.notify("Posted to My posts.")
                if timeline.filter == .mine { Task { await timeline.load(store) } }
                else { timeline.select(.mine) }
            }
        }
        .sheet(item: $selected) { post in
            MomentThread(original: post, timeline: timeline)
        }
    }

    private var toolbar: some View {
        HStack(spacing: 8) {
            if case .author(_, let name) = timeline.filter {
                Button { timeline.back() } label: {
                    KakaGlyph("next", size: 18).rotationEffect(.degrees(180)).frame(width: 44, height: 44)
                }
                .buttonStyle(KakaPressStyle()).accessibilityLabel("Back to moments")
                Text(name).font(.headline).lineLimit(1)
                Spacer(minLength: 0)
            } else {
                KakaSectionPicker(titles: MomentFilter.tabs.map(\.title),
                                  selected: MomentFilter.tabs.firstIndex(of: timeline.filter) ?? 0) {
                    timeline.select(MomentFilter.tabs[$0])
                }
            }
            if #unavailable(iOS 16) {
                Button("Refresh") {
                    Task {
                        await timeline.load(store)
                        await loadConfig()
                    }
                }
                .font(.subheadline.bold())
                .frame(minHeight: 44)
                .buttonStyle(KakaPressStyle())
                .disabled(timeline.loading)
            }
            if config?.publishEnabled == true {
                Button { composing = true } label: {
                    KakaGlyph(draft.isEmpty ? "create" : "pencil", size: 22)
                        .foregroundStyle(.white).frame(width: 44, height: 44)
                        .background(KakaTheme.accent, in: Circle())
                }
                .buttonStyle(KakaPressStyle())
                .accessibilityLabel(draft.isEmpty ? "New post" : "Continue draft")
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func postCard(_ post: Moment) -> some View {
        let photos = post.photos
        return VStack(alignment: .leading, spacing: 10) {
            MomentHeader(post: post, onBlock: timeline.hide) {
                if let id = post.author, id > 0 {
                    timeline.select(id == store.session?.userID ? .mine : .author(id, post.name))
                }
            }
            if !post.caption.isEmpty || !post.data.string("title").isEmpty {
                Button { selected = post } label: {
                    MomentText(post: post, expanded: false)
                }
                .buttonStyle(KakaPressStyle())
            }
            if !photos.isEmpty { MomentPhotos(urls: photos) }
            if let roomID = post.liveID, roomID > 0 {
                roomButton(id: roomID, voice: false)
            } else if let roomID = post.partyID, roomID > 0 {
                roomButton(id: roomID, voice: true)
            }
            postActions(post)
        }
        .padding(.horizontal, 14)
        .padding(.top, 14).padding(.bottom, 5)
        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func postActions(_ post: Moment) -> some View {
        let pending = timeline.pendingLikes.contains(post.id)
        return HStack(spacing: 10) {
            if !post.isOfficial {
                Button { Task { await timeline.like(post, in: store) } } label: {
                    MomentCount(icon: "follow", count: post.data.number("likeNum") ?? 0)
                        .foregroundStyle(post.liked ? KakaTheme.liveAccent : KakaTheme.muted)
                        .background(post.liked ? KakaTheme.liveAccent.opacity(0.1) : Color.clear, in: Capsule())
                        .scaleEffect(post.liked && !reduceMotion ? 1.06 : 1)
                }
                .accessibilityLabel(post.liked ? "Unlike" : "Like")
                .accessibilityAddTraits(post.liked ? .isSelected : [])
                .disabled(timeline.loading || pending)
                .opacity(pending ? 0.5 : 1)
                Button { selected = post } label: {
                    MomentCount(icon: "chat", count: post.data.number("commentNum") ?? 0)
                }
                .accessibilityLabel("Comments")
            }
            Spacer(minLength: 0)
            Button { selected = post } label: {
                KakaGlyph("next", size: 16).frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .accessibilityLabel("Open post")
        }
        .buttonStyle(KakaPressStyle())
        .foregroundStyle(KakaTheme.muted)
        .animation(reduceMotion ? nil : .spring(response: 0.29, dampingFraction: 0.74), value: post.liked)
        .disabled(pending)
    }

    private func roomButton(id: Int64, voice: Bool) -> some View {
        Button {
            Task { await enterRoom(id, voice: voice) }
        } label: {
            HStack(spacing: 8) {
                KakaGlyph(voice ? "voice" : "live", size: 19)
                Text(voice ? "Join voice room" : "Watch live").font(.subheadline.bold())
                Spacer()
                KakaGlyph("next", size: 14)
            }
            .foregroundStyle(voice ? KakaTheme.voiceAccent : KakaTheme.liveAccent)
            .padding(.horizontal, 12).frame(minHeight: 44)
            .background(KakaTheme.base, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(KakaPressStyle()).disabled(openingRoom)
    }

    private func enterRoom(_ id: Int64, voice: Bool) async {
        guard !openingRoom, let token = store.session?.token else { return }
        openingRoom = true
        let filter = timeline.filter
        defer { openingRoom = false }
        do {
            let room = try await store.resolveRoom(id: id, voice: voice)
            guard visible, timeline.filter == filter, !store.hasOpenSheet, !composing, selected == nil,
                  store.session?.token == token else { return }
            guard let room, !store.isHidden(room.id), !store.isLiveEnded(room) else { store.notify("This room is unavailable."); return }
            if !room.awaitingVoiceDetails { store.remember([room]) }
            if voice { store.open(.room(room)) }
            else { store.openLive(room, lineup: [room]) }
        } catch {
            if visible, store.session?.token == token { store.notify(store.message(error)) }
        }
    }

    @ViewBuilder private var footer: some View {
        if timeline.loading {
            KakaRhythmProgress(title: "Loading moments").padding(.vertical, 32)
        } else if !timeline.error.isEmpty {
            Text(timeline.error).font(.subheadline).foregroundStyle(KakaTheme.liveAccent)
            KakaStudioButton(title: "Try again") { Task { await timeline.load(store, next: timeline.retryNext) } }
        } else if timeline.more {
            KakaStudioButton(title: "More posts") { Task { await timeline.load(store, next: true) } }
        } else if timeline.posts.isEmpty {
            VStack(spacing: 14) {
                KakaEditorialPhoto(asset: "HostConversation").aspectRatio(2.4, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                Text(timeline.filter == .mine ? "Your moments" : "No posts yet").font(.title3.bold())
                if (timeline.filter == .mine || timeline.filter == .feed) && config?.publishEnabled == true {
                    Text("Share a photo, a thought or a few lines from your latest verse.")
                        .multilineTextAlignment(.center).foregroundStyle(KakaTheme.muted)
                    KakaStudioButton(title: draft.isEmpty ? "New post" : "Continue draft",
                                     icon: "line-pencil.png", emphasis: true) { composing = true }
                }
            }
        }
    }

    private func loadConfig() async {
        let stamp = UUID()
        configRequestID = stamp
        do {
            let options = try await store.withAPI { try await $0.momentsPublishConfig() }
            guard stamp == configRequestID else { return }
            config = options
            configFailed = false
        } catch {
            guard stamp == configRequestID, !Task.isCancelled else { return }
            configFailed = true
            config = nil
        }
    }
}

private struct MomentHeader: View {
    let post: Moment
    let onBlock: (Int64) -> Void
    var onAuthor: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 8) {
            if let onAuthor, (post.author ?? 0) > 0 {
                Button(action: onAuthor) { identity }.buttonStyle(KakaPressStyle())
                    .accessibilityHint("View posts by this person")
            } else {
                identity
            }
            Spacer(minLength: 0)
            if let author = post.author, !post.isOfficial {
                VavaSafetyButton(userID: author, name: post.name, context: "Post #\(post.id)") {
                    onBlock(author)
                }
            }
        }
    }

    private var identity: some View {
        HStack(spacing: 10) {
            KakaPortrait(url: post.data.picture("icon"), size: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(post.name).font(.headline).lineLimit(2)
                HStack(spacing: 5) {
                    if post.data.flag("isNewOffical") {
                        Text("New").foregroundStyle(KakaTheme.liveAccent)
                    }
                    if post.data.flag("top") || post.data.flag("officalTop") {
                        Text("Pinned").foregroundStyle(KakaTheme.accent)
                    }
                    Text(post.data.dateLabel("createTime")).foregroundStyle(KakaTheme.muted)
                }.font(.caption)
            }
        }
        .contentShape(Rectangle())
        .multilineTextAlignment(.leading)
    }
}

private struct MomentText: View {
    let post: Moment
    let expanded: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !post.data.string("title").isEmpty {
                Text(post.data.string("title")).font(.headline)
            }
            if !post.caption.isEmpty {
                Text(post.caption)
                    .font(post.photos.isEmpty && post.caption.count < 100 ? .title3.weight(.medium) : .body)
                    .lineSpacing(3)
                    .lineLimit(expanded ? nil : 5)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

private struct MomentCount: View {
    let icon: String
    let count: Int64

    var body: some View {
        HStack(spacing: 6) {
            KakaGlyph(icon, size: 21)
            Text(max(0, count).formatted()).font(.subheadline.weight(.medium).monospacedDigit())
        }
        .padding(.horizontal, 8)
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Capsule())
        .accessibilityValue(String(max(0, count)))
    }
}

private struct MomentPhotos: View {
    let urls: [URL]
    @State private var album: KakaPhotoAlbum?

    var body: some View {
        let count = urls.count == 1 ? 1 : ([2, 4].contains(urls.count) ? 2 : 3)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: count)
        LazyVGrid(columns: columns, spacing: 4) {
            ForEach(Array(urls.enumerated()), id: \.element) { index, url in
                Button { album = KakaPhotoAlbum(images: urls, start: index) } label: {
                    Color.clear.aspectRatio(count == 1 ? 1.12 : 1, contentMode: .fit)
                        .overlay { KakaNativeImage(asset: "line-photo.png", remote: url).scaledToFill() }
                        .clipped().contentShape(Rectangle())
                }
                .buttonStyle(KakaPressStyle())
                .accessibilityLabel("View photo \(index + 1) of \(urls.count)")
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .fullScreenCover(item: $album) { KakaPhotoViewer(album: $0) }
    }
}

// Kept in the account-scoped tab while the sheet is closed. Never auto-post a draft.
private struct MomentDraft {
    enum Audience: Int, CaseIterable {
        case everyone = 1, friends = 3, onlyMe = 2

        var title: String {
            switch self {
            case .everyone: return "Everyone"
            case .friends: return "Friends"
            case .onlyMe: return "Only me"
            }
        }
    }

    var text = ""
    var photos: [String] = []
    var audience: Audience = .everyone
    var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    var isEmpty: Bool { trimmed.isEmpty && photos.isEmpty }
}

@MainActor
private struct MomentComposer: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Binding var draft: MomentDraft
    let allowsPosting: Bool
    let allowsImages: Bool
    let published: () -> Void
    @StateObject private var presenter = KakaStudioPresenter()
    @FocusState private var focused: Bool
    @State private var working = ""
    @State private var feedback = ""
    @State private var excerpts: [VavaVerseExcerpt] = []
    @State private var choosingVerse = false
    @State private var discard = false

    private var busy: Bool { !working.isEmpty }
    private var canPost: Bool {
        allowsPosting && !busy && !draft.trimmed.isEmpty && draft.text.utf16.count <= 500
            && (draft.photos.isEmpty || allowsImages) && draft.photos.count <= 9
    }

    var body: some View {
        KakaRoomSheet(title: "New post", locked: busy, art: .studio) {
            editor
            if !draft.photos.isEmpty { uploadedPhotos }
            tools
            VStack(alignment: .leading, spacing: 4) {
                Text("Who can see this?").font(.subheadline.bold())
                KakaSectionPicker(titles: MomentDraft.Audience.allCases.map(\.title),
                                  selected: MomentDraft.Audience.allCases.firstIndex(of: draft.audience) ?? 0,
                                  compact: true) { draft.audience = MomentDraft.Audience.allCases[$0] }
            }
            if busy {
                HStack {
                    KakaRhythmProgress(title: working)
                    Text(working).font(.subheadline.weight(.medium))
                }
            }
            if !allowsPosting {
                Text("Posting is unavailable. Keep this draft open or try again in this session.")
                    .font(.subheadline).foregroundStyle(KakaTheme.muted)
            } else if !feedback.isEmpty {
                Text(feedback).font(.subheadline).foregroundStyle(KakaTheme.liveAccent)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            KakaStudioButton(title: "Post", icon: "line-send.png", emphasis: true) {
                Task { await publish() }
            }
            .disabled(!canPost).opacity(canPost ? 1 : 0.48)
            if !draft.isEmpty {
                if discard {
                    KakaRoomActionGroup {
                        KakaStudioButton(title: "Keep editing") { discard = false }
                        KakaStudioButton(title: "Discard draft", icon: "line-trash.png") {
                            draft = MomentDraft()
                            feedback = ""
                            discard = false
                        }
                    }
                } else {
                    Button("Clear draft") { discard = true }
                        .buttonStyle(KakaPressStyle()).foregroundStyle(KakaTheme.muted)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
        }
        .background(KakaStudioPresenterAnchor(presenter: presenter).allowsHitTesting(false).accessibilityHidden(true))
        .interactiveDismissDisabled(busy)
        .disabled(busy)
        .onAppear { excerpts = VavaVerseExcerpt.choices(in: store.record) }
        .sheet(isPresented: $choosingVerse) {
            KakaStudioSheet(title: "Choose four bars") {
                ForEach(excerpts) { excerpt in
                    Button {
                        if !draft.text.isEmpty { draft.text += "\n" }
                        draft.text += excerpt.lines
                        choosingVerse = false
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(excerpt.title).font(.subheadline.bold()).foregroundStyle(KakaTheme.accent)
                            Text(excerpt.lines).font(.body).fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                        .multilineTextAlignment(.leading)
                    }.buttonStyle(KakaPressStyle())
                }
            }
        }
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topLeading) {
                TextEditor(text: $draft.text)
                    .focused($focused)
                    .frame(height: 146)
                    .accessibilityLabel("Post text")
                if draft.text.isEmpty {
                    Text("Share a thought or drop a few bars…").foregroundStyle(KakaTheme.muted)
                        .padding(.horizontal, 5).padding(.vertical, 8)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            HStack {
                if focused {
                    Button("Done") { focused = false }
                        .buttonStyle(KakaPressStyle()).frame(minHeight: 44).foregroundStyle(KakaTheme.accent)
                }
                Spacer()
                Text("\(draft.text.utf16.count)/500").font(.caption.monospacedDigit())
                    .foregroundStyle(draft.text.utf16.count > 500 ? KakaTheme.liveAccent : KakaTheme.muted)
            }
        }
        .padding(14)
        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 20))
    }

    private var tools: some View {
        KakaRoomActionGroup {
            if allowsPosting && allowsImages {
                KakaStudioButton(title: "Photos · \(draft.photos.count)/9", icon: "line-photo.png") {
                    Task { await addPhotos() }
                }.disabled(draft.photos.count >= 9)
            }
            if !excerpts.isEmpty {
                KakaStudioButton(title: "Add a verse", icon: "line-write.png") {
                    focused = false
                    choosingVerse = true
                }
            }
        }
    }

    private var uploadedPhotos: some View {
        VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 86), spacing: 6)], spacing: 6) {
                ForEach(draft.photos, id: \.self) { address in
                    Color.clear.aspectRatio(1, contentMode: .fit)
                        .overlay { KakaNativeImage(asset: "line-photo.png", remote: KakaRoomFields.url(address)).scaledToFill() }
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(alignment: .topTrailing) {
                            Button { draft.photos.removeAll { $0 == address } } label: {
                                KakaGlyph("close", size: 14)
                                    .frame(width: 29, height: 29).background(.white, in: Circle())
                                    .frame(width: 44, height: 44).contentShape(Rectangle())
                            }.buttonStyle(KakaPressStyle()).accessibilityLabel("Remove photo")
                        }
                }
            }
            Text(allowsImages ? "Photos need to pass review before posting." : "Photo posts are unavailable. Remove the photos to continue.")
                .font(.footnote).foregroundStyle(KakaTheme.muted)
        }
    }

    private func addPhotos() async {
        guard !busy, allowsPosting, allowsImages, draft.photos.count < 9, let token = store.session?.token else { return }
        guard let controller = presenter.controller else {
            feedback = "Couldn’t open your photos. Try again."
            return
        }
        focused = false
        working = "Choosing photos…"
        feedback = ""
        defer { working = "" }
        do {
            let uploader = KakaAvatarUpload.shared
            let available = 9 - draft.photos.count
            let providers = try await uploader.pickMomentPhotos(from: controller, limit: available)
            for (index, provider) in providers.prefix(available).enumerated() {
                guard store.session?.token == token else { return }
                working = "Uploading \(index + 1) of \(providers.count)…"
                let image = try await KakaAvatarUpload.image(from: provider, square: false)
                let url = try await uploader.uploadRoomCover(image, session: token)
                guard store.session?.token == token else { return }
                // Success here means queued, not approved. Creation is the final moderation check.
                let check = try await store.withAPI { try await $0.momentsImgCheck(imgUrls: [url]) }
                guard check.success == true else { throw KakaAccountStore.Failure.rejected }
                if !draft.photos.contains(url) { draft.photos.append(url) }
            }
        } catch {
            if store.session?.token == token { feedback = store.message(error) }
        }
    }

    private func publish() async {
        guard canPost, let token = store.session?.token else { return }
        focused = false
        working = "Posting…"
        feedback = ""
        defer { working = "" }
        let photos = draft.photos
        do {
            let result = try await store.withAPI {
                try await $0.momentsCreate(textContent: draft.trimmed, imgUrls: photos.isEmpty ? nil : photos,
                                           displayRange: draft.audience.rawValue)
            }
            if result.published == true {
                draft = MomentDraft()
                published()
            } else if let level = result.targetLevel {
                feedback = "Posting unlocks at level \(level). Your draft is still here."
            } else if let valid = result.validImgUrls, photos.contains(where: { !valid.contains($0) }) {
                draft.photos = photos.filter { valid.contains($0) }
                feedback = "Photos that didn’t pass review were removed. Check your post before trying again."
            } else {
                feedback = "Your post wasn’t published. Your draft is still here."
            }
        } catch {
            if store.session?.token == token {
                feedback = store.message(error)
                if !photos.isEmpty { feedback += " If your photos are still in review, try again shortly." }
            }
        }
    }
}

private struct MomentComment: Identifiable {
    let id: Int64
    let data: KakaMemberFields
    var author: Int64? { data.number("userId") }
    var name: String { data.string("nickname") }
    var replies: [MomentComment] {
        var seen = Set<Int64>()
        return (data["subComments"] as? [KakaMemberFields] ?? []).compactMap(MomentComment.init)
            .filter { seen.insert($0.id).inserted }
    }

    init?(_ fields: KakaMemberFields) {
        guard let id = fields.number("id"), id > 0 else { return nil }
        self.id = id
        data = fields
    }
}

@MainActor
private struct MomentThread: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dismiss) private var dismiss
    let original: Moment
    @ObservedObject var timeline: MomentTimeline
    @State private var detail: Moment?
    @State private var comments: [MomentComment] = []
    @State private var page = 0
    @State private var more = false
    @State private var text = ""
    @State private var replyingTo: MomentComment?
    @FocusState private var focused: Bool
    @State private var error = ""
    @State private var busy = false
    @State private var confirming = false
    @State private var sharing = false
    private let size = 20

    private var post: Moment { detail ?? original }
    private var allowsComments: Bool { !original.isOfficial && !post.isOfficial }
    private var content: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canSend: Bool { !content.isEmpty && content.utf16.count <= 900 && !busy && allowsComments }

    var body: some View {
        KakaRoomSheet(title: "Post", locked: busy, art: .studio) {
            MomentHeader(post: post, onBlock: { author in
                timeline.hide(author)
                dismiss()
            })
            MomentText(post: post, expanded: true).textSelection(.enabled)
            if !post.photos.isEmpty { MomentPhotos(urls: post.photos) }
            if let detail, let author = detail.author, author == store.session?.userID {
                ownerTools
            }
            if busy { KakaRhythmProgress(title: "Updating post") }
            if !error.isEmpty {
                Text(error).font(.subheadline).foregroundStyle(KakaTheme.liveAccent)
                    .accessibilityAddTraits(.updatesFrequently)
                KakaStudioButton(title: "Refresh post") { Task { await reload() } }
            }
            if allowsComments, detail != nil {
                discussion
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if allowsComments && detail != nil && !confirming { commentField }
        }
        .disabled(busy)
        .interactiveDismissDisabled(busy)
        .task { await reload() }
        .sheet(isPresented: $sharing) { KakaRoomSharing(text: post.caption) }
    }

    @ViewBuilder private var ownerTools: some View {
        if confirming {
            Text("Delete this post and all its comments?").font(.headline)
            KakaRoomActionGroup {
                KakaStudioButton(title: "Keep post") { confirming = false }
                KakaStudioButton(title: "Delete post", icon: "line-trash.png") { Task { await delete() } }
            }
        } else {
            KakaRoomActionGroup {
                if !post.caption.isEmpty {
                    KakaStudioButton(title: "Share text", icon: "line-share.png") {
                        focused = false
                        sharing = true
                    }
                }
                KakaStudioButton(title: "Delete", icon: "line-trash.png") {
                    focused = false
                    confirming = true
                }
            }
        }
    }

    @ViewBuilder private var discussion: some View {
        KakaTheme.line.frame(height: 0.5)
        Text("Comments").font(.headline)
        if comments.isEmpty && !busy && error.isEmpty {
            Text("Be the first to reply.").font(.subheadline).foregroundStyle(KakaTheme.muted)
        }
        LazyVStack(alignment: .leading, spacing: 16) {
            ForEach(comments) { comment in
                if !timeline.blocked.contains(comment.author ?? 0) {
                    VStack(alignment: .leading, spacing: 6) {
                        commentRow(comment, topLevel: true)
                        ForEach(comment.replies) { reply in
                            if !timeline.blocked.contains(reply.author ?? 0) {
                                commentRow(reply, topLevel: false).padding(.leading, 30)
                            }
                        }
                    }
                }
            }
        }
        if more { KakaStudioButton(title: "More comments") { Task { await reload(next: true) } } }
    }

    private func commentRow(_ comment: MomentComment, topLevel: Bool) -> some View {
        HStack(alignment: .top, spacing: 9) {
            KakaPortrait(url: comment.data.picture("icon"), size: topLevel ? 34 : 28)
            VStack(alignment: .leading, spacing: 5) {
                Text(comment.name).font(.subheadline.bold()).foregroundStyle(KakaTheme.accent)
                Text(comment.data.string("commentContent")).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Text(comment.data.dateLabel("createTime")).font(.caption)
                    if topLevel {
                        Button {
                            replyingTo = comment
                            focused = true
                        } label: {
                            Text("Reply").font(.subheadline.bold()).frame(minWidth: 44, minHeight: 44)
                        }.buttonStyle(KakaPressStyle())
                    }
                }.foregroundStyle(KakaTheme.muted)
            }
            Spacer(minLength: 0)
            if let author = comment.author {
                VavaSafetyButton(userID: author, name: comment.name, context: "Post #\(post.id), comment #\(comment.id)") {
                    timeline.hide(author)
                    if author == post.author { dismiss() }
                    if author == replyingTo?.author { replyingTo = nil }
                }
            }
        }
    }

    private var commentField: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let replyingTo {
                HStack {
                    Text("Replying to \(replyingTo.name)").font(.subheadline).foregroundStyle(KakaTheme.accent)
                    Spacer(minLength: 0)
                    KakaStageIconButton(title: "Cancel reply", artwork: "line-close.png") { self.replyingTo = nil }
                }
            }
            HStack(spacing: 6) {
                if #available(iOS 16, *) {
                    TextField(replyingTo == nil ? "Add a comment" : "Write a reply", text: $text, axis: .vertical)
                        .lineLimit(1...5).focused($focused)
                } else {
                    TextField(replyingTo == nil ? "Add a comment" : "Write a reply", text: $text).focused($focused)
                }
                KakaStageIconButton(title: "Post comment", artwork: "line-send.png",
                                    accent: canSend ? KakaTheme.accent : KakaTheme.muted) {
                    Task { await send() }
                }.disabled(!canSend)
            }
            .padding(.leading, 14).padding(.trailing, 4).padding(.vertical, 3)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 20))
            if content.utf16.count > 900 {
                Text("Comments can be up to 900 characters.").font(.caption).foregroundStyle(KakaTheme.liveAccent)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .frame(maxWidth: 640).frame(maxWidth: .infinity)
        .background(KakaTheme.base)
    }

    private func reload(next: Bool = false) async {
        guard !busy, !next || more else { return }
        busy = true
        error = ""
        defer { busy = false }
        do {
            if !next {
                let result = try await store.withAPI { try await $0.momentsDetail(id: original.id) }
                guard let fields = result.raw as? KakaMemberFields, var updated = Moment(fields),
                      updated.id == original.id else { throw KakaAccountStore.Failure.rejected }
                if original.isOfficial { updated.data["appId"] = "0" }
                if let author = updated.author, timeline.blocked.contains(author) {
                    timeline.hide(author)
                    dismiss()
                    return
                }
                detail = updated
                timeline.changed(original, to: updated)
                comments = []
                more = false
                page = 0
            }
            guard allowsComments else { return }
            let target = page + 1
            let result = try await store.withAPI {
                try await $0.momentsGetComments(friendsCircleId: original.id, currentPage: target, pageSize: size)
            }
            guard let rows = result.rows else { throw KakaAccountStore.Failure.rejected }
            var seen = Set(comments.map(\.id))
            let additions = rows.compactMap { $0.raw as? KakaMemberFields }.compactMap(MomentComment.init)
                .filter { ($0.data.number("parentCommentId") ?? 0) <= 0 && seen.insert($0.id).inserted }
            comments += additions
            page = target
            more = rows.count == size && !additions.isEmpty
        } catch { if !Task.isCancelled { self.error = store.message(error) } }
    }

    private func send() async {
        guard canSend, detail != nil else { return }
        busy = true
        error = ""
        do {
            let response = try await store.withAPI {
                try await $0.momentsComment(friendsCircleId: original.id, commentContent: content,
                                            parentCommentId: replyingTo?.id)
            }
            guard response.success == true else { throw KakaAccountStore.Failure.rejected }
            text = ""
            replyingTo = nil
            focused = false
            busy = false
            await reload()
        } catch {
            self.error = store.message(error)
            busy = false
        }
    }

    private func delete() async {
        guard confirming, !busy, let owner = detail?.author, owner == store.session?.userID else { return }
        busy = true
        defer { busy = false }
        do {
            let response = try await store.withAPI { try await $0.momentsDelete(id: original.id) }
            guard response.success == true else { throw KakaAccountStore.Failure.rejected }
            timeline.changed(original, to: nil)
            dismiss()
        } catch { self.error = store.message(error) }
    }
}
