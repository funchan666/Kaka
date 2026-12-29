import SwiftUI
import UIKit

private extension KakaV2API.AnchorDetailResult {
    func posts(by author: Int64) -> [KakaMemberFields] {
        guard detail?.userId == author else { return [] }
        let items = moments?.map(\.raw) ?? friendCircleList ?? []
        return items.compactMap { $0 as? KakaMemberFields }.filter { $0.number("userId") == author }
    }
}

private enum MomentFilter: Hashable {
    case feed, members, photos, official, mine, author(Int64, String, isHost: Bool)

    static let tabs: [MomentFilter] = [.feed, .members, .photos, .official]

    var title: String {
        switch self {
        case .feed: return "Feed"
        case .members: return "Members"
        case .photos: return "Photos"
        case .official: return "Official"
        case .mine: return "My posts"
        case .author(_, let name, _): return name
        }
    }

    @MainActor var usesFeed: Bool {
        if case .author(_, _, true) = self { return false }
        return self == .feed || self == .members || !KakaServiceBridge.supports(.momentsQueryList)
    }

    func matches(_ post: Moment, viewer: Int64) -> Bool {
        switch self {
        case .feed: return true
        case .members: return !post.isOfficial
        case .photos: return !post.photos.isEmpty
        case .official: return post.isOfficial
        case .mine: return post.author == viewer
        case .author(let id, _, _): return post.author == id
        }
    }

    @MainActor
    func page(api: KakaV2API, viewer: Int64, index: Int, cursor: Int64?, size: Int) async throws -> MomentPage {
        if case .author(let id, _, true) = self {
            let result = try await api.anchorDetail(userId: id)
            guard result.detail?.userId == id else { throw KakaAccountStore.Failure.rejected }
            return MomentPage(rows: result.posts(by: id), cursor: nil)
        }
        if usesFeed {
            let feed = try await api.momentsFeed(cursorId: cursor, size: size)
            guard let rows = feed.list?.rows else { throw KakaAccountStore.Failure.rejected }
            return MomentPage(rows: rows.compactMap { $0.raw as? KakaMemberFields }, cursor: feed.nextCursor)
        }
        let type: Int
        var authorID: Int64?
        switch self {
        case .feed, .members: throw KakaAccountStore.Failure.invalidInput
        case .photos: type = 2
        case .official: type = 1
        case .mine: type = 3; authorID = viewer
        case .author(let id, _, _): type = 3; authorID = id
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

// Posts, comments and replies all carry their own id alongside the author's userId.
private struct MomentAuthor: Identifiable {
    let member: KakaNativeHost
    let isHost: Bool
    var id: Int64 { member.id }

    init?(_ fields: KakaMemberFields) {
        guard let id = KakaRoomFields.id(fields, keys: ["userId"]) else { return nil }
        let name = fields.string("nickname")
        member = KakaNativeHost(id: id, name: name.isEmpty ? "Vava member" : name, bio: "",
                                portrait: fields.picture("icon"), style: "")
        isHost = fields.number("userType") == 2
    }
}

private struct Moment: Identifiable {
    let id: Int64
    var data: KakaMemberFields
    var author: Int64? { KakaRoomFields.id(data, keys: ["userId"]) }
    var name: String { data.string("nickname").isEmpty ? "Vava member" : data.string("nickname") }
    // The feed contract uses appId, not the author's userType, to restrict interaction.
    var isOfficial: Bool { data.string("appId") == "0" }
    var liked: Bool { data.flag("likeFlag") }
    var likeCount: Int64 { max(0, data.number("likeNum") ?? 0) }
    var commentCount: Int64 { max(0, data.number("commentNum") ?? 0) }
    var photos: [URL] {
        var seen = Set<URL>()
        return (data["imgUrls"] as? [String] ?? []).prefix(9)
            .compactMap { KakaRoomFields.url($0) }.filter { seen.insert($0).inserted }
    }
    var caption: String { data.string("textContent") }
    var hasText: Bool { !caption.isEmpty || !data.string("title").isEmpty }
    var liveID: Int64? { (data["agoraLiveSimpleVO"] as? KakaMemberFields)?.number("id") }
    var partyID: Int64? { data.number("partyRoomId") }

    init?(_ fields: KakaMemberFields) {
        guard let id = KakaRoomFields.id(fields, keys: ["id"]) else { return nil }
        self.id = id
        data = fields
    }

    mutating func toggleLike() {
        data["likeNum"] = liked ? max(0, likeCount - 1) : min(likeCount, Int64.max - 1) + 1
        data["likeFlag"] = liked ? 0 : 1
    }
}

@MainActor
final class MomentTimeline: ObservableObject {
    @Published fileprivate private(set) var filter: MomentFilter = .feed
    @Published fileprivate private(set) var posts: [Moment] = []
    @Published private(set) var blocked = Set<Int64>()
    @Published private(set) var pendingLikes = Set<Int64>()
    @Published private(set) var likeErrors: [Int64: String] = [:]
    @Published private(set) var loading = false
    @Published private(set) var more = false
    @Published private(set) var error = ""
    private var page = 0
    private var cursor: Int64?
    private var requestID = UUID()
    private var likesDuringLoad: [Int64: Bool] = [:]
    private(set) var retryNext = false
    private var backFilter: MomentFilter = .feed
    private let pageSize = 20

    // The profile already requested this host's card for room availability.
    // Keep its posts separate from the selected tab, feed cursor and draft.
    func showHostPosts(_ card: KakaV2API.AnchorDetailResult, author: Int64, excluding ids: Set<Int64>) {
        blocked = ids
        var seen = Set<Int64>()
        posts = ids.contains(author) ? [] : card.posts(by: author).compactMap(Moment.init).filter {
            seen.insert($0.id).inserted && (!$0.photos.isEmpty || $0.hasText)
        }
    }

    fileprivate func select(_ destination: MomentFilter) {
        guard filter != destination else { return }
        if case .author(let id, _, _) = destination {
            if case .author(let activeID, _, _) = filter, id == activeID { return }
            if filter != .mine { backFilter = filter }
        } else if destination == .mine, MomentFilter.tabs.contains(filter) {
            backFilter = filter
        }
        requestID = UUID()
        filter = destination
        posts = []
        likeErrors = [:]
        likesDuringLoad = [:]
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
        likesDuringLoad = [:]
        if !next { likeErrors = [:] }
        let scope = filter
        let currentPage = next ? page + 1 : 1
        var after = next ? cursor : nil
        loading = true
        error = ""
        defer {
            if requestID == id {
                loading = false
                likesDuringLoad = [:]
            }
        }
        do {
            let localFilter = scope.usesFeed && scope != .feed
            let size = localFilter ? 50 : pageSize
            var seen = next ? Set(posts.map(\.id)) : Set<Int64>()
            // Bound the work for sparse filters. A filtered-out page is not the end of the feed.
            for attempt in 0..<3 {
                let start = after
                let slice = try await store.withAPI { api in
                    try await scope.page(api: api, viewer: session.userID, index: currentPage, cursor: start, size: size)
                }
                guard requestID == id, !Task.isCancelled, store.session?.token == session.token else { return }
                let unique = slice.rows.compactMap(Moment.init).filter { seen.insert($0.id).inserted }
                var visible = unique.filter {
                    !blocked.contains($0.author ?? 0) && (!localFilter || scope.matches($0, viewer: session.userID))
                }
                let hasNext: Bool
                if case .author(_, _, true) = scope {
                    hasNext = false // The anchor card returns one collection without a paging parameter.
                } else if scope.usesFeed {
                    hasNext = slice.rows.count == size && (slice.cursor ?? 0) > 0 && slice.cursor != start
                } else {
                    hasNext = slice.rows.count == size && !unique.isEmpty
                }
                if localFilter, visible.isEmpty, hasNext, attempt < 2 {
                    after = slice.cursor
                    continue
                }
                // A like may finish while switching from Feed to Members or refreshing either list.
                for index in visible.indices where !visible[index].isOfficial {
                    if let liked = likesDuringLoad[visible[index].id], visible[index].liked != liked {
                        visible[index].toggleLike()
                    }
                }
                posts = next ? posts + visible : visible
                page = currentPage
                cursor = slice.cursor
                more = hasNext
                break
            }
        } catch {
            if requestID == id && !Task.isCancelled { self.error = store.message(error) }
        }
    }

    func applyBlocks(_ exclusions: Set<Int64>) {
        guard exclusions != blocked else { return }
        blocked = exclusions
        posts.removeAll { exclusions.contains($0.author ?? 0) }
        if case .author(let id, _, _) = filter, exclusions.contains(id) { back() }
    }

    fileprivate func changed(_ post: Moment, to replacement: Moment?) {
        guard let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        if let replacement { posts[index] = replacement }
        else { posts.remove(at: index) }
    }

    fileprivate func like(_ post: Moment, in store: KakaNativeStore) async {
        guard !post.isOfficial, !store.blockedMemberIDs.contains(post.author ?? 0) else { return }
        guard let current = posts.first(where: { $0.id == post.id }) else {
            likeErrors[post.id] = "This post is no longer in the feed. Refresh Moments to check again."
            return
        }
        guard !current.isOfficial, current.liked == post.liked, pendingLikes.insert(post.id).inserted else { return }
        likeErrors[post.id] = nil
        defer { pendingLikes.remove(post.id) }
        do {
            let response = try await store.withAPI { try await $0.momentsLike(id: post.id, optionType: post.liked ? 0 : 1) }
            guard response.success == true else { throw KakaAccountStore.Failure.rejected }
            if loading { likesDuringLoad[post.id] = !post.liked }
            if let index = posts.firstIndex(where: { $0.id == post.id }),
               !posts[index].isOfficial, posts[index].liked == post.liked {
                posts[index].toggleLike()
            }
        } catch {
            if !Task.isCancelled, posts.contains(where: { $0.id == post.id }) {
                likeErrors[post.id] = store.message(error)
            }
        }
    }
}

@MainActor
struct VavaHostMoments: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ObservedObject var timeline: MomentTimeline
    @State private var selected: Moment?
    @State private var expanded = false

    var body: some View {
        let posts = timeline.posts
        if !posts.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    KakaSectionHeading("Moments")
                    Spacer(minLength: 0)
                    if posts.count > 3 {
                        Button { expanded.toggle() } label: {
                            Text(expanded ? "Show less" : "See all")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(KakaTheme.accent)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }.buttonStyle(KakaPressStyle())
                    }
                }
                let visible = posts.prefix(expanded ? posts.count : 3)
                if !textSize.isAccessibilitySize, posts.allSatisfy({ !$0.photos.isEmpty }) {
                    let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: min(3, visible.count))
                    LazyVGrid(columns: columns, spacing: 6) {
                        ForEach(visible) { post in
                            Button { selected = post } label: {
                                thumbnail(post).aspectRatio(visible.count == 1 ? 1.65 : 1, contentMode: .fit)
                            }
                            .buttonStyle(KakaPressStyle())
                            .accessibilityLabel(post.caption.isEmpty ? "Photo post" : post.caption)
                            .accessibilityValue(post.data.dateLabel("createTime"))
                        }
                    }
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(visible) { post in
                            postRow(post)
                                .overlay(alignment: .bottom) {
                                    if post.id != visible.last?.id { KakaTheme.line.frame(height: 0.5) }
                                }
                        }
                    }
                    .padding(.horizontal, 14)
                    .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
            }
            .fullScreenCover(item: $selected) { post in
                MomentThread(original: post, timeline: timeline)
            }
        }
    }

    private func thumbnail(_ post: Moment) -> some View {
        KakaTheme.control
            .overlay {
                KakaNativeImage(asset: "line-photo.png", remote: post.photos.first).scaledToFill()
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(Rectangle())
            .accessibilityHidden(true)
    }

    private func postRow(_ post: Moment) -> some View {
        let text = post.caption.isEmpty ? post.data.string("title") : post.caption
        return Button { selected = post } label: {
            HStack(spacing: 12) {
                if !post.photos.isEmpty && !textSize.isAccessibilitySize {
                    thumbnail(post).frame(width: 68, height: 68)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: text.isEmpty ? "Photo post" : text)
                        .font(.body).lineLimit(textSize.isAccessibilitySize ? nil : 3)
                    let date = post.data.dateLabel("createTime")
                    if !date.isEmpty { Text(date).font(.caption).foregroundStyle(KakaTheme.muted) }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                KakaGlyph("next", size: 15).foregroundStyle(KakaTheme.muted)
            }
            .padding(.vertical, 12)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaPressStyle())
    }
}

private struct MomentDestination: Identifiable {
    let post: Moment
    var startComment = false
    var id: Int64 { post.id }
}

@MainActor
struct VavaMoments: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize
    @StateObject private var timeline = MomentTimeline()
    @State private var selected: MomentDestination?
    @State private var profile: MomentAuthor?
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
        VStack(spacing: 0) {
            toolbar
            ScrollView {
                LazyVStack(spacing: 14) {
                    if configFailed {
                        Button("Retry posting options") { Task { await loadConfig() } }
                            .buttonStyle(KakaPressStyle()).foregroundStyle(KakaTheme.accent)
                            .frame(minHeight: 44)
                    }
                    ForEach(timeline.posts) { post in
                        postCard(post)
                    }
                    footer.padding(.horizontal, 16).padding(.vertical, 12)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
            }
            .id(timeline.filter)
            .refreshable {
                await timeline.load(store)
                await loadConfig()
            }
        }
        .frame(maxWidth: 620)
        .frame(maxWidth: .infinity)
        .background(KakaTheme.base.ignoresSafeArea(.container))
        .foregroundStyle(KakaTheme.ink)
        .task(id: timeline.filter) {
            timeline.applyBlocks(store.blockedMemberIDs)
            // A full-screen thread can temporarily remove the feed from the view hierarchy.
            if timeline.posts.isEmpty { await timeline.load(store) }
        }
        .onChange(of: store.blockedMemberIDs) { ids in
            timeline.applyBlocks(ids)
        }
        .task(id: visible) {
            guard visible else { return }
            await loadConfig()
            await store.refreshBlockedMembers()
        }
        .fullScreenCover(isPresented: $composing) {
            MomentComposer(draft: $draft, allowsPosting: config?.publishEnabled == true,
                           allowsImages: config?.imageUploadEnabled == true) {
                composing = false
                store.notify("Moment posted.")
                if timeline.filter == .mine { Task { await timeline.load(store) } }
                else { timeline.select(.mine) }
            }
        }
        .fullScreenCover(item: $selected) { destination in
            MomentThread(original: destination.post, timeline: timeline, startComment: destination.startComment)
        }
        .fullScreenCover(item: $profile) { author in
            VavaMemberDetail(member: author.member) {
                guard let viewer = store.session?.userID, !store.blockedMemberIDs.contains(author.id) else { return }
                let filter = MomentFilter.author(author.id, author.member.name, isHost: author.isHost)
                timeline.select(author.id == viewer ? .mine : filter)
            }
        }
    }

    private var toolbar: some View {
        let browsing = MomentFilter.tabs.contains(timeline.filter)
        return VStack(spacing: 0) {
            HStack(spacing: 8) {
                if !browsing {
                    KakaBackButton { timeline.back() }.accessibilityLabel("Back to moments")
                }
                Text(browsing ? "Moments" : timeline.filter.title)
                    .font(.system(.title2, design: .rounded).bold())
                    .tracking(-0.5)
                    .lineLimit(2)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                if browsing {
                    Button { timeline.select(.mine) } label: {
                        HStack(spacing: 6) {
                            KakaGlyph("profile", size: 19)
                            if typeSize <= .xLarge {
                                Text("My posts").font(.subheadline.weight(.semibold))
                            }
                        }
                        .foregroundStyle(KakaTheme.accent)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(KakaPressStyle())
                    .accessibilityLabel("My posts")
                }
                postingOptions
            }
            if browsing {
                VavaCategoryBar(items: MomentFilter.tabs, selected: timeline.filter,
                                title: { $0.title }, select: timeline.select)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 4)
        .background(KakaTheme.surface.ignoresSafeArea(.container, edges: .top))
    }

    @ViewBuilder
    private var postingOptions: some View {
        Group {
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
                        .background { VavaPrimarySurface(shape: Circle()) }
                }
                .buttonStyle(KakaPressStyle())
                .accessibilityLabel(draft.isEmpty ? "New post" : "Continue draft")
            }
        }
    }

    private func postCard(_ post: Moment) -> some View {
        let photos = post.photos
        return VStack(alignment: .leading, spacing: 10) {
            MomentHeader(post: post) { profile = $0 }
                .padding(.horizontal, 14)
            if post.hasText || !photos.isEmpty {
                Button { selected = MomentDestination(post: post) } label: {
                    VStack(alignment: .leading, spacing: 12) {
                        if !photos.isEmpty {
                            MomentPreview(urls: photos).padding(.horizontal, 10)
                        }
                        if post.hasText {
                            MomentText(post: post, expanded: false)
                                .padding(.horizontal, 16)
                                .padding(.vertical, photos.isEmpty ? 5 : 0)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(KakaPressStyle())
                .accessibilityLabel([post.data.string("title"), post.caption,
                                     photos.isEmpty ? "" : (photos.count == 1 ? "1 photo" : "\(photos.count) photos")]
                    .filter { !$0.isEmpty }.joined(separator: ", "))
                .accessibilityHint("Opens the full post")
            }
            if let roomID = post.liveID, roomID > 0 {
                roomButton(id: roomID, voice: false).padding(.horizontal, 12)
            } else if let roomID = post.partyID, roomID > 0 {
                roomButton(id: roomID, voice: true).padding(.horizontal, 12)
            }
            if post.isOfficial {
                MomentReadOnly(title: "View post") { selected = MomentDestination(post: post) }
                    .padding(.horizontal, 16)
            } else {
                MomentActions(post: post, timeline: timeline) {
                    selected = MomentDestination(post: post, startComment: true)
                }
                .padding(.horizontal, 12)
            }
        }
        .padding(.top, 12).padding(.bottom, 5)
        .background {
            // Fill the gaps without putting a tap gesture around the other controls.
            Button { selected = MomentDestination(post: post) } label: {
                KakaTheme.surface.contentShape(Rectangle())
            }
            .buttonStyle(KakaPressStyle())
            .accessibilityHidden(true)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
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
            guard visible, timeline.filter == filter, !store.hasOpenSheet, !composing, selected == nil, profile == nil,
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
            if timeline.posts.isEmpty {
                VStack(spacing: 12) {
                    KakaGlyph("photo", size: 34)
                        .foregroundStyle(KakaTheme.accent)
                        .accessibilityHidden(true)
                    Text("No recent matches")
                        .font(.title3.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("Look through older posts or return to the feed.")
                        .font(.subheadline)
                        .foregroundStyle(KakaTheme.muted)
                        .frame(maxWidth: 240)
                    KakaStudioButton(title: "Check older posts", emphasis: true) {
                        Task { await timeline.load(store, next: true) }
                    }
                    Button { timeline.select(.feed) } label: {
                        Text("Back to feed")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(KakaTheme.accent)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(KakaPressStyle())
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
                .padding(.vertical, 48)
                .frame(maxWidth: .infinity)
            } else {
                KakaStudioButton(title: "More posts") { Task { await timeline.load(store, next: true) } }
            }
        } else if timeline.posts.isEmpty {
            VStack(spacing: 14) {
                Text(emptyTitle).font(.title3.bold())
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                if [.mine, .feed, .members].contains(timeline.filter) && config?.publishEnabled == true {
                    Text("Share a photo, a thought or a few lines from your latest verse.")
                        .multilineTextAlignment(.center).foregroundStyle(KakaTheme.muted)
                    KakaStudioButton(title: draft.isEmpty ? "New post" : "Continue draft",
                                     icon: "line-pencil.png", emphasis: true) { composing = true }
                } else if timeline.filter != .feed {
                    Button { timeline.select(.feed) } label: {
                        Text("Back to feed")
                            .font(.headline)
                            .foregroundStyle(KakaTheme.accent)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(KakaPressStyle())
                }
            }
            .padding(.vertical, 44)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity)
        }
    }

    private var emptyTitle: String {
        switch timeline.filter {
        case .mine: return "You haven’t posted yet"
        case .photos: return "No photos yet"
        case .members: return "No member posts yet"
        default: return "No posts yet"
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

private struct MomentAuthorLink<Label: View>: View {
    @EnvironmentObject private var store: KakaNativeStore
    let fields: KakaMemberFields
    let open: (MomentAuthor) -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        if let author = MomentAuthor(fields), store.session != nil, !store.blockedMemberIDs.contains(author.id) {
            Button {
                guard !store.blockedMemberIDs.contains(author.id) else { return }
                open(author)
            } label: {
                label().frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(KakaPressStyle())
            .accessibilityHint("Opens this person’s profile")
        } else {
            label()
        }
    }
}

private extension Dictionary where Key == String, Value == Any {
    var momentDate: String {
        guard let ms = number("createTime"), ms > 0 else { return string("createTime") }
        let date = Date(timeIntervalSince1970: Double(ms) / 1000)
        if Calendar.current.isDateInToday(date) { return date.formatted(date: .omitted, time: .shortened) }
        if Calendar.current.isDate(date, equalTo: Date(), toGranularity: .year) {
            return date.formatted(.dateTime.month(.abbreviated).day())
        }
        return date.formatted(date: .abbreviated, time: .omitted)
    }
}

private struct MomentHeader: View {
    let post: Moment
    var navigation = false
    let onAuthor: (MomentAuthor) -> Void

    private var metadata: String {
        var labels: [String] = []
        if post.isOfficial { labels.append(post.data.number("userType") == 2 ? "Host post" : "Official post") }
        if post.data.flag("top") || post.data.flag("officalTop") { labels.append("Pinned") }
        if post.data.flag("isNewOffical") { labels.append("New") }
        labels.append(post.data.momentDate)
        return labels.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 6) {
            MomentAuthorLink(fields: post.data, open: onAuthor) {
                HStack(spacing: 10) {
                    KakaPortrait(url: post.data.picture("icon"), size: navigation ? 38 : 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: post.name).font(.headline).lineLimit(2)
                        if !metadata.isEmpty {
                            Text(metadata).font(.caption.weight(.medium)).foregroundStyle(KakaTheme.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VavaSafetyButton(userID: post.author, name: post.name, context: "Post #\(post.id)",
                             subject: "post", portrait: post.data.picture("icon"),
                             preview: post.caption.isEmpty ? post.data.string("title") : post.caption,
                             placement: navigation ? .toolbar : .inline)
        }
    }
}

private struct MomentText: View {
    let post: Moment
    let expanded: Bool

    var body: some View {
        let title = post.data.string("title")
        let prominent = post.photos.isEmpty && post.caption.count < 100
        VStack(alignment: .leading, spacing: 6) {
            if !title.isEmpty {
                Text(verbatim: title).font(.title3.bold()).lineLimit(expanded ? nil : 2)
            }
            if !post.caption.isEmpty && post.caption != title {
                Text(verbatim: post.caption)
                    .font(prominent ? .title2.weight(.semibold) : (expanded ? .body : .callout))
                    .lineSpacing(2)
                    .lineLimit(expanded ? nil : 3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

private struct MomentReadOnly: View {
    let title: String
    let open: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text("Read only").font(.caption.weight(.medium)).foregroundStyle(KakaTheme.muted)
            Spacer(minLength: 0)
            Button(action: open) {
                HStack(spacing: 6) {
                    Text(title).font(.subheadline.weight(.semibold))
                    KakaGlyph("next", size: 13)
                }
                .foregroundStyle(KakaTheme.accent)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(KakaPressStyle())
        }
    }
}

@MainActor
private struct MomentActions: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let post: Moment
    @ObservedObject var timeline: MomentTimeline
    let comment: () -> Void

    var body: some View {
        let pending = timeline.pendingLikes.contains(post.id)
        VStack(alignment: .leading, spacing: 6) {
            KakaRoomActionGroup {
                Button { Task { await timeline.like(post, in: store) } } label: {
                    label(post.liked ? "Liked" : "Like", icon: post.liked ? "check" : "follow",
                          count: post.likeCount, active: post.liked, pending: pending)
                }
                .accessibilityLabel(pending ? "Updating like" : (post.liked ? "Unlike" : "Like"))
                .accessibilityValue(post.likeCount == 1 ? "1 like" : "\(post.likeCount) likes")
                .accessibilityAddTraits(post.liked ? .isSelected : [])
                .disabled(pending)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: post.liked)
                Button(action: comment) {
                    label("Comment", icon: "chat", count: post.commentCount)
                }
                .accessibilityLabel("Add a comment")
                .accessibilityValue(post.commentCount == 1 ? "1 comment" : "\(post.commentCount) comments")
            }
            .buttonStyle(KakaPressStyle())
            .frame(maxWidth: .infinity, alignment: .leading)
            if let message = timeline.likeErrors[post.id] {
                Text(message).font(.footnote).foregroundStyle(KakaTheme.liveAccent)
            }
        }
    }

    private func label(_ title: String, icon: String, count: Int64, active: Bool = false,
                       pending: Bool = false) -> some View {
        let tint = active ? KakaTheme.liveAccent : KakaTheme.ink
        return HStack(spacing: 6) {
            KakaGlyph(icon, size: 19)
                .foregroundStyle(icon == "chat" && count > 0 ? KakaTheme.accent : tint)
                .id(icon)
                .transition(reduceMotion ? .identity : .scale(scale: 0.72).combined(with: .opacity))
            Text(title).font(.subheadline.weight(.semibold))
            if count > 0 {
                Text(count.formatted(.number.notation(.compactName)))
                    .font(.footnote.weight(.semibold).monospacedDigit())
            }
        }
        .opacity(pending ? 0 : 1)
        .overlay {
            if pending {
                Text("Saving…").font(.footnote.weight(.semibold)).lineLimit(1)
            }
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(tint.opacity(active ? 0.09 : 0), in: Capsule())
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
    }
}

// Keep the footprint stable as relay requests finish. Only the thread opens the full album.
private struct MomentPreview: View {
    let urls: [URL]

    var body: some View {
        KakaTheme.base.aspectRatio(urls.count == 1 ? 1 : 1.45, contentMode: .fit)
            .overlay {
                GeometryReader { bounds in
                    let gap: CGFloat = 3
                    let width = max(0, bounds.size.width - gap)
                    HStack(spacing: gap) {
                        if let first = urls.first { photo(first) }
                        if urls.count > 1 {
                            VStack(spacing: gap) {
                                photo(urls[1])
                                if urls.count > 2 {
                                    photo(urls[2])
                                        .overlay {
                                            if urls.count > 3 {
                                                Color.black.opacity(0.48)
                                                Text("+\(urls.count - 3)")
                                                    .font(.headline.monospacedDigit())
                                                    .foregroundStyle(.white)
                                                    .lineLimit(1)
                                                    .minimumScaleFactor(0.6)
                                            }
                                        }
                                }
                            }
                            .frame(width: width * (urls.count == 2 ? 0.5 : 0.36))
                        }
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
    }

    private func photo(_ url: URL) -> some View {
        GeometryReader { bounds in
            KakaNativeImage(asset: "line-photo.png", remote: url)
                .scaledToFill()
                .frame(width: bounds.size.width, height: bounds.size.height)
                .clipped()
        }
    }
}

private struct MomentGallery: View {
    let urls: [URL]
    let open: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { open(0) } label: {
                KakaRelayImage(url: urls.first) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFit()
                    } else {
                        KakaTheme.base.aspectRatio(1, contentMode: .fit)
                            .overlay {
                                if phase.error != nil {
                                    Text("Tap to view photo").font(.subheadline).foregroundStyle(KakaTheme.muted)
                                } else {
                                    KakaRhythmProgress(title: "Loading photo")
                                }
                            }
                    }
                }
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(KakaPressStyle())
            .accessibilityLabel("View photo 1 of \(urls.count)")
            if urls.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 8) {
                        ForEach(urls.indices.dropFirst(), id: \.self) { index in
                            Button { open(index) } label: {
                                KakaNativeImage(asset: "line-photo.png", remote: urls[index])
                                    .scaledToFill().frame(width: 88, height: 88)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(KakaPressStyle())
                            .accessibilityLabel("View photo \(index + 1) of \(urls.count)")
                        }
                    }
                }
                .frame(height: 88)
            }
        }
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
    @State private var recommendation: KakaStudioWalletView.Recommendation?
    @State private var showingWallet = false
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
                if recommendation != nil {
                    KakaStudioButton(title: "View diamond packs", icon: "line-wallet.png") {
                        focused = false
                        showingWallet = true
                    }
                }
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
                            recommendation = nil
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
        .fullScreenCover(isPresented: $showingWallet, onDismiss: {
            recommendation = nil
            feedback = "Your draft is saved here. Post again when you’re ready."
        }) {
            KakaStudioWalletView(recommendation: recommendation)
        }
        .fullScreenCover(isPresented: $choosingVerse) {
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
        recommendation = nil
        feedback = ""
        defer { working = "" }
        let photos = draft.photos
        do {
            let result = try await store.withAPI {
                try await $0.momentsCreate(textContent: draft.trimmed, imgUrls: photos.isEmpty ? nil : photos,
                                           displayRange: draft.audience.rawValue)
            }
            guard store.session?.token == token else { return }
            if result.published == true {
                draft = MomentDraft()
                published()
            } else if let level = result.targetLevel, level > 0 {
                feedback = "Posting unlocks at level \(level). Your draft is still here."
                if let id = result.recommendBatchNo, !id.isEmpty, let diamonds = result.recommendDiamondNum,
                   diamonds > 0, (result.currentLevel ?? 0) < level {
                    recommendation = .init(id: id, diamonds: diamonds)
                }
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
    var author: Int64? { KakaRoomFields.id(data, keys: ["userId"]) }
    var name: String { data.string("nickname").isEmpty ? "Vava member" : data.string("nickname") }
    var replies: [MomentComment] {
        var seen = Set<Int64>()
        return (data["subComments"] as? [KakaMemberFields] ?? []).compactMap(MomentComment.init)
            .filter { reply in
                let parent = reply.data.number("parentCommentId") ?? 0
                return (parent == 0 || parent == id) && reply.id != id && seen.insert(reply.id).inserted
            }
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
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.verticalSizeClass) private var verticalSize
    let original: Moment
    @ObservedObject var timeline: MomentTimeline
    var startComment = false
    @State private var detail: Moment?
    @State private var profile: MomentAuthor?
    @State private var album: KakaPhotoAlbum?
    @State private var pages: [[MomentComment]] = []
    @State private var more = false
    @State private var text = ""
    @State private var replyingTo: MomentComment?
    @FocusState private var focused: Bool
    @State private var didStartComment = false
    @State private var error = ""
    @State private var failedLoad = CommentLoad.initial
    @State private var writeError = ""
    @State private var loading = false
    @State private var writing = false
    @State private var confirming = false
    @State private var sharing = false
    private let size = 20

    private var busy: Bool { loading || writing }
    private var post: Moment { timeline.posts.first { $0.id == original.id } ?? detail ?? original }
    private var allowsComments: Bool { !original.isOfficial && !post.isOfficial }
    private var content: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canSend: Bool {
        !content.isEmpty && content.utf16.count <= 900 && !busy && allowsComments && detail != nil
            && !store.blockedMemberIDs.contains(post.author ?? 0)
            && !store.blockedMemberIDs.contains(replyingTo?.author ?? 0)
    }

    var body: some View {
        VavaSheetFrame(scrolls: false, maxWidth: 620, spacing: 0) {
            EmptyView()
        } content: {
            // Keep the composer and scroll view inside the same usable pane on either display.
            ScrollViewReader { reader in
                GeometryReader { viewport in
                    let pin = viewport.size.height >= 400 && textSize < .xxLarge
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 0, pinnedViews: pin ? [.sectionHeaders] : []) {
                            Section {
                                threadContent
                            } header: {
                                navigation
                            }
                        }
                    }
                }
                .padding(.horizontal, -8)
                .onChange(of: focused) { active in
                    if active { reader.scrollTo(replyingTo?.id ?? 0, anchor: .center) }
                }
                .onChange(of: replyingTo?.id) { id in
                    if let id, focused { reader.scrollTo(id, anchor: .center) }
                }
            }
            if allowsComments && detail != nil && !confirming { commentField.layoutPriority(1) }
        }
        .disabled(writing)
        .interactiveDismissDisabled(writing)
        .accessibilityAction(.escape) { if !writing { dismiss() } }
        .task {
            if detail == nil || (allowsComments && pages.isEmpty) { await reload(failedLoad) }
        }
        .onChange(of: store.blockedMemberIDs) { _ in
            if profile == nil, album == nil { checkAuthors() }
        }
        .fullScreenCover(item: $profile, onDismiss: checkAuthors) { author in
            VavaMemberDetail(member: author.member)
        }
        .fullScreenCover(item: $album, onDismiss: checkAuthors) { KakaPhotoViewer(album: $0) }
        .sheet(isPresented: $sharing) { KakaRoomSharing(text: post.caption) }
    }

    private var threadContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            article
            if let owner = detail?.author, owner == store.session?.userID,
               !post.caption.isEmpty || KakaServiceBridge.supports(.momentsDelete) {
                ownerTools.disabled(busy)
            }
            if allowsComments && detail != nil { discussion }
            if loading {
                KakaRhythmProgress(title: detail == nil ? "Loading post" : "Loading comments")
                    .frame(maxWidth: .infinity)
            }
            if !error.isEmpty {
                Text(error).font(.subheadline).foregroundStyle(KakaTheme.liveAccent)
                KakaStudioButton(title: "Try again") { Task { await reload(failedLoad) } }
                    .disabled(busy)
            }
        }
        .padding(.horizontal, 8).padding(.bottom, 20)
    }

    private var navigation: some View {
        HStack(spacing: 10) {
            Button { dismiss() } label: {
                KakaGlyph("next", size: 17).rotationEffect(.degrees(180))
                    .frame(width: 44, height: 44)
                    .kakaGlass(Circle(), interactive: true)
            }
            .buttonStyle(KakaPressStyle())
            .accessibilityLabel("Back")
            MomentHeader(post: post, navigation: true, onAuthor: openProfile)
        }
        .padding(.vertical, 8).padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .background(KakaTheme.base)
    }

    private var article: some View {
        let photos = post.photos
        return VStack(alignment: .leading, spacing: 14) {
            if !photos.isEmpty {
                MomentGallery(urls: photos) { index in
                    focused = false
                    album = KakaPhotoAlbum(images: photos, start: index, author: post.author,
                                           name: post.name, postID: post.id)
                }
                .padding(.horizontal, 6)
            }
            if post.hasText {
                MomentText(post: post, expanded: true)
                    .textSelection(.enabled)
                    .padding(.horizontal, 16)
                    .padding(.top, photos.isEmpty ? 12 : 0)
            }
            if allowsComments {
                MomentActions(post: post, timeline: timeline) {
                    replyingTo = nil
                    focused = true
                }
                .disabled(detail == nil || confirming)
                .padding(.horizontal, 12)
            } else if let author = MomentAuthor(post.data), author.id != store.session?.userID {
                MomentReadOnly(title: "View profile") { openProfile(author) }
                    .padding(.horizontal, 16)
            } else {
                Text("Read only").font(.footnote).foregroundStyle(KakaTheme.muted)
                    .padding(.horizontal, 16)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 6).padding(.bottom, 4)
        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .padding(.horizontal, -8)
    }

    private func openProfile(_ author: MomentAuthor) {
        focused = false
        profile = author
    }

    private func checkAuthors() {
        if let author = replyingTo?.author, store.blockedMemberIDs.contains(author) { replyingTo = nil }
        if let author = post.author, store.blockedMemberIDs.contains(author) { dismiss() }
    }

    @ViewBuilder private var ownerTools: some View {
        if confirming {
            Text("Delete this post and all its comments?").font(.headline)
            if !writeError.isEmpty { Text(writeError).foregroundStyle(KakaTheme.liveAccent) }
            KakaRoomActionGroup {
                KakaStudioButton(title: "Keep post") { confirming = false; writeError = "" }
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
                if KakaServiceBridge.supports(.momentsDelete) {
                    KakaStudioButton(title: "Delete", icon: "line-trash.png") {
                        focused = false
                        writeError = ""
                        confirming = true
                    }
                }
            }
        }
    }

    private var visibleComments: [MomentComment] {
        var seen = Set<Int64>()
        return pages.joined().filter {
            seen.insert($0.id).inserted && !store.blockedMemberIDs.contains($0.author ?? 0)
        }
    }

    @ViewBuilder private var discussion: some View {
        let comments = visibleComments
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Comments").font(.title3.bold()).accessibilityAddTraits(.isHeader)
                if post.commentCount > 0 {
                    Text(post.commentCount.formatted())
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(KakaTheme.muted)
                }
            }
            .id(Int64(0))
            if comments.isEmpty && !busy && error.isEmpty {
                Text(post.commentCount == 0 && !more ? "Be the first to comment." : "No visible comments here.")
                    .font(.subheadline).foregroundStyle(KakaTheme.muted)
            }
            LazyVStack(alignment: .leading, spacing: 12) {
                ForEach(comments) { comment in
                    VStack(alignment: .leading, spacing: 6) {
                        commentRow(comment, topLevel: true)
                            .id(comment.id)
                        ForEach(comment.replies) { reply in
                            if !store.blockedMemberIDs.contains(reply.author ?? 0) {
                                commentRow(reply, topLevel: false)
                                    .padding(.horizontal, 10).padding(.bottom, 10)
                                    .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                                    .padding(.leading, textSize.isAccessibilitySize ? 8 : 42)
                            }
                        }
                    }
                    if comment.id != comments.last?.id {
                        KakaTheme.line.frame(height: 0.5)
                    }
                }
            }
        }
        if more && error.isEmpty {
            KakaStudioButton(title: "More comments") {
                Task { await reload(.page(pages.count + 1)) }
            }.disabled(busy)
        }
    }

    private func commentRow(_ comment: MomentComment, topLevel: Bool) -> some View {
        let portrait = comment.data.picture("icon")
        let side: CGFloat = topLevel ? 34 : 28
        let body = comment.data.string("commentContent")
        return VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                MomentAuthorLink(fields: comment.data, open: openProfile) {
                    HStack(spacing: 8) {
                        KakaPortrait(url: portrait, size: side)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(verbatim: comment.name).font(.subheadline.bold()).lineLimit(2)
                            if !comment.data.momentDate.isEmpty {
                                Text(comment.data.momentDate).font(.caption).foregroundStyle(KakaTheme.muted)
                            }
                        }
                        .multilineTextAlignment(.leading)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VavaSafetyButton(userID: comment.author, name: comment.name,
                                 context: "Post #\(post.id), comment #\(comment.id)",
                                 subject: topLevel ? "comment" : "reply", portrait: portrait,
                                 preview: body, placement: .inline)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: body)
                    .font(topLevel ? .body : .subheadline)
                    .lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                if topLevel {
                    Button {
                        replyingTo = comment
                        writeError = ""
                        focused = true
                    } label: {
                        Text("Reply").font(.subheadline.weight(.semibold))
                            .foregroundStyle(KakaTheme.accent)
                            .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(KakaPressStyle())
                    .accessibilityLabel("Reply to \(comment.name)")
                    .disabled(confirming)
                }
            }
            .padding(.leading, textSize.isAccessibilitySize ? 0 : side + 8)
        }
    }

    private var commentField: some View {
        let prompt = replyingTo == nil ? "Add a comment" : "Write a reply"
        let compact = verticalSize == .compact || textSize.isAccessibilitySize
        return VStack(alignment: .leading, spacing: 4) {
            if let replyingTo {
                HStack {
                    Text("Replying to \(replyingTo.name)")
                        .font(.subheadline.weight(.medium)).foregroundStyle(KakaTheme.accent).lineLimit(1)
                    Spacer(minLength: 0)
                    KakaStageIconButton(title: "Cancel reply", artwork: "line-close.png") {
                        self.replyingTo = nil
                        writeError = ""
                    }
                }
            }
            if content.utf16.count > 900 {
                Text("Comments can be up to 900 characters.").font(.caption).foregroundStyle(KakaTheme.liveAccent)
            } else if !writeError.isEmpty {
                Text(writeError).font(.footnote).foregroundStyle(KakaTheme.liveAccent)
            }
            HStack(alignment: .bottom, spacing: 8) {
                if focused {
                    KakaStageIconButton(title: "Hide keyboard", artwork: "line-minimize.png") {
                        focused = false
                    }
                }
                Group {
                    if #available(iOS 16, *) {
                        TextField(prompt, text: $text, axis: .vertical)
                            .lineLimit(1...(compact ? 2 : 4))
                    } else {
                        TextField(prompt, text: $text)
                    }
                }
                .focused($focused)
                .tint(KakaTheme.accent)
                .padding(.horizontal, 16).padding(.vertical, 11)
                .frame(minHeight: 46)
                .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 23, style: .continuous))
                .onChange(of: text) { _ in writeError = "" }
                KakaStageIconButton(title: replyingTo == nil ? "Post comment" : "Post reply",
                                    artwork: "line-send.png", accent: canSend ? .white : KakaTheme.muted) {
                    Task { await send() }
                }
                .background(canSend ? KakaTheme.accent : KakaTheme.control, in: Circle())
                .disabled(!canSend)
                .padding(.vertical, 1)
            }
        }
        .padding(.top, compact ? 4 : 8)
        .frame(maxWidth: .infinity)
        .background(KakaTheme.base)
        .task {
            guard startComment, !didStartComment else { return }
            await Task.yield()
            guard !Task.isCancelled else { return }
            didStartComment = true
            focused = true
        }
    }

    private enum CommentLoad {
        case initial
        case page(Int)
        case sent(parentPage: Int?)

        var target: Int {
            switch self {
            case .initial: return 1
            case .page(let number): return number
            case .sent(let parentPage): return parentPage ?? 1
            }
        }
    }

    private func loadPost() async throws {
        let prior = post
        var updated = prior
        if KakaServiceBridge.supports(.momentsDetail) {
            let result = try await store.withAPI { try await $0.momentsDetail(id: original.id) }
            guard let fields = result.raw as? KakaMemberFields, let fresh = Moment(fields),
                  fresh.id == original.id else { throw KakaAccountStore.Failure.rejected }
            updated = fresh
            if post.liked != prior.liked {
                updated.data["likeFlag"] = post.liked ? 1 : 0
                updated.data["likeNum"] = post.likeCount
            }
        }
        if let author = original.author {
            guard updated.author == nil || updated.author == author else { throw KakaAccountStore.Failure.rejected }
            updated.data["userId"] = author
        }
        if original.isOfficial || prior.isOfficial || post.isOfficial { updated.data["appId"] = "0" }
        detail = updated
        timeline.changed(original, to: updated)
    }

    private func reload(_ request: CommentLoad) async {
        guard !busy else { return }
        if case .page(let number) = request {
            guard more, number == pages.count + 1 else { return }
        }
        loading = true
        error = ""
        failedLoad = request
        defer { loading = false }
        do {
            switch request {
            case .page: break
            case .initial, .sent: try await loadPost()
            }
            if let author = post.author, store.blockedMemberIDs.contains(author) {
                timeline.changed(original, to: nil)
                dismiss()
                return
            }
            guard allowsComments else { return }
            let target = request.target
            let result = try await store.withAPI {
                try await $0.momentsGetComments(friendsCircleId: original.id, currentPage: target, pageSize: size)
            }
            guard let rows = result.rows else { throw KakaAccountStore.Failure.rejected }
            let entries = rows.compactMap { $0.raw as? KakaMemberFields }.compactMap(MomentComment.init)
                .filter { ($0.data.number("parentCommentId") ?? 0) <= 0 }
            // The service's total is per page. Only the feed supplies the post-wide count.
            let full = rows.count == size
            switch request {
            case .initial, .sent(parentPage: nil):
                pages = [entries]
                more = full
            case .page:
                let existing = Set(pages.joined().map(\.id))
                more = full && entries.contains { !existing.contains($0.id) }
                pages.append(entries)
            case .sent:
                // Replies are nested under the parent. Keep other loaded pages and the scroll position.
                if pages.indices.contains(target - 1) {
                    pages[target - 1] = entries
                    if target == pages.count { more = full }
                }
            }
        } catch {
            guard !Task.isCancelled else { return }
            if case .sent = request {
                self.error = "Sent. Couldn’t refresh comments."
            } else {
                self.error = store.message(error)
            }
        }
    }

    private func send() async {
        guard canSend else { return }
        let parent = replyingTo?.id
        let parentPage = parent.flatMap { id in
            pages.firstIndex { page in page.contains { $0.id == id } }.map { $0 + 1 }
        }
        guard parent == nil || parentPage != nil else {
            writeError = "This comment is no longer available."
            return
        }
        let message = content
        writing = true
        writeError = ""
        do {
            let response = try await store.withAPI {
                try await $0.momentsComment(friendsCircleId: original.id, commentContent: message,
                                            parentCommentId: parent)
            }
            guard response.success == true else { throw KakaAccountStore.Failure.rejected }
            var updated = post
            updated.data["commentNum"] = min(updated.commentCount, Int64.max - 1) + 1
            detail = updated
            timeline.changed(original, to: updated)
            text = ""
            replyingTo = nil
            focused = false
            writing = false
            await reload(.sent(parentPage: parentPage))
        } catch {
            writeError = store.message(error)
            writing = false
        }
    }

    private func delete() async {
        guard confirming, !busy, let owner = detail?.author, owner == store.session?.userID else { return }
        writing = true
        defer { writing = false }
        do {
            let response = try await store.withAPI { try await $0.momentsDelete(id: original.id) }
            guard response.success == true else { throw KakaAccountStore.Failure.rejected }
            timeline.changed(original, to: nil)
            dismiss()
        } catch { writeError = store.message(error) }
    }
}
