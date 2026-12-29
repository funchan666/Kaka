import SwiftUI
import UIKit
import AVFoundation
import Combine
import WebKit
import CoreFoundation
import ImageIO

struct KakaNativeHost: Identifiable, Equatable {
    let id: Int64
    let name: String
    let bio: String
    let portrait: URL?
    let style: String

    static func fields(in source: [String: Any]) -> [String: Any] {
        ["detail", "profile", "user"].lazy.compactMap {
            source[$0] as? [String: Any]
        }.first ?? source
    }

    static func parse(_ source: [String: Any], expectedID: Int64? = nil, party: Bool = false) -> Self? {
        let value = fields(in: source)
        let remoteID = KakaRoomFields.id(value, keys: party ? ["ownerId", "userId"] : ["userId", "id"])
        if let expectedID, let remoteID, expectedID != remoteID { return nil }
        guard let id = remoteID ?? expectedID, id > 0 else { return nil }
        let name = KakaRoomFields.text(value, "nickname", "nickName", "hostName", "ownerName")
        return Self(
            id: id,
            name: name.isEmpty ? "Host" : name,
            bio: KakaRoomFields.text(value, "signature", "liveDescribe", "description"),
            portrait: KakaRoomFields.url(KakaRoomFields.text(value, "icon", "avatar")),
            style: KakaRoomFields.text(value, "rapStyle", "style")
        )
    }
}

struct KakaNativeRoom: Identifiable, Equatable {
    enum Kind: String, Equatable {
        case live, voice

        var title: String { self == .live ? "Live Rooms" : "Voice Rooms" }
        var art: String { self == .live ? "line-live.png" : "line-voice.png" }
        var actionArt: String { self == .live ? "line-play.png" : "line-voice.png" }
    }

    let kind: Kind
    let serverID: Int64
    let title: String
    let cover: URL?
    let host: KakaNativeHost?
    let format: String
    let genre: String
    let bpm: Int?
    let viewers: Int?
    let topic: String
    let description: String
    let exercise: String
    let style: String
    let directoryLocale: String?
    let listedInDuel: Bool
    let voiceHeat: Int64?
    let audiencePortraits: [URL]
    let voiceLanguage: String
    let voiceRegion: String
    let locked: Bool
    let needsPassword: Bool
    let channel: String
    private(set) var awaitingVoiceDetails = false

    var id: String { kind == .voice ? "party-\(serverID)" : String(serverID) }

    static func voiceInvitation(roomID: Int64) -> Self? {
        guard var room = parse(["roomId": roomID, "roomName": "Voice room"], kind: .voice) else { return nil }
        room.awaitingVoiceDetails = true
        return room
    }

    // Party supplies a preview, not the full audience or the number of people on mic.
    private static func audiencePreview(_ row: [String: Any]) -> [URL] {
        guard let users = row["onlineUserList"] as? [Any] else { return [] }
        var ids = Set<Int64>()
        var photos: [URL] = []
        for user in users {
            guard let fields = user as? [String: Any],
                  let id = KakaRoomFields.id(fields, keys: ["userId"]),
                  let photo = KakaRoomFields.url(KakaRoomFields.text(fields, "avatar")),
                  !photos.contains(photo), ids.insert(id).inserted else { continue }
            photos.append(photo)
            if photos.count == 3 { break }
        }
        return photos
    }

    static func parse(_ value: [String: Any], kind: Kind) -> Self? {
        let party = kind == .voice
        guard let id = KakaRoomFields.id(value, keys: party ? ["id", "roomId"] : ["roomId", "id"]),
              party || KakaRemoteClient.userID(value["liveRoomState"]) != 1,
              !party || ![0, 2].contains(KakaRemoteClient.userID(value["roomStatus"]) ?? 1) else { return nil }
        var hostData: [String: Any]
        if party {
            hostData = value
            for key in ["owner", "anchor"] {
                if let fields = value[key] as? [String: Any] {
                    hostData.merge(fields) { _, updated in updated }
                }
            }
            hostData.removeValue(forKey: "id")
        } else {
            if let anchor = (value["anchor"] as? [String: Any]) ?? (value["anchorInfo"] as? [String: Any]) {
                hostData = anchor
            } else {
                hostData = value
                // A flat room row's id can be the room itself, never infer a moderation target from it.
                hostData.removeValue(forKey: "id")
            }
        }
        let host = KakaNativeHost.parse(hostData,
                                        expectedID: KakaRoomFields.id(value, keys: [party ? "ownerId" : "userId"]),
                                        party: party)
        let label = party ? KakaRoomFields.text(value, "roomName") : KakaRoomFields.text(value, "liveName", "roomName")
        let title = label.isEmpty ? (host?.name ?? "Room \(id)") : label
        let cover = party ? KakaRoomFields.text(value, "roomAvatar", "bigImgUrl") : KakaRoomFields.text(value, "backgroundImgUrl", "roomCover")
        let rawBPM = Int(KakaRoomFields.text(value, "bpm"))
        let viewers = Int(KakaRoomFields.text(value, "joinNum", "onlineNum", "onlineCount", "memberCount"))
        let topic = KakaRoomFields.text(value, "topic")
        let type = value["roomTypeConfig"] as? KakaMemberFields
        let format = party && type?.number("status") == 0 ? "" : KakaRoomFields.text(value, party ? "roomType" : "format")
        let style = KakaRoomFields.text(value, "style")
        return Self(
            kind: kind, serverID: id, title: title,
            cover: KakaRoomFields.url(cover) ?? host?.portrait, host: host,
            format: format.isEmpty ? (party ? "Voice room" : "Live") : format,
            genre: KakaRoomFields.text(value, "genre"),
            bpm: rawBPM.flatMap { (60...180).contains($0) ? $0 : nil },
            viewers: viewers.flatMap { $0 >= 0 ? $0 : nil },
            topic: topic.isEmpty ? title : topic,
            description: KakaRoomFields.text(value, "description", "liveDescribe", "roomSubtitle", "greetingMessage", "announcement"),
            exercise: KakaRoomFields.text(value, "exercise"),
            style: style.isEmpty ? "freestyle" : style,
            directoryLocale: KakaRoomFields.directoryLocale(value, party: party),
            listedInDuel: !party && (KakaRemoteClient.userID(value["pkStatus"]) ?? 0) > 0,
            voiceHeat: party ? KakaRemoteClient.userID(value["heatValue"]) : nil,
            audiencePortraits: party ? audiencePreview(value) : [],
            voiceLanguage: party ? KakaRoomFields.text(value, "roomLanguage", "languageCode") : "",
            voiceRegion: party ? KakaRoomFields.text(value, "region") : "",
            locked: party && (KakaRemoteClient.userID(value["roomStatus"]) == 3 ||
                ["lockRoomFlag", "lockFlag", "needPassword", "isLock", "locked"].contains { KakaRoomFields.flag(value[$0]) }),
            needsPassword: party && KakaVoiceManagementContext.flag(value, "needPassword") == true,
            channel: KakaRoomFields.text(value, "agoraChannelId", "channelId")
        )
    }
}

enum KakaRoomFields {
    static func directoryLocale(_ fields: [String: Any], party: Bool) -> String? {
        if party {
            let code = text(fields, "roomLanguage", "languageCode").lowercased()
            let language = code.split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map(String.init) ?? ""
            guard (2...3).contains(language.count), language.utf8.allSatisfy({ (97...122).contains($0) }),
                  let name = Locale.autoupdatingCurrent.localizedString(forLanguageCode: language), name != language else { return nil }
            return name
        }
        let region = text(fields, "regionCode", "countryCode").uppercased()
        let conformedCode = (region.count == 2 && region.utf8.allSatisfy { (65...90).contains($0) })
            || (region.count == 3 && region.utf8.allSatisfy { (48...57).contains($0) })
        guard conformedCode, let name = Locale.autoupdatingCurrent.localizedString(forRegionCode: region),
              name != region else { return nil }
        return name
    }

    static func text(_ fields: [String: Any], _ keys: String...) -> String {
        for key in keys {
            if let string = fields[key] as? String {
                let value = string.trimmingCharacters(in: .whitespacesAndNewlines)
                if !value.isEmpty { return value }
            }
            if let number = KakaRemoteClient.userID(fields[key]) { return String(number) }
        }
        return ""
    }

    static func id(_ fields: [String: Any], keys: [String]) -> Int64? {
        keys.lazy.compactMap { KakaRemoteClient.userID(fields[$0]) }.first { $0 > 0 }
    }

    static func flag(_ value: Any?) -> Bool {
        if let value = value as? NSNumber { return value.intValue == 1 }
        if let value = value as? String { return ["1", "true"].contains(value.lowercased()) }
        return false
    }

    static func url(_ text: String) -> URL? {
        guard let url = URL(string: text), url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty, url.user == nil, url.password == nil else { return nil }
        return url
    }

    static func rows(_ source: Any, keys: [String]) -> [[String: Any]] {
        if let rows = source as? [[String: Any]] { return rows }
        guard let fields = source as? [String: Any] else { return [] }
        for key in keys {
            if let rows = fields[key] as? [[String: Any]] { return rows }
            if let wrapper = fields[key] as? [String: Any] {
                return rows(wrapper, keys: keys)
            }
        }
        return []
    }
}

@MainActor
struct KakaNativeDirectoryView: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.scenePhase) private var scenePhase
    @ScaledMetric(relativeTo: .title) private var spotlightCaptionHeight: CGFloat = 160
    let kind: KakaNativeRoom.Kind

    private static let scrollSpace = "KakaRoomDirectoryViewport"
    private static let contentTop = "KakaRoomDirectoryTop"

    @State private var filter: RoomFilter
    @State private var category: RoomFilter?
    @State private var voiceLanguage: KakaVoiceDirectoryData.Language?
    @State private var voiceLanguages: [KakaVoiceDirectoryData.Language] = []
    @State private var ownedVoiceRoom: KakaNativeRoom?
    @State private var voiceMetadataRequest = UUID()
    @State private var liveRegions: [LiveRegion] = []
    @State private var liveRegion: LiveRegion?
    @State private var regionSession: UUID?
    @State private var regionRequest = UUID()
    @State private var regionLoadFailed = false
    @State private var searching = false
    @State private var query = ""
    @State private var hostRefresh = UUID()
    @FocusState private var searchFocused: Bool
    @State private var rooms: [KakaNativeRoom] = []
    @State private var activeLoad: RoomLoad?
    @State private var loadFailure: (operation: RoomLoad, message: String)?
    @State private var loadingFollowing = false
    @State private var followingError = ""
    @State private var hasMore = false
    @State private var requiresManualPaging = false
    @State private var page = 0
    @State private var currentFeed: FeedScope?
    @State private var voiceOffset: Int64?
    @State private var voiceSnapshot: String?
    @State private var roomRequest = UUID()
    @State private var selectedSpotlightID: String?
    @State private var campaigns: [KakaDirectoryCampaign] = []
    @State private var campaignSelection: String?
    @State private var openedCampaign: KakaDirectoryCampaign?
    @State private var campaignSession: UUID?
    @State private var campaignRequestID = UUID()
    @State private var showingShortcuts = false
    @State private var showingFreestyle = false
    @State private var showingDirectoryRankings = false
    @State private var showingVoiceCreation = false
    @State private var showingEvents = false
    @State private var findingRoom = false
    @State private var roomToOpenAfterCreation: (room: KakaNativeRoom, session: UUID)?
    @GestureState private var draggingSpotlight = false

    init(kind: KakaNativeRoom.Kind) {
        self.kind = kind
        _filter = State(initialValue: kind == .live ? .onAir : .all)
    }

    private enum RoomLoad: Equatable {
        case refresh, more
    }

    private struct LiveRegion: Identifiable, Equatable {
        let id: Int64
        let name: String
    }

    private struct FeedScope: Equatable {
        let session: UUID?
        let region: Int64?
        let followedLive: Bool
        let voiceOperation: String
        let language: String?
        let query: String
    }

    private var feed: FeedScope {
        let term = kind == .voice && searching ? searchTerm : ""
        let usePersonalList = kind == .voice && term.isEmpty
        let operation: String
        if usePersonalList && filter == .following { operation = "voice.followed" }
        else if usePersonalList && filter == .recent { operation = "voice.recent" }
        else { operation = "listVoiceRooms" }
        return FeedScope(session: store.session?.token, region: liveRegion?.id,
                         followedLive: kind == .live && filter == .following && liveRegion == nil,
                         voiceOperation: operation,
                         language: operation == "listVoiceRooms" && term.isEmpty ? voiceLanguage?.code : nil,
                         query: term)
    }

    private struct PageRequest: Equatable {
        let feed: FeedScope
        let filter: RoomFilter
        let page: Int
    }

    private struct SpotlightRotation: Equatable {
        let roomIDs: [String]
        let selection: String
        let enabled: Bool
    }

    private enum DirectoryPagePreference: PreferenceKey {
        static let defaultValue: PageRequest? = nil

        static func reduce(value: inout PageRequest?, nextValue: () -> PageRequest?) {
            value = nextValue() ?? value
        }
    }

    private var loading: Bool { activeLoad != nil }

    private enum RoomFilter: String, Identifiable {
        case all, onAir, new, following, recent, watched, open, locked, music, chat, freestyle, beatLab, general

        static let liveCategories: [Self] = [.music, .chat, .freestyle, .beatLab, .general]

        var id: Self { self }
        var name: String {
            switch self {
            case .all: return "All rooms"
            case .onAir: return "On air"
            case .new: return "New"
            case .following: return "Following"
            case .recent: return "Recent"
            case .watched: return "Most watched"
            case .open: return "Open rooms"
            case .locked: return "Locked"
            case .music: return "Music"
            case .chat: return "Chat"
            case .freestyle: return "Freestyle"
            case .beatLab: return "Beat lab"
            case .general: return "Other rooms"
            }
        }

        static func liveCategory(_ value: String) -> Self? {
            let key = value.lowercased().split { $0.isWhitespace || $0 == "-" || $0 == "_" }.joined(separator: " ")
            switch key {
            case "music", "singing", "karaoke", "live music": return .music
            case "chat", "chatting", "just chatting", "talk", "talk show": return .chat
            case "freestyle", "cypher", "cipher", "freestyle rap": return .freestyle
            case "beats", "beat lab", "beatlab", "beat making", "beatmaking": return .beatLab
            default: return nil
            }
        }
    }

    private func liveCategory(for room: KakaNativeRoom) -> RoomFilter {
        RoomFilter.liveCategory(room.genre) ?? RoomFilter.liveCategory(room.format) ?? .general
    }

    private var visibleRooms: [KakaNativeRoom] {
        guard currentFeed == feed else { return [] }
        let ownedID = personalVoiceRoom?.id
        return rooms.filter { $0.id != ownedID && !store.isHidden($0.id) && !store.isLiveEnded($0)
            && !store.blockedMemberIDs.contains($0.host?.id ?? 0) }
    }

    private var personalVoiceRoom: KakaNativeRoom? {
        guard kind == .voice, showsDirectorySpotlight, currentFeed == feed, let ownedVoiceRoom,
              !store.isHidden(ownedVoiceRoom.id) else { return nil }
        return ownedVoiceRoom
    }

    private var filters: [RoomFilter] {
        kind == .voice ? [.all, .following, .recent] : [.all, .onAir, .new, .following, .watched]
    }

    private var showsDirectorySpotlight: Bool {
        !searching && category == nil && voiceLanguage == nil && liveRegion == nil && filter == (kind == .live ? .onAir : .all)
    }

    private func spotlight(width: CGFloat) -> [KakaNativeRoom] {
        guard showsDirectorySpotlight else { return [] }
        let visible = visibleRooms
        let firstRow = visible.prefix(roomColumns(width: width).count)
        let firstCovers = Set(firstRow.compactMap(\.cover))
        let ranked = visible.enumerated().filter { !$0.element.locked }.sorted {
            if ($0.element.cover != nil) != ($1.element.cover != nil) { return $0.element.cover != nil }
            let first = $0.element.voiceHeat ?? Int64($0.element.viewers ?? 0)
            let second = $1.element.voiceHeat ?? Int64($1.element.viewers ?? 0)
            return first == second ? $0.offset < $1.offset : first > second
        }.map(\.element)

        // Change the feature selection, never the feed order or the swipe-through lineup.
        var seen = Set<URL>()
        let distinct = ranked.filter { room in
            guard let cover = room.cover else { return false }
            return !firstCovers.contains(cover) && seen.insert(cover).inserted
        }
        if distinct.count >= 2 { return Array(distinct.prefix(4)) }
        if let lead = distinct.first {
            return [lead] + Array(ranked.filter { $0.id != lead.id }.prefix(3))
        }
        return Array(ranked.prefix(4))
    }

    private var results: [KakaNativeRoom] {
        // Party search, follows and visits have server-defined matching and order.
        if kind == .voice {
            return visibleRooms.filter { matchesCategory($0) }
        }
        let term = searchTerm
        let matching = visibleRooms.filter { room in
            matchesCategory(room) && (term.isEmpty || [room.title, room.host?.name ?? "", room.topic, room.description, room.genre,
                                     room.directoryLocale ?? "", room.voiceLanguage, room.voiceRegion]
                    .contains { $0.localizedStandardContains(term) })
        }
        switch filter {
        case .following:
            if feed.followedLive { return matching }
            return matching.filter { $0.host.map { store.followedIDs.contains($0.id) } ?? false }
        case .watched:
            return matching.enumerated().filter { $0.element.viewers != nil }.sorted {
                let first = $0.element.viewers ?? 0
                let second = $1.element.viewers ?? 0
                return first == second ? $0.offset < $1.offset : first > second
            }.map(\.element)
        default:
            return matching
        }
    }

    private var searchTerm: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var showsNewHosts: Bool { kind == .live && filter == .new && !searching }

    private func matchesCategory(_ room: KakaNativeRoom) -> Bool {
        switch category {
        case .open: return !room.locked
        case .locked: return room.locked
        case let selected?: return liveCategory(for: room) == selected
        case nil: return true
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let gutter: CGFloat = geometry.size.width < 350 ? 10 : 15
            let contentWidth = max(1, min(geometry.size.width, 720) - gutter * 2)
            let topInset = max(0, geometry.safeAreaInsets.top)
            directory(viewport: CGSize(width: contentWidth, height: geometry.size.height), gutter: gutter)
                .accessibilityHidden(showingShortcuts || store.tab != (kind == .live ? .live : .voice))
                .overlay(alignment: .topTrailing) {
                    if showingShortcuts {
                        shortcutOverlay(height: geometry.size.height, gutter: gutter)
                            .transition(.opacity)
                    }
                }
                .overlay(alignment: .top) {
                    // Cover only the space above the pinned filters.
                    KakaTheme.base
                        .frame(height: topInset)
                        .offset(y: -topInset)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
        }
        .task(id: feed) {
            guard !Task.isCancelled, currentFeed != feed || page == 0 else { return }
            currentFeed = feed
            roomRequest = UUID()
            activeLoad = nil
            loadFailure = nil
            page = 0
            voiceOffset = nil
            voiceSnapshot = nil
            hasMore = false
            requiresManualPaging = false
            rooms = []
            if campaignSession != feed.session {
                campaigns = []
                campaignSelection = nil
                openedCampaign = nil
            }
            if kind == .live && filter == .following && !feed.followedLive { await loadFollowing() }
            if !feed.query.isEmpty {
                do { try await Task.sleep(nanoseconds: 300_000_000) } catch { return }
            }
            await load()
        }
        .onChange(of: store.tab) { tab in
            if tab != (kind == .live ? .live : .voice) {
                searchFocused = false
                showingShortcuts = false
            }
        }
        .onChange(of: store.route) { route in
            if route != nil { searchFocused = false }
        }
        .task(id: (store.session?.token.uuidString ?? "") + store.tab.rawValue) {
            guard store.tab == (kind == .live ? .live : .voice) else { return }
            async let campaigns: Void = loadCampaigns()
            async let metadata: Void = loadDirectoryMetadata()
            _ = await (campaigns, metadata)
        }
        .fullScreenCover(item: $openedCampaign) { campaign in
            switch campaign.destination {
            case .wallet:
                KakaStudioWalletView()
            case .support:
                KakaStudioHelpView()
            case .backpack:
                KakaStudioGiftBackpackView()
            case .website(let page):
                KakaWebReader(initial: page)
            case .page(let target):
                KakaCampaignPage(target: target)
            case .external, .voiceRoom:
                EmptyView()
            }
        }
        .fullScreenCover(isPresented: $showingFreestyle) { VavaFreestyle() }
        .fullScreenCover(isPresented: $showingDirectoryRankings) { KakaRankingSheet(voiceDirectory: kind == .voice) }
        .fullScreenCover(isPresented: $showingEvents) { KakaPartyEvents() }
        .fullScreenCover(isPresented: $showingVoiceCreation, onDismiss: openRoomAfterCreation) {
            KakaVoiceCreation { room in
                guard let session = store.session?.token else { return }
                roomToOpenAfterCreation = (room, session)
                showingVoiceCreation = false
            }
        }
    }

    private func directory(viewport: CGSize, gutter: CGFloat) -> some View {
        ScrollViewReader { scroll in
            directoryScroll(viewport: viewport, gutter: gutter)
                .onChange(of: searching) { active in
                    if active { scroll.scrollTo(Self.contentTop, anchor: .top) }
                }
                .onChange(of: searchTerm) { _ in
                    if searching { scroll.scrollTo(Self.contentTop, anchor: .top) }
                }
                .onChange(of: feed) { _ in scroll.scrollTo(Self.contentTop, anchor: .top) }
                .onChange(of: filter) { _ in scroll.scrollTo(Self.contentTop, anchor: .top) }
                .onChange(of: category) { _ in scroll.scrollTo(Self.contentTop, anchor: .top) }
        }
    }

    private func directoryScroll(viewport: CGSize, gutter: CGFloat) -> some View {
        ScrollView {
            // Keep the search field in one hierarchy when the keyboard or a fold changes the viewport.
            LazyVStack(spacing: 0, pinnedViews: viewport.height >= 420 && !textSize.isAccessibilitySize ? [.sectionHeaders] : []) {
                KakaMasthead {
                    HStack(spacing: 7) {
                        if viewport.width - 2 * gutter >= (kind == .voice ? 334 : 288) {
                            VavaStudioButton()
                        }
                        directoryTools
                    }
                }
                .padding(.horizontal, gutter + 4)
                .padding(.top, 6)
                .frame(maxWidth: 720)

                Section {
                    directoryContent(viewport: viewport, gutter: gutter)
                } header: {
                    directoryControls
                        .padding(.horizontal, gutter)
                        .frame(maxWidth: 720)
                        .frame(maxWidth: .infinity)
                        .background(KakaTheme.base)
                }
            }
            .id(Self.contentTop)
        }
        .coordinateSpace(name: Self.scrollSpace)
        .onPreferenceChange(DirectoryPagePreference.self) { request in
            guard let request else { return }
            Task { @MainActor in
                guard request.feed == feed, request.filter == filter, request.page == page,
                      canPageAutomatically, !results.isEmpty else { return }
                await load(.more)
            }
        }
        .accessibilityLabel(kind.title)
        .refreshable {
            if searching || showsNewHosts { hostRefresh = UUID() }
            await load()
            await loadCampaigns(force: true)
            await loadDirectoryMetadata(force: true)
            if kind == .live && filter == .following && !feed.followedLive { await loadFollowing() }
        }
    }

    private func directoryContent(viewport: CGSize, gutter: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if showsDirectorySpotlight, let first = campaigns.first {
                campaignGallery(first: first, viewport: viewport)
            } else {
                let slides = spotlight(width: viewport.width)
                if let first = slides.first {
                    featuredRooms(slides, first: first, viewport: viewport)
                }
            }
            if kind == .live, (searching || showsNewHosts), store.tab == (kind == .live ? .live : .voice), store.route == nil,
               let session = store.session?.token {
                let source: KakaDirectoryHostResults.Source = searching ? .search(searchTerm) : .newHosts(region: liveRegion?.id)
                KakaDirectoryHostResults(source: source, session: session) { host in
                    searchFocused = false
                    store.open(.host(host))
                }
                .id(KakaDirectoryHostResults.Scope(source: source, session: session, refresh: hostRefresh))
            }
            if kind == .live, !searching, filter == .all,
               liveRegion == nil, category == nil {
                hostRail
            }
            if let room = personalVoiceRoom {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Your room")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(KakaTheme.voiceAccent)
                        .accessibilityAddTraits(.isHeader)
                    voiceRoomButton(room, viewportHeight: viewport.height)
                }
            }
            if !showsNewHosts { roomResults(viewport: viewport) }
        }
        .padding(.horizontal, gutter)
        .padding(.top, 8)
        .padding(.bottom, 20)
        .frame(maxWidth: 720)
        .frame(maxWidth: .infinity)
    }

    // Use the current feed, never stale room cache entries or fabricated online counts.
    @ViewBuilder
    private var hostRail: some View {
        let people = liveHosts
        if people.count >= 3 {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 10) {
                    ForEach(people) { host in
                        Button { store.open(.host(host)) } label: {
                            VStack(spacing: 5) {
                                KakaPortrait(url: host.portrait, size: 55)
                                    .padding(3)
                                    .overlay(Circle().strokeBorder(feedTint.opacity(0.68), lineWidth: 1.6))
                                Text(host.name)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(KakaTheme.ink)
                                    .lineLimit(textSize.isAccessibilitySize ? 2 : 1)
                            }
                            .frame(width: textSize.isAccessibilitySize ? 128 : 71)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(KakaPressStyle())
                        .accessibilityLabel("View \(host.name)’s profile")
                    }
                }
                .padding(.vertical, 2)
            }
            .accessibilityLabel("Meet the hosts")
        }
    }

    private var liveHosts: [KakaNativeHost] {
        var seen = Set<Int64>()
        var hosts: [KakaNativeHost] = []
        for room in visibleRooms {
            guard let host = room.host, host.portrait != nil, !host.name.isEmpty,
                  seen.insert(host.id).inserted else { continue }
            hosts.append(host)
            if hosts.count == 12 { break }
        }
        return hosts
    }

    private func roomResults(viewport: CGSize) -> some View {
        let shownRooms = results
        let columns = roomColumns(width: viewport.width)
        return VStack(alignment: .leading, spacing: 10) {
            if filter == .watched {
                Text("By viewers in loaded live rooms")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(KakaTheme.muted)
                    .accessibilityAddTraits(.isHeader)
            } else if !searchTerm.isEmpty, !shownRooms.isEmpty {
                let matches = "\(shownRooms.count) \(shownRooms.count == 1 ? "match" : "matches")"
                Text(kind == .voice ? matches : "\(matches) in loaded rooms")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(KakaTheme.muted)
            }
            if shownRooms.isEmpty {
                if kind == .live {
                    liveDirectoryFeedback(columns: columns, width: viewport.width)
                } else {
                    voiceDirectoryFeedback(columns: columns, width: viewport.width)
                }
            } else {
                LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
                    ForEach(shownRooms) { room in
                        if kind == .live {
                            liveRoomButton(room, viewportHeight: viewport.height)
                        } else {
                            voiceRoomButton(room, viewportHeight: viewport.height)
                        }
                    }
                }
                directoryFooter(columns: columns, viewportHeight: viewport.height)
            }
        }
    }

    private func roomColumns(width: CGFloat) -> [GridItem] {
        let spacing: CGFloat = kind == .voice ? 16 : 12
        let minimumWidth: CGFloat = kind == .voice ? 310 : 146
        let count = textSize.isAccessibilitySize ? 1 : max(1, Int((width + spacing) / (minimumWidth + spacing)))
        return Array(repeating: GridItem(.flexible(minimum: 0), spacing: spacing, alignment: .top), count: count)
    }

    private func feedLabel(_ item: RoomFilter) -> String {
        switch item {
        case .all: return kind == .live ? "All" : "Rooms"
        case .onAir: return "Live"
        case .following: return "Follow"
        case .watched: return "Top"
        default: return item.name
        }
    }

    private var feedTint: Color { KakaTheme.accent }

    private var directoryControls: some View {
        VStack(alignment: .leading, spacing: 2) {
            primaryFilterBar
            if searching { searchField }
            if kind == .live || (!searching && filter == .all) { secondaryFilters }
        }
        .padding(.bottom, 2)
    }

    private var primaryFilterBar: some View {
        VavaCategoryBar(items: filters, selected: filter, tint: feedTint, title: feedLabel,
                        label: { $0.name }, select: selectFilter)
    }

    private func closeShortcuts() {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { showingShortcuts = false }
    }

    private func shortcutOverlay(height: CGFloat, gutter: CGFloat) -> some View {
        let offset: CGFloat = height < 360 ? 4 : 58
        return ZStack(alignment: .topTrailing) {
            Button(action: closeShortcuts) {
                Color.black.opacity(0.18).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close shortcuts")
            ScrollView(showsIndicators: true) {
                VStack(spacing: 0) {
                    Button {
                        closeShortcuts()
                        showingFreestyle = true
                    } label: { shortcutLabel("Freestyle", icon: "line-signal.png") }
                    Button {
                        closeShortcuts()
                        store.openStudio()
                    } label: { shortcutLabel("Write a verse", icon: "line-write.png") }
                    Divider().padding(.horizontal, 16)
                    directoryShortcut(kind == .voice ? "Top room" : "Watch rewards", task: false)
                    directoryShortcut("Task room", task: true)
                    if kind == .voice {
                        Button {
                            closeShortcuts()
                            showingEvents = true
                        } label: { shortcutLabel("Events", icon: "line-bookmark.png") }
                    }
                }
                .buttonStyle(KakaPressStyle())
                .padding(.vertical, 6)
            }
            .frame(maxWidth: textSize.isAccessibilitySize ? 340 : 238)
            .frame(maxHeight: max(1, height - offset - 10))
            .fixedSize(horizontal: false, vertical: true)
            .background(KakaTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.14), radius: 16, y: 7)
            .padding(.top, offset)
            .padding(.horizontal, gutter)
            .frame(maxWidth: 720, alignment: .trailing)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, closeShortcuts)
    }

    private var directoryTools: some View {
        HStack(spacing: 0) {
            directoryTool(searching ? "line-close.png" : "line-search.png",
                          label: searching ? "Close search" : (kind == .voice ? "Search voice rooms" : "Search rooms or hosts"),
                          size: searching ? 17 : 21) {
                showingShortcuts = false
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) { searching.toggle() }
                searchFocused = searching
                if !searching { query = "" }
                else if kind == .voice {
                    filter = .all
                    clearSecondaryFilters()
                }
            }
            directoryTool("line-ranks.png", label: "Platform rankings", tint: KakaTheme.rankInk) {
                searchFocused = false
                showingDirectoryRankings = true
            }
            if kind == .voice {
                directoryTool("line-create.png", label: "Create voice room", tint: feedTint) {
                    searchFocused = false
                    showingVoiceCreation = true
                }
            }
            directoryTool("line-more.png", label: "Room shortcuts",
                          tint: showingShortcuts ? feedTint : KakaTheme.ink) {
                searchFocused = false
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) { showingShortcuts.toggle() }
            }
            .accessibilityValue(showingShortcuts ? "Expanded" : "Collapsed")
        }
        .padding(.horizontal, 2)
        .kakaGlass(Capsule(), interactive: true)
    }

    private func directoryTool(_ asset: String, label: String, size: CGFloat = 21,
                               tint: Color = KakaTheme.ink, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            KakaNativeImage(asset: asset)
                .scaledToFit()
                .frame(width: size, height: size)
                .foregroundStyle(tint)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(KakaPressStyle())
        .accessibilityLabel(label)
    }

    private var searchField: some View {
        HStack(spacing: 4) {
            TextField(kind == .voice ? "Room name or ID" : "Search rooms or hosts", text: $query)
                .font(.subheadline)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .submitLabel(.search)
                .focused($searchFocused)
                .onSubmit { searchFocused = false }
                .padding(.leading, 12)
                .frame(minHeight: 44)
            if !query.isEmpty {
                directoryTool("line-close.png", label: "Clear search text", size: 21) {
                    query = ""
                    searchFocused = true
                }
            }
        }
        .padding(.trailing, 4)
        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 10))
        .onAppear { searchFocused = true }
    }

    private var secondaryFilters: some View {
        let languages = kind == .voice && filter == .all ? voiceLanguages : []
        let topics: [RoomFilter]
        if kind == .live {
            topics = showsNewHosts ? [] : RoomFilter.liveCategories
        } else {
            let visible = visibleRooms
            let availability: [RoomFilter] = category == .locked || visible.contains(where: \.locked) ? [.open, .locked] : [.open]
            topics = availability + RoomFilter.liveCategories.filter { item in
                item != .general && (item == category || visible.contains { liveCategory(for: $0) == item })
            }
        }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                filterChip(kind == .live ? "Global" : "All", selected: category == nil && voiceLanguage == nil && liveRegion == nil) {
                    clearSecondaryFilters()
                }
                if kind == .live {
                    ForEach(liveRegions) { region in
                        filterChip(region.name, selected: liveRegion?.id == region.id) {
                            liveRegion = liveRegion?.id == region.id ? nil : region
                        }
                    }
                    if regionLoadFailed {
                        filterChip("Retry locations", selected: false) { Task { await loadLiveRegions(force: true) } }
                    }
                } else {
                    ForEach(languages) { language in
                        filterChip(language.label, selected: voiceLanguage?.code == language.code) {
                            voiceLanguage = voiceLanguage?.code == language.code ? nil : language
                        }
                    }
                }
                ForEach(topics) { topic in
                    let label = topic == .open ? "Open" : topic.name
                    filterChip(label, selected: category == topic) {
                        category = category == topic ? nil : topic
                        requiresManualPaging = false
                    }
                }
            }
        }
        .onChange(of: languages) { choices in
            if let code = voiceLanguage?.code {
                voiceLanguage = choices.first { $0.code == code } ?? voiceLanguage
            }
        }
        .accessibilityLabel(kind == .live ? "Live topics and locations" : "Voice room filters")
    }

    private func filterChip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(selected ? .bold : .medium))
                .foregroundStyle(selected ? Color.white : KakaTheme.ink)
                .padding(.horizontal, 13)
                .padding(.vertical, 6)
                .frame(minWidth: 44, minHeight: 32)
                .background(selected ? KakaTheme.cobalt : KakaTheme.surface, in: Capsule())
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.16), value: selected)
                .fixedSize(horizontal: true, vertical: false)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(KakaPressStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func clearSecondaryFilters() {
        category = nil
        voiceLanguage = nil
        liveRegion = nil
        requiresManualPaging = false
    }

    private func selectFilter(_ item: RoomFilter) {
        if kind == .voice && searching {
            searching = false
            searchFocused = false
            query = ""
        }
        if filter != item {
            category = nil
            voiceLanguage = nil
            requiresManualPaging = false
            filter = item
        }
        if kind == .live && item == .following && !feed.followedLive { Task { await loadFollowing() } }
    }

    private var checkingFollowing: Bool {
        kind == .live && filter == .following && !feed.followedLive && (loadingFollowing || (!store.followingLoaded && followingError.isEmpty))
    }

    private var waitingForRooms: Bool {
        currentFeed != feed || loading || (loadFailure == nil && (page == 0 || checkingFollowing))
    }

    @ViewBuilder
    private func liveDirectoryFeedback(columns: [GridItem], width: CGFloat) -> some View {
        if waitingForRooms {
            let title = activeLoad == .more ? "Checking more rooms…" : checkingFollowing && page > 0
                ? "Checking followed hosts…" : "Finding live rooms…"
            KakaDirectoryLoading(title: title, columns: columns,
                                 spotlightHeight: showsDirectorySpotlight && campaigns.isEmpty && page == 0 ? spotlightHeight(width) : nil)
        } else if let loadFailure {
            let title = loadFailure.operation == .more ? "Couldn’t load more rooms" : "Couldn’t load live rooms"
            directoryStatusPanel(title, detail: loadFailure.message) {
                directoryStateButton("Try again", prominent: true) { Task { await load(loadFailure.operation) } }
            }
        } else if filter == .following, !feed.followedLive, !followingError.isEmpty {
            directoryStatusPanel("Couldn’t load followed hosts", detail: followingError) {
                directoryStateButton("Try again", prominent: true) { Task { await loadFollowing() } }
                directoryStateButton("Browse all live rooms") { selectFilter(.all) }
            }
        } else {
            let copy = liveEmptyCopy
            directoryStatusPanel(copy.title, detail: copy.detail) {
                if !searchTerm.isEmpty {
                    directoryStateButton("Clear search", prominent: true) { query = "" }
                } else if category != nil || liveRegion != nil {
                    directoryStateButton("Clear filters", prominent: true) { clearSecondaryFilters() }
                } else if !hasMore && (filter == .all || filter == .onAir) {
                    directoryStateButton("Refresh live rooms", prominent: true) { Task { await load() } }
                } else if filter != .all && filter != .onAir {
                    directoryStateButton("Browse all live rooms", prominent: true) { selectFilter(.all) }
                }
                if hasMore && (filter != .following || !store.followedIDs.isEmpty) {
                    directoryStateButton("Check more rooms", prominent: filter == .all || filter == .onAir) { Task { await load(.more) } }
                }
                if rooms.contains(where: { store.isHidden($0.id) }) {
                    directoryStateButton("Manage hidden rooms") { store.select(.profile) }
                }
            }
        }
    }

    private var liveEmptyCopy: (title: String, detail: String) {
        if !searchTerm.isEmpty {
            return ("No matching live rooms", hasMore ? "Search checks the rooms loaded so far. Check more rooms to widen your search." : "Try a different room name, host or topic.")
        }
        if let category { return ("No \(category.name.lowercased()) rooms", "Try another topic or check more rooms.") }
        if let liveRegion { return ("No live rooms for \(liveRegion.name)", "Browse all locations or check more rooms.") }
        switch filter {
        case .all, .onAir, .new:
            if !rooms.isEmpty {
                return ("No visible live rooms", "You can review hidden rooms from your profile.")
            }
            return hasMore
                ? ("No live rooms found yet", "Check more rooms to see the rest of the lineup.")
                : ("The stage is quiet", "Refresh to check if anyone has gone live.")
        case .following:
            if feed.followedLive { return ("Nobody you follow is live", "Check back later or explore other rooms.") }
            if store.followedIDs.isEmpty {
                return ("Find your first host", "Follow a host from any live room to find their streams here.")
            }
            return hasMore
                ? ("No followed hosts in these rooms", "Check more rooms to look for hosts you follow.")
                : ("No followed rooms to show", "Rooms from hosts you follow will appear here when available.")
        case .watched:
            return ("No rooms ranked yet", "Rooms appear here when they report viewers.")
        default:
            return ("No rooms in this category", "Browse the full lineup for other live rooms.")
        }
    }

    private func directoryStatusPanel<Actions: View>(
        _ title: String, detail: String, @ViewBuilder actions: () -> Actions
    ) -> some View {
        VStack(spacing: 10) {
            KakaNativeImage(asset: searching ? "line-search.png" : kind == .live ? "line-live.png" : "line-voice.png")
                .scaledToFit()
                .frame(width: 34, height: 34)
                .foregroundStyle(KakaTheme.muted)
                .accessibilityHidden(true)
            Text(title)
                .font(.headline)
                .foregroundStyle(KakaTheme.ink)
                .accessibilityAddTraits(.isHeader)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(KakaTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 4, content: actions).padding(.top, 8)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 320)
        .padding(.horizontal, 12)
        .padding(.vertical, 44)
        .frame(maxWidth: .infinity)
    }

    private func directoryStateButton(_ title: String, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(prominent ? KakaTheme.base : KakaTheme.accent)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, prominent ? 14 : 0)
                .padding(.vertical, 8)
                .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                .background(prominent ? KakaTheme.accent : .clear, in: RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var canPageAutomatically: Bool {
        currentFeed == feed && hasMore && !requiresExplicitPaging && !loading && loadFailure == nil
            && store.tab == (kind == .live ? .live : .voice) && store.route == nil && !store.studioOpen && scenePhase == .active
            && (filter != .following || (!loadingFollowing && followingError.isEmpty))
    }

    private var requiresExplicitPaging: Bool {
        requiresManualPaging || searching || category != nil || filter == .watched
    }

    @ViewBuilder
    private func directoryFooter(columns: [GridItem], viewportHeight: CGFloat) -> some View {
        if activeLoad == .more {
            KakaDirectoryLoading(title: "Loading more rooms…", columns: columns, kind: kind)
        } else if let loadFailure {
            Text(loadFailure.message).font(.footnote).foregroundStyle(KakaTheme.muted)
            directoryStateButton("Try again") { Task { await load(loadFailure.operation) } }
        } else if filter == .following, !feed.followedLive, !followingError.isEmpty {
            Text(followingError).font(.footnote).foregroundStyle(KakaTheme.muted)
            directoryStateButton("Retry following") { Task { await loadFollowing() } }
        } else if hasMore {
            if requiresExplicitPaging {
                directoryStateButton("Check more rooms", prominent: true) { Task { await load(.more) } }
                    .disabled(loading)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            } else if canPageAutomatically, viewportHeight > 0 {
                GeometryReader { geometry in
                    let frame = geometry.frame(in: CoordinateSpace.named(Self.scrollSpace))
                    let prefetchDistance = min(112, viewportHeight * 0.2)
                    let isNearBottom = frame.height > 0 && frame.maxY >= 0 && frame.minY <= viewportHeight + prefetchDistance
                    let request = isNearBottom
                        ? PageRequest(feed: feed, filter: filter, page: page) : nil
                    Color.clear.preference(key: DirectoryPagePreference.self, value: request)
                }
                .frame(height: 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        } else if !loading {
            Text("End of list")
                .font(.caption)
                .foregroundStyle(KakaTheme.muted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
        }
    }

    @ViewBuilder
    private func voiceDirectoryFeedback(columns: [GridItem], width: CGFloat) -> some View {
        if waitingForRooms {
            KakaDirectoryLoading(title: "Finding voice rooms…",
                                 columns: columns, spotlightHeight: showsDirectorySpotlight && campaigns.isEmpty && page == 0 ? spotlightHeight(width) : nil,
                                 kind: .voice)
        } else if let loadFailure {
            directoryStatusPanel("Couldn’t load voice rooms", detail: loadFailure.message) {
                directoryStateButton("Try again", prominent: true) { Task { await load(loadFailure.operation) } }
            }
        } else {
            let copy = voiceEmptyCopy
            directoryStatusPanel(copy.title, detail: copy.detail) {
                if hasMore {
                    directoryStateButton("Check more rooms") { Task { await load(.more) } }
                }
                if !searchTerm.isEmpty {
                    directoryStateButton("Clear search", prominent: true) { query = "" }
                } else if category != nil || voiceLanguage != nil {
                    directoryStateButton("Clear filters", prominent: true) { clearSecondaryFilters() }
                } else if filter == .all {
                    directoryStateButton("Refresh voice rooms", prominent: true) { Task { await load() } }
                } else {
                    directoryStateButton("Browse all voice rooms", prominent: true) { selectFilter(.all) }
                }
                if rooms.contains(where: { store.isHidden($0.id) }) {
                    directoryStateButton("Manage hidden rooms") { store.select(.profile) }
                }
            }
        }
    }

    private var voiceEmptyCopy: (title: String, detail: String) {
        if !searchTerm.isEmpty { return ("No matching voice rooms", "Try a room ID or the start of a room name.") }
        if let voiceLanguage { return ("No rooms for \(voiceLanguage.label)", "Try another language.") }
        if let category { return ("No \(category.name.lowercased()) rooms", "Try another room filter.") }
        switch filter {
        case .all:
            if personalVoiceRoom != nil && visibleRooms.isEmpty {
                return ("No other voice rooms right now", "Refresh to see who’s on the mic.")
            }
            return rooms.isEmpty
                ? ("No voice rooms right now", "Check again for new rooms, or open Verse Lab to work on a verse.")
                : ("No visible voice rooms", "You can review hidden rooms from your profile.")
        case .following:
            return ("No followed voice rooms", "Rooms from hosts you follow will appear here when available.")
        case .recent:
            return ("No recent rooms available", "After you join a voice room, you can find it here while it’s listed.")
        default:
            return ("No rooms in this category", "Browse all voice rooms to see the rest of the lineup.")
        }
    }

    private func featuredRooms(_ slides: [KakaNativeRoom], first: KakaNativeRoom, viewport: CGSize) -> some View {
        let ids = slides.map(\.id)
        let selection = selectedSpotlightID.flatMap { ids.contains($0) ? $0 : nil } ?? first.id
        return Group {
            if slides.count > 1 {
                spotlightPager(slides, ids: ids, selection: selection, viewport: viewport)
            } else {
                featuredRoomButton(first, width: viewport.width, height: spotlightHeight(viewport.width), paged: false)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func campaignGallery(first: KakaDirectoryCampaign, viewport: CGSize) -> some View {
        let ids = campaigns.map(\.id)
        let selection = campaignSelection.flatMap { ids.contains($0) ? $0 : nil } ?? first.id
        let position = ids.firstIndex(of: selection) ?? 0
        let tab: KakaNativeTab = kind == .live ? .live : .voice
        return VStack(spacing: 0) {
            GeometryReader { geometry in
                let frame = geometry.frame(in: CoordinateSpace.named(Self.scrollSpace))
                let visibleHeight = min(frame.maxY, viewport.height) - max(frame.minY, 0)
                let rotates = ids.count > 1 && visibleHeight >= frame.height * 0.5
                    && cardMotionIsVisible(frame, viewportHeight: viewport.height, tab: tab)
                    && !draggingSpotlight
                TabView(selection: Binding(get: { selection }, set: { campaignSelection = $0 })) {
                    ForEach(campaigns) { campaign in
                        campaignTile(campaign, size: geometry.size)
                            .accessibilityHidden(campaign.id != selection)
                            .tag(campaign.id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .simultaneousGesture(
                    DragGesture(minimumDistance: 5)
                        .updating($draggingSpotlight) { _, dragging, _ in dragging = true }
                )
                .task(id: SpotlightRotation(roomIDs: ids, selection: selection, enabled: rotates)) {
                    guard rotates else { return }
                    do { try await Task.sleep(nanoseconds: 5_000_000_000) } catch { return }
                    guard !Task.isCancelled, !draggingSpotlight, store.tab == tab, store.route == nil,
                          openedCampaign == nil else { return }
                    selectCampaign(ids[(position + 1) % ids.count])
                }
            }
            .frame(height: min(156, viewport.width / 3.15))
            if ids.count > 1 {
                HStack(spacing: 7) {
                    campaignArrow("Previous campaign", backward: true) {
                        selectCampaign(ids[(position + ids.count - 1) % ids.count])
                    }
                    Text("\(position + 1) / \(ids.count)")
                        .font(.caption2.monospacedDigit().weight(.medium))
                        .foregroundStyle(KakaTheme.muted)
                        .accessibilityLabel("Campaign \(position + 1) of \(ids.count)")
                    campaignArrow("Next campaign", backward: false) {
                        selectCampaign(ids[(position + 1) % ids.count])
                    }
                }
            }
        }
    }

    private func campaignTile(_ campaign: KakaDirectoryCampaign, size: CGSize) -> some View {
        Button {
            switch campaign.destination {
            case .voiceRoom(let id):
                guard kind == .voice, campaignSession == store.session?.token,
                      let room = KakaNativeRoom.voiceInvitation(roomID: id), !store.isHidden(room.id) else { return }
                open(room)
            case .external(let url):
                openURL(url) { accepted in
                    if !accepted { Task { @MainActor in store.notify("Couldn’t open the campaign link.") } }
                }
            default:
                openedCampaign = campaign
            }
        } label: {
            KakaNativeImage(asset: kind.art, remote: campaign.art)
                .scaledToFit()
                .frame(width: size.width, height: size.height)
                .background(KakaTheme.surface)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(campaign.destination.accessibilityLabel)
    }

    private func campaignArrow(_ title: String, backward: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            KakaNativeImage(asset: "line-next.png")
                .rotationEffect(.degrees(backward ? 180 : 0))
                .frame(width: 16, height: 16)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    private func selectCampaign(_ id: String) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.32)) { campaignSelection = id }
    }

    private func loadCampaigns(force: Bool = false) async {
        guard let session = store.session?.token, force || campaignSession != session else { return }
        let request = UUID()
        campaignRequestID = request
        do {
            let response: Any
            if kind == .voice {
                response = try await store.request("voice.banners")
            } else {
                response = try await store.request("directory.campaigns", ["types": [2]])
            }
            guard !Task.isCancelled, campaignRequestID == request, store.session?.token == session else { return }
            let rows = KakaRoomFields.rows(response, keys: [kind == .voice ? "rows" : "rows"])
            var seen = Set<String>()
            campaigns = rows.compactMap { KakaDirectoryCampaign($0, party: kind == .voice) }.filter { item in
                if case .voiceRoom(let id) = item.destination, store.isHidden("party-\(id)") { return false }
                return seen.insert(item.id).inserted
            }
            campaignSession = session
        } catch {
            // Keep the existing room spotlight when no campaign content is available.
        }
    }

    private func spotlightPager(_ slides: [KakaNativeRoom], ids: [String], selection: String, viewport: CGSize) -> some View {
        let tab: KakaNativeTab = kind == .live ? .live : .voice
        return GeometryReader { geometry in
            let frame = geometry.frame(in: CoordinateSpace.named(Self.scrollSpace))
            let visibleHeight = min(frame.maxY, viewport.height) - max(frame.minY, 0)
            let rotates = visibleHeight >= frame.height * 0.5
                && cardMotionIsVisible(frame, viewportHeight: viewport.height, tab: tab)
                && !draggingSpotlight
            TabView(selection: Binding(get: { selection }, set: { selectedSpotlightID = $0 })) {
                ForEach(slides) { room in
                    featuredRoomButton(room, width: geometry.size.width, height: geometry.size.height, paged: true)
                        .accessibilityHidden(room.id != selection)
                        .tag(room.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(width: geometry.size.width, height: geometry.size.height)
            .simultaneousGesture(
                DragGesture(minimumDistance: 5)
                    .updating($draggingSpotlight) { _, dragging, _ in dragging = true }
            )
            .overlay(alignment: .bottomTrailing) {
                let rotation = SpotlightRotation(roomIDs: ids, selection: selection, enabled: rotates)
                SpotlightControl(rotation: rotation, compact: geometry.size.width < 300 || textSize.isAccessibilitySize) { id in
                    guard store.tab == tab, store.route == nil, !draggingSpotlight else { return }
                    selectSpotlight(id)
                }
                .padding(.trailing, 6)
                .padding(.bottom, 3)
            }
        }
        .frame(height: spotlightHeight(viewport.width))
    }

    // Only the meter redraws during playback. A swipe cancels the same clock that advances the page.
    private struct SpotlightControl: View {
        let rotation: SpotlightRotation
        let compact: Bool
        let select: (String) -> Void

        private static let duration: TimeInterval = 5
        @State private var started: Date?

        var body: some View {
            let ids = rotation.roomIDs
            let index = ids.firstIndex(of: rotation.selection) ?? 0
            return Button { select(ids[(index + 1) % ids.count]) } label: {
                HStack(spacing: 7) {
                    meter(index: index)
                    KakaGlyph("next", size: 11)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(KakaPressStyle())
            .accessibilityLabel("Next featured room")
            .accessibilityValue("\(index + 1) of \(ids.count)")
            .accessibilityAdjustableAction { direction in
                let offset = direction == .increment ? 1 : ids.count - 1
                select(ids[(index + offset) % ids.count])
            }
            .task(id: rotation) {
                started = rotation.enabled ? Date() : nil
                guard rotation.enabled else { return }
                do { try await Task.sleep(nanoseconds: UInt64(Self.duration * 1_000_000_000)) } catch { return }
                guard !Task.isCancelled else { return }
                select(ids[(index + 1) % ids.count])
            }
        }

        private func meter(index: Int) -> some View {
            TimelineView(.animation(minimumInterval: 1.0 / 15, paused: started == nil)) { context in
                let elapsed = started.map { context.date.timeIntervalSince($0) } ?? Self.duration
                let progress = CGFloat(min(1, max(0, elapsed / Self.duration)))
                HStack(spacing: 3) {
                    ForEach(rotation.roomIDs.indices, id: \.self) { page in
                        Capsule()
                            .fill(Color.white.opacity(page == index ? 0.55 : 0.32))
                            .frame(width: page == index ? (compact ? 16 : 30) : (compact ? 5 : 10), height: 3)
                            .overlay(alignment: .leading) {
                                if page == index {
                                    Capsule().fill(KakaTheme.gold)
                                        .scaleEffect(x: progress, y: 1, anchor: .leading)
                                }
                            }
                    }
                }
            }
        }
    }

    private func selectSpotlight(_ id: String) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.32)) {
            selectedSpotlightID = id
        }
    }

    private func spotlightHeight(_ width: CGFloat) -> CGFloat {
        max(186, spotlightCaptionHeight + 32, min(294, width / 1.65))
    }

    private func featuredRoomButton(_ room: KakaNativeRoom, width: CGFloat, height: CGFloat, paged: Bool) -> some View {
        let metric = room.kind == .voice ? voiceMetric(room) : room.viewers.flatMap {
            $0 > 0 ? "\($0.formatted()) watching" : nil
        }
        let host = roomHostName(room)
        let details = [host, metric, roomCardDescription(room)].compactMap { $0 }.joined(separator: ", ")
        return KakaRoomSpotlight(room: room, hostName: host, metric: metric,
                                 size: CGSize(width: width, height: height), paged: paged) {
            open(room)
        }
        .accessibilityValue(details)
    }

    private func liveStatusBadge(_ room: KakaNativeRoom, viewportHeight: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 4) {
            HStack(spacing: 4) {
                GeometryReader { geometry in
                    let frame = geometry.frame(in: CoordinateSpace.named(Self.scrollSpace))
                    let animates = cardMotionIsVisible(frame, viewportHeight: viewportHeight, tab: .live)
                    TimelineView(.animation(minimumInterval: 0.1, paused: !animates)) { context in
                        let phase = context.date.timeIntervalSinceReferenceDate * 4 + Double(room.serverID % 9)
                        let scale: CGFloat = animates ? CGFloat(0.88 + 0.22 * sin(phase)) : 1
                        KakaNativeImage(asset: "line-signal.png")
                            .scaledToFit()
                            .foregroundStyle(KakaTheme.gold)
                            .scaleEffect(x: 1, y: scale)
                            .opacity(animates ? 0.86 + 0.14 * sin(phase) : 1)
                    }
                }
                .frame(width: 13, height: 13)
                Text(room.listedInDuel ? "PK" : "LIVE")
                    .font(.caption2.weight(.bold))
                    .tracking(0.45)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 7)
            .padding(.vertical, 5)
            .background(room.listedInDuel ? room.broadcastTint : Color.black.opacity(0.58),
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .layoutPriority(1)
            Spacer(minLength: 0)
            if let viewers = room.viewers, viewers > 0 {
                HStack(spacing: 4) {
                    KakaNativeImage(asset: "line-people.png")
                        .scaledToFit().frame(width: 13, height: 13)
                    Text(viewers.formatted(.number.notation(.compactName)))
                        .font(.caption2.monospacedDigit().weight(.semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 7)
                .padding(.vertical, 5)
                .background(Color.black.opacity(0.62), in: Capsule())
            }
        }
        .lineLimit(1)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func liveRoomButton(_ room: KakaNativeRoom, viewportHeight: CGFloat) -> some View {
        let description = roomCardDescription(room) ?? roomHostName(room) ?? room.directoryLocale
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return Button { open(room) } label: {
            let art = KakaRoomArt(asset: room.kind.art, remote: room.cover,
                                  ratio: KakaDirectoryLayout.galleryRatio(for: textSize),
                                  cropAlignment: KakaDirectoryLayout.coverAlignment)
                .overlay(alignment: .topLeading) {
                    liveStatusBadge(room, viewportHeight: viewportHeight).padding(9)
                }
            VStack(alignment: .leading, spacing: 8) {
                if textSize.isAccessibilitySize {
                    art.clipShape(shape)
                    liveCaption(room, description: description)
                        .padding(.bottom, 10)
                } else {
                    art.overlay(alignment: .bottomLeading) {
                        liveCaption(room, description: description)
                            .padding(11)
                            .padding(.top, 36)
                            .background {
                                LinearGradient(stops: [
                                    .init(color: .clear, location: 0),
                                    .init(color: .black.opacity(0.38), location: 0.46),
                                    .init(color: .black.opacity(0.84), location: 1)
                                ], startPoint: .top, endPoint: .bottom)
                            }
                    }
                    .clipShape(shape)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaRoomCardPressStyle())
        .accessibilityLabel(room.listedInDuel ? "Watch \(room.title) in PK" : "Watch \(room.title) live")
        .accessibilityValue([description, room.viewers.map { "\($0.formatted()) watching" }]
            .compactMap { $0 }.joined(separator: ", "))
    }

    private func liveCaption(_ room: KakaNativeRoom, description: String?) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                if let portrait = room.host?.portrait, portrait != room.cover, textSize <= .xLarge {
                    KakaPortrait(url: portrait, size: 25)
                        .padding(1.25).background(.white.opacity(0.85), in: Circle())
                }
                Text(room.title)
                    .font(.headline.weight(.bold))
                    .tracking(-0.35)
                    .lineLimit(textSize.isAccessibilitySize ? 3 : 2)
            }
            if let description {
                Text(description)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(textSize.isAccessibilitySize ? KakaTheme.muted : Color.white.opacity(0.93))
                    .lineLimit(textSize.isAccessibilitySize ? 3 : 1)
            }
        }
        .multilineTextAlignment(.leading)
        .foregroundStyle(textSize.isAccessibilitySize ? KakaTheme.ink : Color.white)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func roomCardDescription(_ room: KakaNativeRoom) -> String? {
        [room.description, room.topic].lazy
            .map { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
            .first { !$0.isEmpty && $0.caseInsensitiveCompare(room.title) != .orderedSame }
    }

    private func roomHostName(_ room: KakaNativeRoom) -> String? {
        guard let host = room.host, host.name != "Host",
              host.name.caseInsensitiveCompare(room.title) != .orderedSame else { return nil }
        return host.name
    }

    private func voiceRoomButton(_ room: KakaNativeRoom, viewportHeight: CGFloat) -> some View {
        let description = roomCardDescription(room) ?? roomHostName(room)
        let category: String?
        if !room.genre.isEmpty {
            category = room.genre
        } else if room.format == "Voice room" || Int(room.format) != nil {
            category = room.directoryLocale
        } else {
            category = room.format
        }
        let side = KakaDirectoryLayout.voiceCover(for: textSize)
        return Button { open(room) } label: {
            HStack(spacing: 12) {
                KakaRoomArt(asset: room.kind.art, remote: room.cover, ratio: 1)
                    .frame(width: side, height: side)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(alignment: .bottomTrailing) {
                        if !room.locked {
                            voiceActionIcon(room, size: 15, viewportHeight: viewportHeight)
                                .frame(width: 27, height: 27)
                                .background(KakaTheme.voiceAccent, in: Circle())
                                .padding(2)
                                .background(KakaTheme.surface, in: Circle())
                                .offset(x: 4, y: 4)
                        }
                    }
                VStack(alignment: .leading, spacing: 5) {
                    Text(room.title)
                        .font(.headline)
                        .tracking(-0.25)
                        .foregroundStyle(KakaTheme.ink)
                        .lineLimit(textSize.isAccessibilitySize ? 3 : 2)
                    if let description {
                        Text(description)
                            .font(.footnote)
                            .foregroundStyle(KakaTheme.muted)
                            .lineLimit(textSize.isAccessibilitySize ? 3 : 1)
                    }
                    voiceRoomDetails(room, category: category)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(11)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaRoomCardPressStyle())
        .accessibilityLabel(room.locked ? "Open locked room \(room.title)" : "Join \(room.title)")
        .accessibilityValue([description, category, voiceMetric(room)]
            .compactMap { $0 }.joined(separator: ", "))
    }

    private func voiceRoomDetails(_ room: KakaNativeRoom, category: String?) -> some View {
        let tag = room.locked ? "Locked" : category
        let photos = room.audiencePortraits.isEmpty ? [room.host?.portrait].compactMap { $0 } : room.audiencePortraits
        return HStack(spacing: 6) {
            if !photos.isEmpty, textSize <= .xLarge, !room.locked {
                HStack(spacing: -7) {
                    ForEach(photos, id: \.self) { url in
                        KakaPortrait(url: url, size: 21)
                            .padding(1.5)
                            .background(KakaTheme.surface, in: Circle())
                    }
                }
                .accessibilityHidden(true)
            }
            if #available(iOS 16.0, *) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) { voiceLabels(room, tag: tag) }
                        .fixedSize(horizontal: true, vertical: false)
                    VStack(alignment: .leading, spacing: 4) { voiceLabels(room, tag: tag) }
                }
            } else if textSize >= .xxLarge || (photos.count > 1 && tag != nil) {
                VStack(alignment: .leading, spacing: 4) { voiceLabels(room, tag: tag) }
            } else {
                voiceLabels(room, tag: tag)
            }
        }
    }

    @ViewBuilder
    private func voiceLabels(_ room: KakaNativeRoom, tag: String?) -> some View {
        if let tag, !tag.isEmpty {
            let tint = room.locked ? KakaTheme.accent : KakaTheme.voiceAccent
            Text(tag)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
                .lineLimit(textSize.isAccessibilitySize ? 2 : 1)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(tint.opacity(0.09), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .layoutPriority(room.locked ? 2 : 0)
        }
        if let metric = voiceMetric(room) {
            Text(metric)
                .font(.caption.monospacedDigit())
                .foregroundStyle(KakaTheme.muted)
                .lineLimit(textSize.isAccessibilitySize ? 2 : 1)
                .layoutPriority(1)
        }
    }

    private func voiceMetric(_ room: KakaNativeRoom) -> String? {
        if let count = room.viewers { return "\(count.formatted()) in room" }
        if let heat = room.voiceHeat, heat > 0 { return "\(heat.formatted()) heat" }
        return nil
    }

    private func voiceActionIcon(_ room: KakaNativeRoom, size: CGFloat, viewportHeight: CGFloat) -> some View {
        GeometryReader { geometry in
            let frame = geometry.frame(in: CoordinateSpace.named(Self.scrollSpace))
            let animates = cardMotionIsVisible(frame, viewportHeight: viewportHeight, tab: .voice)
            TimelineView(.animation(minimumInterval: 0.12, paused: !animates)) { context in
                let phase = context.date.timeIntervalSinceReferenceDate * 2.2 + Double(room.serverID % 7)
                KakaNativeImage(asset: "line-signal.png")
                    .scaledToFit()
                    .foregroundStyle(KakaTheme.gold)
                    .scaleEffect(animates ? CGFloat(0.98 + 0.12 * sin(phase * 2)) : 1)
                    .opacity(animates ? 0.82 + 0.18 * sin(phase) : 1)
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func cardMotionIsVisible(_ frame: CGRect, viewportHeight: CGFloat, tab: KakaNativeTab) -> Bool {
        viewportHeight > 0 && frame.maxY > 0 && frame.minY < viewportHeight
            && !reduceMotion && !voiceOverEnabled && scenePhase == .active
            && store.tab == tab && store.route == nil && !store.hasOpenSheet
            && !showingShortcuts && !showingFreestyle && !showingDirectoryRankings
            && !showingVoiceCreation && !showingEvents && openedCampaign == nil
    }

    private func directoryShortcut(_ title: String, task: Bool) -> some View {
        Button {
            closeShortcuts()
            Task { await suggestedRoom(task: task) }
        } label: {
            shortcutLabel(title, icon: task ? "line-gift.png" : kind.art)
        }
        .buttonStyle(.plain)
        .disabled(findingRoom)
    }

    private func shortcutLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: 13) {
            KakaNativeImage(asset: icon)
                .scaledToFit().frame(width: 21, height: 21)
                .foregroundStyle(feedTint)
                .accessibilityHidden(true)
            Text(title)
                .font(.callout.weight(.semibold))
                .foregroundStyle(KakaTheme.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
        .contentShape(Rectangle())
    }

    private func suggestedRoom(task: Bool) async {
        guard !findingRoom else { return }
        findingRoom = true
        defer { findingRoom = false }
        do {
            let destination: KakaNativeRoom? = try await store.withAPI { api in
                if kind == .voice {
                    let id: Int64?
                    if task { id = try await api.taskPartyRoom().roomId }
                    else { id = try await api.partyRoomTop1RoomId().roomId }
                    guard let id, id > 0 else { return nil }
                    return KakaNativeRoom.voiceInvitation(roomID: id)
                }
                var fields: KakaMemberFields
                if task {
                    let response = try await api.taskSupportPoolLiveRoom()
                    fields = response.raw as? KakaMemberFields ?? [:]
                    fields["userId"] = response.anchorId
                } else {
                    fields = try await api.luckySlotsEnterLiveRoom().raw as? KakaMemberFields ?? [:]
                }
                return KakaNativeRoom.parse(fields, kind: .live)
            }
            guard store.route == nil, store.tab == (kind == .live ? .live : .voice) else { return }
            guard let destination, !store.isHidden(destination.id), !store.isLiveEnded(destination) else {
                store.notify("No eligible room is available right now.")
                return
            }
            store.remember([destination])
            if kind == .live {
                store.openLive(destination, lineup: [destination] + results.filter { $0.id != destination.id })
            } else { open(destination) }
        } catch { store.notify(store.message(error)) }
    }

    private func open(_ room: KakaNativeRoom) {
        if room.kind == .live {
            store.openLive(room, lineup: results)
        } else {
            store.open(.room(room))
        }
    }

    private func openRoomAfterCreation() {
        guard let result = roomToOpenAfterCreation else {
            if store.tab == .voice { Task { await loadDirectoryMetadata(force: true) } }
            return
        }
        roomToOpenAfterCreation = nil
        guard store.tab == .voice, store.session?.token == result.session, store.route == nil else { return }
        let room = result.room
        voiceMetadataRequest = UUID()
        ownedVoiceRoom = room
        rooms.removeAll { $0.id == room.id }
        rooms.insert(room, at: 0)
        store.remember([room])
        open(room)
    }

    private func load(_ operation: RoomLoad = .refresh) async {
        let append = operation == .more
        let target = feed
        guard target.session != nil, currentFeed == target, !Task.isCancelled, !loading, !append || hasMore else { return }
        let request = UUID()
        roomRequest = request
        activeLoad = operation
        loadFailure = nil
        defer { if roomRequest == request { activeLoad = nil } }
        let live = kind == .live
        let next = append ? page + 1 : 1
        do {
            let source: Any
            if target.followedLive {
                source = try await store.withAPI { try await $0.userFollowAnchorsLive(currentPage: next, pageSize: 10).raw }
            } else if live {
                var input: [String: Any] = ["currentPage": next, "pageSize": 10, "isMiddleEast": false]
                if let region = target.region { input["countryIds"] = String(region) }
                source = try await store.request(target.region == nil ? "listLiveRooms" : "listLiveRoomsByRegion", input)
            } else {
                var input: [String: Any] = ["pageSize": 20]
                if append { input["offset"] = voiceOffset }
                if target.voiceOperation == "listVoiceRooms" {
                    input["version"] = "v2"
                    if !target.query.isEmpty { input["queryParam"] = target.query }
                    if let language = target.language { input["languageCode"] = language }
                    if append { input["snapshotId"] = voiceSnapshot }
                }
                source = try await store.request(target.voiceOperation, input)
            }
            guard !Task.isCancelled, target == feed, roomRequest == request else { return }
            let values = KakaRoomFields.rows(source, keys: live
                ? ["rows", "records", "roster", "data", "result", "items"]
                : ["rows", "records", "list", "data", "result", "items"])
            var result = append ? rooms : []
            for room in values.compactMap({ KakaNativeRoom.parse($0, kind: kind) }) {
                if let index = result.firstIndex(where: { $0.id == room.id }) {
                    result[index] = room
                } else {
                    result.append(room)
                }
            }
            let count = (source as? [String: Any]).flatMap { Int(KakaRoomFields.text($0, "total")) } ?? 0
            let previousResultCount = append ? results.count : 0
            if live {
                hasMore = (!append || result.count > rooms.count)
                    && (count >= result.count && count > 0 ? count > result.count : values.count >= 10)
            } else {
                // total is the size of this page. Return the last raw score unchanged, even for hidden rooms.
                let cursor = KakaRemoteClient.userID(values.last?["score"])
                if !append {
                    voiceSnapshot = values.lazy.compactMap { $0["snapshotId"] as? String }.first { !$0.isEmpty }
                }
                let hasSnapshot = target.voiceOperation != "listVoiceRooms" || voiceSnapshot != nil
                hasMore = hasSnapshot && values.count >= 20 && (cursor ?? 0) > 0 && (!append || cursor != voiceOffset)
                voiceOffset = cursor
            }
            rooms = result
            // An unchanged grid leaves the footer in range for another automatic request.
            requiresManualPaging = append && hasMore && results.count <= previousResultCount
            store.remember(rooms)
            page = next
        } catch {
            guard !Task.isCancelled, target == feed, roomRequest == request else { return }
            loadFailure = (operation, store.message(error))
        }
    }

    private func loadLiveRegions(force: Bool = false) async {
        guard kind == .live, let token = store.session?.token,
              force || regionSession != token else { return }
        let request = UUID()
        regionRequest = request
        regionLoadFailed = false
        do {
            let source = try await store.request("listLiveRegions", ["type": 1])
            guard !Task.isCancelled, regionRequest == request, store.session?.token == token else { return }
            var seen: Set<Int64> = []
            liveRegions = KakaRoomFields.rows(source, keys: ["rows", "records", "roster", "data", "result", "items"])
                .prefix(200).compactMap { row in
                    let name = KakaRoomFields.text(row, "anchorCountryCode")
                    guard !name.isEmpty, let id = KakaRoomFields.id(row, keys: ["id"]), seen.insert(id).inserted else { return nil }
                    return LiveRegion(id: id, name: String(name.prefix(48)))
                }
            regionSession = token
            if let choice = liveRegion { liveRegion = liveRegions.first { $0.id == choice.id } }
        } catch {
            guard !Task.isCancelled, regionRequest == request, store.session?.token == token else { return }
            regionLoadFailed = liveRegions.isEmpty
        }
    }

    private func loadDirectoryMetadata(force: Bool = false) async {
        if kind == .live {
            await loadLiveRegions(force: force)
            return
        }
        guard let session = store.session?.token else { return }
        let request = UUID()
        voiceMetadataRequest = request
        async let room = KakaVoiceDirectoryData.ownedRoom(using: store)
        async let languages = KakaVoiceDirectoryData.languages(using: store)
        if let catalog = try? await languages, !Task.isCancelled,
           voiceMetadataRequest == request, store.session?.token == session {
            voiceLanguages = catalog
        }
        do {
            let personal = try await room
            guard !Task.isCancelled, voiceMetadataRequest == request, store.session?.token == session else { return }
            ownedVoiceRoom = personal
            if let personal { store.remember([personal]) }
        } catch {
            // The public room directory is still usable if personal room lookup fails.
        }
    }

    private func loadFollowing() async {
        guard let token = store.session?.token, !loadingFollowing else { return }
        loadingFollowing = true
        defer { loadingFollowing = false }
        followingError = ""
        do {
            try await store.loadFollowing(force: true)
        } catch {
            guard !Task.isCancelled, store.session?.token == token else { return }
            followingError = store.message(error)
        }
    }
}

private struct KakaDirectoryHostResults: View {
    enum Source: Hashable {
        case search(String)
        case newHosts(region: Int64?)

        var title: String? {
            switch self {
            case .search(let query): return query.isEmpty ? "Suggested hosts" : "Hosts"
            case .newHosts: return nil
            }
        }

        var emptyMessage: String {
            switch self {
            case .search(let query):
                return query.isEmpty ? "No suggestions right now." : "No hosts found. Try a nickname or user ID."
            case .newHosts:
                return "No new hosts on these pages."
            }
        }
    }

    struct Scope: Hashable {
        let source: Source
        let session: UUID
        let refresh: UUID
    }

    private struct Request: Equatable {
        let page: Int
        let id = UUID()
    }

    @EnvironmentObject private var store: KakaNativeStore
    let source: Source
    let session: UUID
    let open: (KakaNativeHost) -> Void

    @State private var request = Request(page: 1)
    @State private var hosts: [KakaNativeHost] = []
    @State private var seen: Set<Int64> = []
    @State private var loading = true
    @State private var error: String?
    @State private var hasMore = false

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 8) {
            if let title = source.title {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(KakaTheme.ink)
                    .accessibilityAddTraits(.isHeader)
            }
            ForEach(hosts.filter { !store.blockedMemberIDs.contains($0.id) }) { host in
                Button { open(host) } label: {
                    HStack(spacing: 10) {
                        KakaPortrait(url: host.portrait, size: 38)
                        Text(host.name).font(.subheadline.weight(.medium))
                        Spacer(minLength: 0)
                        KakaNativeImage(asset: "line-next.png")
                            .frame(width: 15, height: 15)
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(KakaTheme.ink)
                    .padding(.vertical, 7)
                    .frame(minHeight: 44)
                    .overlay(alignment: .bottom) { KakaTheme.line.frame(height: 0.5).padding(.leading, 48) }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            if loading {
                KakaRhythmProgress(title: "Finding hosts")
            } else if let error {
                Text(error).font(.caption).foregroundStyle(KakaTheme.muted)
                KakaRoomButton(title: "Try again") { submit(page: request.page) }
            } else {
                if hosts.allSatisfy({ store.blockedMemberIDs.contains($0.id) }) {
                    Text(source.emptyMessage)
                        .font(.caption).foregroundStyle(KakaTheme.muted)
                }
                if hasMore {
                    KakaRoomButton(title: "More hosts") { submit(page: request.page + 1) }
                }
            }
        }
        .padding(.bottom, 6)
        .task(id: request) { await load(request) }
    }

    private func submit(page: Int) {
        loading = true
        error = nil
        request = Request(page: page)
    }

    private func load(_ current: Request) async {
        do {
            if case .search(let query) = source, current.page == 1 && !query.isEmpty {
                try await Task.sleep(nanoseconds: 300_000_000)
            }
            try Task.checkCancellation()
            let (payload, pageSize) = try await requestPage(current.page)
            let rows = KakaRoomFields.rows(payload, keys: ["rows", "records", "roster", "data", "result", "items"])
            guard rows.count <= pageSize else { throw KakaAccountStore.Failure.rejected }
            var nextSeen = seen
            let people = rows.compactMap { row -> (host: KakaNativeHost, account: String)? in
                guard let host = KakaNativeHost.parse(row), nextSeen.insert(host.id).inserted else { return nil }
                let fields = KakaNativeHost.fields(in: row)
                return (host, fields["yxAccid"] as? String ?? "")
            }
            let allowed = try await KakaRoomChat.visibleDiscoveryHosts(
                people.map { ($0.host.id, $0.account) }, session: session
            )
            guard !Task.isCancelled, request == current, store.session?.token == session else { return }
            hosts.append(contentsOf: people.filter { allowed.contains($0.host.id) }.map(\.host))
            let didAdvance = nextSeen.count > seen.count
            seen = nextSeen
            let total = KakaRemoteClient.userID((payload as? [String: Any])?["total"])
            let offset = (current.page - 1) * pageSize
            hasMore = didAdvance && (total.map { $0 > Int64(offset + rows.count) } ?? (rows.count == pageSize))
            loading = false
        } catch {
            guard !Task.isCancelled, request == current, store.session?.token == session else { return }
            loading = false
            self.error = store.message(error)
        }
    }

    private func requestPage(_ page: Int) async throws -> (payload: Any, size: Int) {
        switch source {
        case .search(let query):
            let isID = !query.isEmpty && query.utf8.allSatisfy { (48...57).contains($0) }
            let payload = try await store.request(query.isEmpty ? "directory.peopleSuggestions" : "directory.peopleSearch", [
                "condition": query, "type": isID ? "0" : "1", "pageNum": page, "pageSize": 20,
            ])
            return (payload, 20)
        case .newHosts(let region):
            var input: [String: Any] = ["currentPage": page, "pageSize": 10]
            if let region { input["countryIds"] = String(region) }
            return (try await store.request("directory.newHosts", input), 10)
        }
    }
}

@MainActor
enum KakaVoiceDirectoryData {
    struct Language: Identifiable, Equatable {
        var id: String { code }
        let code: String
        let label: String
    }

    static func languages(using store: KakaNativeStore) async throws -> [Language] {
        let value = try await store.request("voice.creation.languages")
        let rows = KakaRoomFields.rows(value, keys: ["rows", "records", "list", "data", "result", "items"])
        var seen: Set<String> = []
        return rows.compactMap { row in
            let code = KakaRoomFields.text(row, "languageCode")
            guard !code.isEmpty, code.utf8.count <= 64, seen.insert(code).inserted else { return nil }
            let name = KakaRoomFields.text(row, "languageName")
            let label = name.isEmpty || name.utf8.count > 128 ? code : name
            return Language(code: code, label: label)
        }
    }

    static func ownedRoom(using store: KakaNativeStore) async throws -> KakaNativeRoom? {
        guard let session = store.session?.token else { throw KakaAccountStore.Failure.sessionChanged }
        let account = try await KakaAccountStore.shared.remoteUserID(session: session)
        try Task.checkCancellation()
        guard store.session?.token == session else { throw KakaAccountStore.Failure.sessionChanged }
        guard let value = try await store.request("voice.creation.ownedRoom") as? [String: Any],
              let fields = value["myRoom"] as? [String: Any] else { return nil }
        if let owner = fields["ownerId"], !(owner is NSNull), KakaRemoteClient.userID(owner) != account { return nil }
        return KakaNativeRoom.parse(fields, kind: .voice)
    }
}

struct KakaDirectoryCampaign: Identifiable {
    enum Destination: Identifiable {
        case wallet
        case support
        case backpack
        case website(KakaWebPage)
        case page(URL)
        case external(URL)
        case voiceRoom(Int64)

        var id: String {
            switch self {
            case .voiceRoom(let id): return "party-\(id)"
            case .wallet: return "wallet"
            case .support: return "support"
            case .backpack: return "backpack"
            case .website(let page): return "website|\(page.id)"
            case .page(let url): return "page|\(url.absoluteString)"
            case .external(let url): return "external|\(url.absoluteString)"
            }
        }

        var accessibilityLabel: String {
            switch self {
            case .voiceRoom: return "Join voice room"
            case .wallet: return "Open wallet and rewards"
            case .support: return "Open help center"
            case .backpack: return "Open gift backpack"
            case .website(let page): return page.title
            case .page: return "Open campaign"
            case .external: return "Open campaign link"
            }
        }
    }

    let id: String
    let art: URL
    let destination: Destination

    @MainActor init?(_ fields: [String: Any], party: Bool = false) {
        if party {
            guard KakaRemoteClient.userID(fields["clickType"]) != 1,
                  let art = KakaRoomFields.url(KakaRoomFields.text(fields, "picUrl")) else { return nil }
            let link = KakaRoomFields.text(fields, "directUrl")
            if let destination = Self.internalDestination(link) {
                self.destination = destination
            } else if link.isEmpty, let roomID = KakaRoomFields.id(fields, keys: ["partyRoomId"]) {
                self.destination = .voiceRoom(roomID)
            } else {
                return nil
            }
            self.art = art
            id = KakaRoomFields.id(fields, keys: ["id"]).map(String.init) ?? art.absoluteString
            return
        }
        if let type = KakaRemoteClient.userID(fields["type"]), type != 2 { return nil }
        guard let art = KakaRoomFields.url(KakaRoomFields.text(fields, "picUrl")) else { return nil }
        self.art = art
        id = KakaRoomFields.id(fields, keys: ["id"]).map(String.init) ?? art.absoluteString
        let action = KakaRoomFields.text(fields, "directUrl").trimmingCharacters(in: .whitespacesAndNewlines)
        let destination: Destination?
        switch KakaRemoteClient.userID(fields["clickType"]) {
        case 0:
            destination = Self.internalDestination(action)
        case 1:
            destination = Self.webDestination(action, external: true)
        default:
            return nil
        }
        guard let destination else { return nil }
        self.destination = destination
    }

    @MainActor static func internalDestination(_ raw: String) -> Destination? {
        let action = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        switch action.lowercased() {
        case "recharge", "rechargeservice", "wallet": return .wallet
        case "customerservice", "support": return .support
        case "backpack": return .backpack
        default:
            return webDestination(action, external: false)
        }
    }

    @MainActor private static func webDestination(_ action: String, external: Bool) -> Destination? {
        guard let target = KakaRoomFields.url(action), KakaNativeImage.canDisplay(target),
              let website = KakaWebPage.home.published else { return nil }
        // First-party documents always use the relay reader, including external-link banners.
        if target.host?.lowercased() == website.host?.lowercased() {
            guard (target.port ?? 443) == 443 else { return nil }
            switch target.path {
            case "", "/", "/index.html": return .website(.home)
            case "/privacy", "/privacy/", "/privacy.html": return .website(.privacy)
            case "/terms", "/terms/", "/terms.html": return .website(.terms)
            default: return nil
            }
        }
        if external { return .external(target) }
        return allows(target) ? .page(target) : nil
    }

    @MainActor static func allows(_ url: URL) -> Bool {
        guard let origin = KakaServiceBridge.service?.origin,
              origin.scheme?.lowercased() == "https", url.scheme?.lowercased() == "https",
              let host = url.host?.lowercased(), host == origin.host?.lowercased(),
              (url.port ?? 443) == (origin.port ?? 443), url.user == nil, url.password == nil,
              url.query == nil else { return false }
        return true
    }
}

@MainActor
struct KakaCampaignPage: View {
    let target: URL
    @State private var isLoading = true
    @State private var failed = false
    @State private var revision = UUID()

    var body: some View {
        KakaNativePane {
            VStack(spacing: 0) {
                VavaSheetHeader(title: "Campaign", art: .live, locked: false, subtitle: target.host,
                                compact: true) { EmptyView() }
                document
            }
        }
        .background(KakaTheme.base.ignoresSafeArea(.container))
        .foregroundStyle(KakaTheme.ink)
        .environment(\.colorScheme, .light)
    }

    @ViewBuilder
    private var document: some View {
        if failed {
            VStack(spacing: 12) {
                Text("Couldn’t open the campaign page.").font(.subheadline).foregroundStyle(KakaTheme.muted)
                KakaRoomButton(title: "Try again") {
                    isLoading = true
                    failed = false
                    revision = UUID()
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            KakaCampaignBrowser(target: target) { success in
                isLoading = false
                failed = !success
            }
            .id(revision)
            .overlay(alignment: .top) {
                if isLoading { KakaRhythmProgress(title: "Loading campaign").allowsHitTesting(false) }
            }
        }
    }
}

@MainActor
private struct KakaCampaignBrowser: UIViewRepresentable {
    let target: URL
    let onLoad: (Bool) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onLoad: onLoad) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.uiDelegate = KakaWebCapturePolicy.shared
        view.navigationDelegate = context.coordinator
        view.allowsLinkPreview = false
        if KakaDirectoryCampaign.allows(target) {
            var request = URLRequest(url: target, cachePolicy: .reloadIgnoringLocalCacheData)
            request.setValue("no-store", forHTTPHeaderField: "Cache-Control")
            request.httpMethod = "GET"
            view.load(request)
        }
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.navigationDelegate = nil
        view.stopLoading()
    }

    @MainActor final class Coordinator: NSObject, WKNavigationDelegate {
        private let onLoad: (Bool) -> Void

        init(onLoad: @escaping (Bool) -> Void) { self.onLoad = onLoad }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard action.targetFrame?.isMainFrame == true, let target = action.request.url,
                  KakaDirectoryCampaign.allows(target), action.request.httpMethod == "GET" else {
                decisionHandler(.cancel)
                if webView.url == nil, action.targetFrame?.isMainFrame == true { onLoad(false) }
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
                     decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            guard response.isForMainFrame, response.canShowMIMEType, let url = response.response.url,
                  KakaDirectoryCampaign.allows(url) else {
                decisionHandler(.cancel)
                if response.isForMainFrame { onLoad(false) }
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { onLoad(true) }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { onLoad(false) }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            onLoad(false)
        }
    }
}

// White-on-blue on-air labels stay legible over a light or dark photo.
private extension KakaNativeRoom {
    var broadcastTint: Color {
        if kind == .voice { return Color(red: 0.02, green: 0.36, blue: 0.52) }
        if listedInDuel { return Color(red: 0.31, green: 0.20, blue: 0.75) }
        return KakaTheme.cobalt
    }
}

// Keep the top of the portrait clear. Text, entry hint and paging sit on the same lower scrim.
private struct KakaRoomSpotlight: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    let room: KakaNativeRoom
    let hostName: String?
    let metric: String?
    let size: CGSize
    let paged: Bool
    let open: () -> Void

    private var compact: Bool { size.width < 300 || textSize >= .xxLarge }
    private var action: String {
        if room.kind == .voice { return room.needsPassword ? "Password required" : "Join room" }
        return room.listedInDuel ? "Watch PK" : "Watch live"
    }

    private var status: String {
        if room.kind == .voice { return "PARTY" }
        return room.listedInDuel ? "LIVE PK" : "LIVE"
    }

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 0) {
                statusLine
                Spacer(minLength: 6)
                Text(verbatim: room.title)
                    .font(.system(compact ? .title2 : .title, design: .rounded).weight(.bold))
                    .tracking(-0.5)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .layoutPriority(1)
                HStack(spacing: 6) {
                    KakaNativeImage(asset: room.kind.actionArt)
                        .scaledToFit().frame(width: 15, height: 15)
                    Text(verbatim: action)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(textSize.isAccessibilitySize ? 2 : 1)
                        .layoutPriority(1)
                    if !compact, let hostName {
                        Text("· \(hostName)").font(.subheadline).lineLimit(1)
                    }
                }
                .padding(.trailing, paged ? (size.width < 300 || textSize.isAccessibilitySize ? 80 : 108) : 0)
                .frame(minHeight: 32)
                .layoutPriority(2)
            }
            .foregroundStyle(.white)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 9)
            .frame(width: size.width, height: size.height, alignment: .leading)
            .background { backdrop }
            .clipped()
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaRoomCardPressStyle())
        .accessibilityLabel("\(action), \(room.title)")
    }

    private var statusLine: some View {
        HStack(spacing: 5) {
            KakaGlyph("signal", size: 15).foregroundStyle(KakaTheme.gold)
            Text(verbatim: status)
                .font(.caption.bold())
                .tracking(0.65)
                .layoutPriority(1)
            if !compact, let metric {
                Text("· \(metric)").font(.caption.weight(.medium).monospacedDigit())
            }
        }
        .lineLimit(1)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Color.black.opacity(reduceTransparency ? 1 : 0.66), in: Capsule())
    }

    private var backdrop: some View {
        let strong = contrast == .increased || reduceTransparency || compact
        return ZStack {
            room.broadcastTint
            if let cover = room.cover, KakaNativeImage.canDisplay(cover) {
                KakaRelayImage(url: cover) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                            .frame(width: size.width, height: size.height,
                                   alignment: room.kind == .live ? KakaDirectoryLayout.coverAlignment : .center)
                            .clipped()
                    }
                }
            }
            LinearGradient(stops: [
                .init(color: .clear, location: 0),
                .init(color: .black.opacity(strong ? 0.55 : 0.08), location: 0.36),
                .init(color: .black.opacity(strong ? 0.76 : 0.58), location: 0.72),
                .init(color: .black.opacity(0.89), location: 1)
            ], startPoint: .top, endPoint: .bottom)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private enum KakaDirectoryLayout {
    private enum CoverFocus: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context.height * 0.28 }
    }

    static let coverAlignment = Alignment(horizontal: .center, vertical: VerticalAlignment(CoverFocus.self))

    static func voiceCover(for textSize: DynamicTypeSize) -> CGFloat {
        textSize.isAccessibilitySize ? 52 : 82
    }

    static func galleryRatio(for textSize: DynamicTypeSize) -> CGFloat {
        textSize.isAccessibilitySize ? 4 / 3 : 0.77
    }
}

private struct KakaRoomCardPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

private struct KakaDirectoryLoading: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    let title: String
    let columns: [GridItem]
    var spotlightHeight: CGFloat? = nil
    var kind: KakaNativeRoom.Kind = .live

    private var paused: Bool {
        let tab: KakaNativeTab = kind == .live ? .live : .voice
        return reduceMotion || scenePhase != .active || store.tab != tab || store.route != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let spotlightHeight {
                KakaTheme.surface
                    .frame(height: spotlightHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay { KakaRhythmProgress(title: title, paused: paused) }
            } else {
                KakaRhythmProgress(title: title, paused: paused)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
                ForEach(0..<(columns.count * (kind == .voice ? 3 : 1)), id: \.self) { _ in
                    if kind == .voice {
                        let side = KakaDirectoryLayout.voiceCover(for: textSize)
                        HStack(spacing: 12) {
                            KakaTheme.surface.frame(width: side, height: side).cornerRadius(16)
                            caption
                        }
                        .padding(.vertical, 12)
                    } else {
                        VStack(alignment: .leading, spacing: 7) {
                            KakaTheme.surface
                                .aspectRatio(KakaDirectoryLayout.galleryRatio(for: textSize), contentMode: .fit)
                                .cornerRadius(15)
                            if textSize.isAccessibilitySize { caption.padding(.bottom, 10) }
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .allowsHitTesting(false)
    }

    private var caption: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Room name").font(.subheadline.weight(.semibold))
            Text("About this room").font(.caption)
        }
        .lineLimit(1)
        .redacted(reason: .placeholder)
        .foregroundStyle(KakaTheme.muted)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct KakaRoomArt: View {
    let asset: String
    let remote: URL?
    let ratio: CGFloat
    var cropAlignment: Alignment = .center

    var body: some View {
        GeometryReader { geometry in
            KakaNativeImage(asset: asset, remote: remote)
                .scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: cropAlignment)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(KakaTheme.surface)
                .clipped()
        }
        .aspectRatio(ratio, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct KakaRoomButton: View {
    let title: String
    var asset: String? = nil
    var selected = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let asset {
                    KakaNativeImage(asset: asset).frame(width: 23, height: 23).accessibilityHidden(true)
                }
                Text(title).font(.subheadline.weight(.semibold))
            }
            .padding(.horizontal, 13)
            .frame(minWidth: 44, minHeight: 44)
            .foregroundStyle(selected ? KakaTheme.base : KakaTheme.ink)
            .background(selected ? KakaTheme.accent : KakaTheme.control, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(KakaPressStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct KakaStageChrome: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    var video = false
    var stacked = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: stacked ? 17 : 24, style: .continuous)
        if video {
            let solid = reduceTransparency || contrast == .increased
            content.background(Color.black.opacity(solid ? 1 : 0.60), in: shape)
        } else {
            content.kakaGlass(shape)
        }
    }
}

struct KakaStageIconButton: View {
    let title: String
    let artwork: String
    var accent: Color? = nil
    var floating = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            if floating {
                glyph.kakaGlass(Circle(), interactive: true)
            } else {
                glyph
            }
        }
        .buttonStyle(KakaRoomCardPressStyle())
        .accessibilityLabel(title)
    }

    private var glyph: some View {
        KakaNativeImage(asset: artwork)
            .scaledToFit()
            .frame(width: 22, height: 22)
            .foregroundStyle(accent ?? KakaTheme.ink)
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
    }
}

struct KakaRoomActionGroup<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ViewBuilder let content: () -> Content

    var body: some View {
        if #available(iOS 16.0, *) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8, content: content)
                VStack(alignment: .leading, spacing: 8, content: content)
            }
        } else if textSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8, content: content)
        } else {
            HStack(spacing: 8, content: content)
        }
    }
}

@MainActor
final class KakaNativeRoomRuntime {
    static let shared = KakaNativeRoomRuntime()

    let media = KakaRealtimeMedia()
    lazy var chat = KakaRoomChat(verifySeat: { [weak self] roomID, session, userID, account, seat in
        self?.media.verifiesVoiceExpression(roomID: roomID, session: session, userID: userID,
                                            account: account, seat: seat) == true
    }) { [weak self] session, roomID in
        self?.media.chatroomID(session: session, serverID: roomID)
    }
    lazy var directChat = KakaRoomChat { _, _ in nil }
    private var owner: UUID?
    private var entry: (visit: UUID, task: Task<Void, Error>)?
    private var release: Task<Void, Never>?

    func join(_ visit: UUID, room: KakaNativeRoom, password: String?, session: UUID,
              onLiveChatConnection: ((Bool) -> Void)? = nil,
              onNotice: @escaping (KakaRoomChat.RoomNotice) -> Void) async throws {
        if let owner, owner != visit { leave(owner) }
        owner = visit
        await release?.value
        guard owner == visit, !Task.isCancelled else {
            leave(visit)
            throw CancellationError()
        }
        chat.onRoomNotice = { [weak self] observedVisit, notice in
            guard self?.owner == observedVisit, observedVisit == visit else { return }
            onNotice(notice)
        }
        chat.onLiveConnectionChanged = { [weak self] observedVisit, connected in
            guard self?.owner == observedVisit, observedVisit == visit else { return }
            onLiveChatConnection?(connected)
        }
        let operation = Task { @MainActor [media] in
            try await media.join(kind: room.kind.rawValue, roomID: room.serverID, password: password, session: session)
        }
        entry = (visit, operation)
        defer { if entry?.visit == visit { entry = nil } }
        do {
            try await withTaskCancellationHandler {
                try await operation.value
            } onCancel: {
                operation.cancel()
            }
            guard owner == visit, !Task.isCancelled else {
                leave(visit)
                throw CancellationError()
            }
            if room.kind == .voice {
                Task { @MainActor [weak self] in
                    guard self?.owns(visit) == true else { return }
                    _ = try? await KakaAccountStore.shared.call(.partyRoomOpenEffect(roomId: room.serverID), session: session)
                }
            }
        } catch {
            leave(visit)
            throw error
        }
    }

    func owns(_ visit: UUID) -> Bool { owner == visit }

    func settle() async { await release?.value }

    func leave(_ visit: UUID) {
        guard owner == visit else { return }
        owner = nil
        chat.onRoomNotice = nil
        chat.onLiveConnectionChanged = nil
        chat.close()
        media.setVideoFrame(nil)
        let joining = entry?.visit == visit ? entry?.task : nil
        joining?.cancel()
        let previous = release
        release = Task { @MainActor [media] in
            await previous?.value
            await media.leave()
            _ = try? await joining?.value
        }
    }
}

private struct KakaNativeVideo: UIViewRepresentable {
    let media: KakaRealtimeMedia
    let showsDuel: Bool

    func makeUIView(context: Context) -> Renderer { Renderer(media: media) }
    func updateUIView(_ uiView: Renderer, context: Context) {
        uiView.showsDuel = showsDuel
        uiView.setNeedsLayout()
    }

    static func dismantleUIView(_ uiView: Renderer, coordinator: ()) {
        uiView.detach()
    }

    final class Renderer: UIView {
        private let media: KakaRealtimeMedia
        var showsDuel = false

        init(media: KakaRealtimeMedia) {
            self.media = media
            super.init(frame: .zero)
            isUserInteractionEnabled = false
            accessibilityElementsHidden = true
            backgroundColor = .clear
            addSubview(media.videoView)
            addSubview(media.duelVideoView)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError() }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard media.videoView.superview === self else { return }
            if bounds.isEmpty {
                media.setVideoFrame(nil)
                media.setDuelVideoFrame(nil)
            } else if showsDuel {
                let halves = bounds.divided(atDistance: bounds.width / 2, from: .minXEdge)
                media.setVideoFrame(halves.slice)
                media.setDuelVideoFrame(halves.remainder)
            } else {
                media.setVideoFrame(bounds)
                media.setDuelVideoFrame(nil)
            }
        }

        func detach() {
            guard media.videoView.superview === self else { return }
            media.setVideoFrame(nil)
            media.setDuelVideoFrame(nil)
            media.videoView.removeFromSuperview()
            media.duelVideoView.removeFromSuperview()
        }
    }
}

@MainActor
struct KakaNativeRoomView: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @ObservedObject private var media = KakaNativeRoomRuntime.shared.media
    let room: KakaNativeRoom
    let isMinimized: Bool
    let onMinimize: (() -> Void)?
    let onRestore: (() -> Void)?
    let onClose: (() -> Void)?

    @State private var details: KakaNativeRoom?
    @State private var visit: UUID?
    @State private var connectionTask: Task<Void, Never>?
    @State private var seatPoll: Task<Void, Never>?
    @State private var connected = false
    @State private var connecting = false
    @State private var entryPending = true
    @State private var connectionError = ""
    @State private var enteredPassword = ""
    @State private var voiceLockOverride: Bool?
    @State private var voiceRelockCheck: Task<Void, Never>?
    @State private var lastVoiceRelockAt = -Double.infinity
    @State private var seat = SeatStatus()
    @State private var seatInvite: (id: String, seat: Int64)?
    @State private var answeringInvite = false
    @State private var lastSeatNoticeRefresh = -Double.infinity
    @State private var updatingSeat = false
    @State private var seatRefreshFailed = false
    @State private var activeSheet: RoomSheet?
    @State private var showingLiveExit = false
    @State private var minutesToReward: Int64?
    @State private var liveExitID = UUID()
    @AccessibilityFocusState private var liveExitHeadingFocused: Bool
    @State private var prefersCleanLiveView = false
    @State private var selectedLiveGiftID: Int64?
    @State private var roomGift: RoomGiftBanner?
    @StateObject private var giftEffects = KakaRoomGiftEffects()
    @State private var seatExpressions: [Int64: SeatExpression] = [:]
    @State private var activeLiveSeconds: TimeInterval = 0
    @State private var liveMessagingRoom = ""
    @State private var liveChatReady = false
    @State private var liveViewingVisit: UUID?
    @State private var reportedLiveViewingVisit: UUID?
    @State private var changingSavedRooms = false
    @State private var followableHostID: Int64?
    @State private var changingFollow = false
    @State private var hideAfterConfirm = false
    @State private var cueExpanded = false
    @State private var voiceAnnouncementExpanded = false
    @State private var voiceGiftTarget: Int64?
    @State private var metronome: KakaRoomMetronome?
    @State private var metronomeStart: Task<Void, Never>?
    @State private var beat: Int?

    init(room: KakaNativeRoom, isMinimized: Bool = false, onMinimize: (() -> Void)? = nil,
         onRestore: (() -> Void)? = nil, onClose: (() -> Void)? = nil) {
        self.room = room
        self.isMinimized = isMinimized
        self.onMinimize = onMinimize
        self.onRestore = onRestore
        self.onClose = onClose
    }

    private enum RoomSheet: String, Identifiable {
        case roomActivity, notes, report, gifts, voiceGifts, giftWall, wishlist, ranking, hide, options, people, hostProfile, messageHost, info, share, voiceManagement, voiceInvite, voiceMusic, voiceExpressions
        var id: Self { self }
    }

    private struct SeatStatus {
        var index: Int64 = 0
        var microphone = false
        var queued = false
        var queuePosition: Int64?
        var stage: [KakaRealtimeMedia.VoiceStageSeat]?
    }

    private struct RoomGiftBanner {
        let id = UUID()
        let label: String
        let artwork: URL?
        let time: TimeInterval
    }

    private struct SeatExpression {
        let id = UUID()
        let user: Int64
        let item: KakaRoomChat.VoiceExpression
    }

    private var runtime: KakaNativeRoomRuntime { .shared }
    private var current: KakaNativeRoom { details ?? room }
    private var roomLocked: Bool { voiceLockOverride ?? current.needsPassword }
    private var waitingForEntry: Bool { entryPending && !roomLocked }
    private var openingConnection: Bool { waitingForEntry || connecting }
    private var displayingLiveVideo: Bool { connected && media.hasReceivedLiveFrame }
    private var cleanLiveView: Bool { prefersCleanLiveView && displayingLiveVideo && !isMinimized }
    private var watchingLiveVisit: UUID? {
        room.kind == .live && connected && scenePhase == .active ? visit : nil
    }

    private var reportingLiveVisit: UUID? {
        liveChatReady && media.hasRenderedLiveHostFrame ? watchingLiveVisit : nil
    }

    private var liveConnectionTitle: String {
        if openingConnection { return "Connecting to live…" }
        if connected { return "Waiting for live video…" }
        return connectionError.isEmpty ? "Playback stopped" : "Couldn’t start the live stream"
    }
    private var carried: [String: Any]? {
        guard room.kind == .voice, let score = store.practiceScore,
              (score["roomID"] as? String) == room.id else { return nil }
        return score
    }
    private var tempo: Int? { (carried?["bpm"] as? Int) ?? current.bpm }
    private var isFavorite: Bool { (store.record["favorites"] as? [String] ?? []).contains(room.id) }
    private var voiceManagementContext: KakaVoiceManagementContext? {
        guard room.kind == .voice, connected, let visit, let session = store.session?.token else { return nil }
        return KakaVoiceManagementContext(roomID: room.serverID, visit: visit, session: session)
    }

    private var acceptsGiftEffects: Bool {
        guard scenePhase == .active, !isMinimized, !reduceMotion, connected, let visit else { return false }
        return runtime.owns(visit)
    }

    private var showsGiftEffects: Bool { acceptsGiftEffects && activeSheet == nil && !showingLiveExit }

    var body: some View {
        Group {
            if room.kind == .live {
                liveStage
            } else {
                voiceRoom
            }
        }
        .allowsHitTesting(!showingLiveExit)
        .accessibilityHidden(showingLiveExit)
        .modifier(KakaRoomGiftEffectOverlay(effects: giftEffects, accepting: acceptsGiftEffects, presenting: showsGiftEffects))
        .overlay(alignment: .topTrailing) {
            Group { roomGiftOverlay }
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: roomGift?.id)
        }
        .overlay { if showingLiveExit { liveExitOptions } }
        .task(id: showingLiveExit) {
            guard showingLiveExit, connected, room.kind == .live, !isMinimized, let visit,
                  let info = try? await store.withAPI({ try await $0.luckySlotsRetainPopup() }),
                  info.show == true, let minutes = info.remainMinutes, minutes > 0,
                  self.visit == visit, showingLiveExit, !Task.isCancelled else { return }
            minutesToReward = minutes
        }
        .accessibilityAction(.escape) {
            if showingLiveExit { showingLiveExit = false }
            else { exitRoom() }
        }
        .task(id: roomGift?.id) {
            guard let id = roomGift?.id else { return }
            do { try await Task.sleep(nanoseconds: 3_600_000_000) } catch { return }
            if roomGift?.id == id { roomGift = nil }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .roomActivity:
                if let visit { KakaRoomActivity(room: current, visit: visit, voice: voiceManagementContext) }
            case .notes:
                KakaRoomTextSheet(mode: .note, room: current)
            case .report:
                let host = current.host
                VavaMemberSafety(userID: host?.id, name: host?.name ?? current.title, account: nil,
                                 context: "\(room.kind == .live ? "Live" : "Party") room #\(current.serverID)",
                                 allowsBlock: host != nil && host?.id != store.session?.userID,
                                 roomID: current.serverID, subject: "room", portrait: host?.portrait ?? current.cover,
                                 preview: host == nil ? nil : current.title) {}
                    .id(host?.id)
            case .gifts:
                if let visit {
                    KakaRoomGiftSheet(room: current, visit: visit, initialGiftID: selectedLiveGiftID)
                }
            case .voiceGifts:
                if let visit {
                    KakaVoiceGiftSheet(room: current, visit: visit, requestedUser: voiceGiftTarget)
                }
            case .giftWall:
                if let host = current.host { KakaHostGiftWallSheet(host: host) }
            case .wishlist:
                if let visit { KakaLiveWishlistSheet(room: current, visit: visit) }
            case .ranking:
                if let visit { KakaRoomRankingSheet(room: current, visit: visit) }
            case .hide:
                KakaRoomTextSheet(mode: .hide, room: current, onHidden: { hideAfterConfirm = true })
            case .options:
                roomOptions
            case .voiceManagement:
                if let context = voiceManagementContext {
                    KakaVoiceRoomManagementSheet(context: context)
                }
            case .voiceInvite:
                if let context = voiceManagementContext { KakaVoiceRoomInviteSheet(context: context) }
            case .voiceMusic:
                if let context = voiceManagementContext { KakaVoiceRoomMusicSheet(music: .init(context: context)) }
            case .voiceExpressions:
                if let context = voiceManagementContext, seat.index > 0 {
                    KakaVoiceExpressionsSheet(context: context, seat: seat.index)
                }
            case .people:
                if let visit { KakaRoomAudienceSheet(room: current, visit: visit) }
            case .hostProfile:
                if let host = current.host { roomHostProfile(host) }
            case .messageHost:
                if let host = current.host {
                    KakaRoomSheet(title: host.name, locked: false, scrolls: false, portrait: host.portrait,
                                  safetyHost: host, safetySubject: "conversation") {
                        KakaNativeChatView(hostID: host.id, hostName: host.name, fillsConversation: true)
                    }
                }
            case .info:
                roomInfo
            case .share:
                KakaRoomSharing(text: "\(current.title) · Vava \(current.kind == .live ? "live" : "voice") room \(current.serverID)")
            }
        }
        .onChange(of: store.blockedMemberIDs) { _ in
            if let session = store.session?.token { applyMemberBlocks(session: session) }
        }
        .onChange(of: hideAfterConfirm) { hidden in
            if hidden, activeSheet == nil { store.back() }
        }
        .onChange(of: activeSheet) { sheet in
            if sheet == nil, hideAfterConfirm { store.back() }
        }
        .onChange(of: media.voiceLayoutRevision) { _ in
            guard room.kind == .voice, connected, let visit, runtime.owns(visit) else { return }
            seat = SeatStatus()
            seatInvite = nil
            seatRefreshFailed = false
            Task { await updateSeat("voiceSeat.status") }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background {
                if !roomLocked, connecting || connected { entryPending = true }
                stopConnection(preservingLiveVisit: true)
            }
        }
        .onDisappear { stopConnection() }
        .task(id: scenePhase) {
            guard waitingForEntry, !Task.isCancelled else { return }
            startConnection()
        }
        .task(id: current.host?.id) {
            await loadRoomFollow()
        }
        .task(id: watchingLiveVisit) {
            if let visit = watchingLiveVisit { await watchLiveEnding(visit) }
        }
        .task(id: reportingLiveVisit) {
            if let visit = reportingLiveVisit { await reportLiveEntry(visit) }
        }
    }

    @ViewBuilder
    private var roomGiftOverlay: some View {
        if scenePhase == .active, !isMinimized, !cleanLiveView, !showingLiveExit, let gift = roomGift {
            HStack(spacing: 8) {
                if let artwork = gift.artwork {
                    KakaRelayImage(url: artwork) { phase in
                        if let image = phase.image { image.resizable().scaledToFit() }
                    }
                    .frame(width: 30, height: 30)
                    .accessibilityHidden(true)
                }
                Text(verbatim: gift.label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(KakaTheme.ink)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .modifier(KakaControlSurface())
            .padding(.horizontal, 16)
            .padding(.top, 74)
            .transition(.opacity)
            .allowsHitTesting(false)
            .accessibilityAddTraits(.updatesFrequently)
        }
    }

    private struct LiveViewport: PreferenceKey {
        static var defaultValue: Anchor<CGRect>? { nil }
        static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
            value = nextValue() ?? value
        }
    }

    private var liveStage: some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            let compact = textSize >= .xxLarge || geometry.size.width < 370
            let inPK = connected && media.duel != nil
            let reservedHeight: CGFloat = inPK ? (compact ? 520 : 455) : (compact || !displayingLiveVideo ? 330 : 252)
            let chatHeight = min(158, height * 0.24, max(0, height - reservedHeight))
            VStack(spacing: 8) {
                liveHeader(compact: compact)
                if connected, let duel = media.duel { duelScore(duel) }
                liveSwitchRegion
                    .anchorPreference(key: LiveViewport.self, value: .bounds) { $0 }
                if !displayingLiveVideo {
                    liveConnectionStatus(compact: height < 330)
                    Spacer(minLength: 4)
                }
                if let visit, connected {
                    let announcement = height >= (inPK ? 680 : 430) ? liveAnnouncement : nil
                    if let announcement, !announcement.isEmpty {
                        liveAnnouncementCard(announcement)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    KakaNativeChatView(room: current, visit: visit, liveOverlayHeight: chatHeight,
                                       onGifts: { openGiftCatalog() }, onGiftSelected: { openGiftCatalog($0) },
                                       onRoomOptions: { activeSheet = .options },
                                       onMessageHost: current.host == nil ? nil : { activeSheet = .messageHost },
                                       isMinimized: isMinimized || cleanLiveView,
                                       controlsSuspended: showingLiveExit,
                                       stacksRoomDock: geometry.size.width < 330)
                        .id(visit)
                } else {
                    roomOptionsButton.frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .padding(.horizontal, geometry.size.width < 350 ? 12 : 16)
            .padding(.vertical, 8)
            .frame(maxWidth: 680, maxHeight: .infinity)
            .frame(maxWidth: .infinity)
            .opacity(isMinimized || cleanLiveView ? 0 : 1)
            .allowsHitTesting(!isMinimized && !cleanLiveView)
            .accessibilityHidden(isMinimized || cleanLiveView)
        }
        .foregroundStyle(KakaTheme.ink)
        .backgroundPreferenceValue(LiveViewport.self) { viewport in liveCanvas(viewport) }
        .overlay(alignment: .topTrailing) {
            if cleanLiveView {
                KakaRoomButton(title: "Show controls") { prefersCleanLiveView = false }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
            }
        }
        .overlay { if isMinimized { compactLiveControls } }
    }

    private var liveSwitchRegion: some View {
        Color.clear
            .frame(minHeight: 4, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 38).onEnded { gesture in
                let vertical = gesture.translation.height
                guard !isMinimized, activeSheet == nil, !showingLiveExit, abs(vertical) >= 60,
                      abs(vertical) > abs(gesture.translation.width) * 1.4 else { return }
                store.switchLiveRoom(from: room, forward: vertical < 0)
            })
            .accessibilityHidden(true)
    }

    private func openGiftCatalog(_ giftID: Int64? = nil) {
        selectedLiveGiftID = giftID
        activeSheet = .gifts
    }

    private var compactLiveControls: some View {
        ZStack(alignment: .topTrailing) {
            Button { onRestore?() } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Spacer(minLength: 0)
                    Text(media.duel != nil ? "PK" : (displayingLiveVideo ? "Live" : "Open live room"))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(KakaTheme.liveAccent)
                    Text(current.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(KakaTheme.ink)
                        .lineLimit(1)
                }
                .padding(9)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Restore live room, \(current.title)")
            .accessibilityValue(media.duel == nil ? "" : "PK")
            roomCloseButton(label: "Close mini player", action: exitRoom)
                .padding(3)
        }
    }

    private var liveAnnouncement: String? {
        if !current.description.isEmpty, current.description != current.title { return current.description }
        return current.topic == current.title ? nil : current.topic
    }

    private func liveAnnouncementCard(_ announcement: String) -> some View {
        Text(announcement)
            .font(.footnote.weight(.medium))
            .foregroundStyle(.white)
            .lineLimit(textSize.isAccessibilitySize ? 3 : 2)
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background(Color.black.opacity(reduceTransparency || contrast == .increased ? 1 : 0.57),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .frame(maxWidth: 305, alignment: .leading)
            .accessibilityLabel("Room announcement. \(announcement)")
    }

    private func liveVideoRect(in geometry: GeometryProxy, viewport: Anchor<CGRect>?) -> CGRect {
        let bounds = CGRect(origin: .zero, size: geometry.size)
        guard connected, media.duel != nil, !isMinimized else { return bounds }
        // Resolve the space between the header and chat in the renderer's own coordinates.
        let slot = viewport.map { geometry[$0].intersection(bounds) } ?? bounds
        let area = cleanLiveView || slot.height < 80 || slot.isNull ? bounds : slot
        let width = min(area.width, 720, area.height * 2.4)
        let height = min(area.height, width * 0.8)
        let top = cleanLiveView ? area.midY - height / 2 : area.minY
        return CGRect(x: area.midX - width / 2, y: top, width: width, height: height)
    }

    private func liveCanvas(_ viewport: Anchor<CGRect>?) -> some View {
        GeometryReader { geometry in
            let video = liveVideoRect(in: geometry, viewport: viewport)
            ZStack {
                KakaTheme.base
                if !displayingLiveVideo {
                    KakaNativeImage(asset: room.kind.art, remote: current.cover)
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped()
                    KakaTheme.base.opacity(0.55)
                }
                if connected {
                    KakaNativeVideo(media: media, showsDuel: media.duel != nil)
                        .frame(width: video.width, height: video.height)
                        .position(x: video.midX, y: video.midY)
                    if let duel = media.duel, !media.duelReady {
                        VStack(spacing: 8) {
                            KakaPortrait(url: duel.opponentAvatar, size: min(64, video.width * 0.22, video.height * 0.4))
                            if !isMinimized && video.height >= 120 {
                                Text("Connecting…").font(.caption).foregroundStyle(KakaTheme.muted)
                                    .lineLimit(1)
                            }
                        }
                        .frame(width: video.width / 2, height: video.height)
                        .background(KakaTheme.surface)
                        .position(x: video.midX + video.width / 4, y: video.midY)
                    }
                }
                LinearGradient(stops: [
                    .init(color: .black.opacity(0.70), location: 0),
                    .init(color: .black.opacity(0.46), location: 0.14),
                    .init(color: .clear, location: 0.28),
                    .init(color: .clear, location: 0.59),
                    .init(color: .black.opacity(0.74), location: 1),
                ], startPoint: .top, endPoint: .bottom)
                .opacity(cleanLiveView || (media.duel != nil && !isMinimized) ? 0 : 1)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipShape(RoundedRectangle(cornerRadius: isMinimized ? 15 : 0))
        }
        .ignoresSafeArea(isMinimized ? [] : .all)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func liveHeader(compact: Bool) -> some View {
        let background = Color.black.opacity(reduceTransparency || contrast == .increased ? 1 : 0.48)
        return VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: 8) {
                HStack(spacing: 0) {
                    liveHostCard
                    if !compact, let host = current.host { roomFollowButton(host) }
                }
                .background(background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                Spacer(minLength: 0)
                HStack(spacing: 0) {
                    if !compact { audienceTools }
                    leaveButton
                }
                .fixedSize()
                .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
                .background(reduceTransparency || contrast == .increased ? Color.black : Color.clear, in: Capsule())
            }
            if compact && (connected || followableHostID != nil) {
                HStack(spacing: 0) {
                    if let host = current.host { roomFollowButton(host) }
                    audienceTools
                }
                .background(background, in: Capsule())
            }
        }
    }

    @ViewBuilder
    private var liveHostCard: some View {
        if let host = current.host {
            Button { activeSheet = .hostProfile } label: { liveIdentity(host: host) }
                .buttonStyle(KakaRoomCardPressStyle())
                .accessibilityHint("Opens the host profile")
        } else {
            liveIdentity(host: nil)
        }
    }

    @ViewBuilder
    private var audienceTools: some View {
        if connected {
            KakaStageIconButton(title: "Live audience", artwork: "line-people.png") { activeSheet = .people }
            KakaStageIconButton(title: "Room ranking", artwork: "line-ranks.png") { activeSheet = .ranking }
        }
    }

    @ViewBuilder
    private func duelScore(_ duel: KakaRealtimeMedia.LiveDuel) -> some View {
        if let deadline = duel.countdownEndsAtUptime, scenePhase == .active {
            TimelineView(.periodic(from: Date(timeIntervalSince1970: 0), by: 1)) { _ in
                let seconds = max(0, Int((deadline - ProcessInfo.processInfo.systemUptime).rounded(.up)))
                duelScoreStrip(duel, remainingSeconds: seconds > 0 ? seconds : nil)
            }
        } else {
            duelScoreStrip(duel, remainingSeconds: nil)
        }
    }

    private func duelScoreStrip(_ duel: KakaRealtimeMedia.LiveDuel, remainingSeconds: Int?) -> some View {
        let host = duel.hostName.isEmpty ? (current.host?.name ?? current.title) : duel.hostName
        let opponent = duel.opponentName.isEmpty ? "Opponent" : duel.opponentName
        let clock = remainingSeconds.map { String(format: "%d:%02d", $0 / 60, $0 % 60) }
        return HStack(spacing: 0) {
            duelSide(name: host, score: duel.hostScore, isHost: true)
            VStack(spacing: 1) {
                Text("PK").font(.headline.weight(.heavy).italic())
                if let clock {
                    Text(verbatim: clock).font(.caption2.monospacedDigit().weight(.semibold))
                }
            }
            .padding(.horizontal, 10)
            .frame(minWidth: 54)
            .layoutPriority(1)
            duelSide(name: opponent, score: duel.opponentScore, isHost: false)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .background(KakaTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        // The native renderer always puts the current room on the physical left.
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
        .accessibilityValue(media.duelReady ? "Opponent live" : "Connecting to opponent")
    }

    private func duelSide(name: String, score: Int64?, isHost: Bool) -> some View {
        let accent = isHost ? KakaTheme.liveAccent : KakaTheme.voiceAccent
        return VStack(alignment: isHost ? .leading : .trailing, spacing: 1) {
            Text(verbatim: name).font(.caption.weight(.semibold))
            if let score {
                Text(score.formatted()).font(.headline.monospacedDigit().weight(.heavy))
                    .foregroundStyle(accent)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: 46, alignment: isHost ? .leading : .trailing)
        .background(accent.opacity(0.15))
    }

    private var roomOptionsButton: some View {
        KakaStageIconButton(title: "Room options", artwork: "line-more.png", floating: true) { activeSheet = .options }
    }

    private var leaveButton: some View {
        KakaStageIconButton(title: room.kind == .live ? "Leave live room" : "Leave voice room",
                            artwork: "line-close.png") {
            if room.kind == .live, connected, onMinimize != nil {
                minutesToReward = nil
                showingLiveExit = true
            } else {
                exitRoom()
            }
        }
    }

    private func roomCloseButton(label: String, action: @escaping () -> Void) -> some View {
        KakaStageIconButton(title: label, artwork: "line-close.png", floating: true, action: action)
    }

    private var liveExitOptions: some View {
        ZStack {
            Color.black.opacity(0.61).ignoresSafeArea().accessibilityHidden(true)
            GeometryReader { geometry in
                ScrollView {
                    liveExitCard
                        .frame(maxWidth: 360)
                        .padding(16)
                        .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                }
            }
        }
        .onAppear {
            store.setSheet(liveExitID, presented: true)
            liveExitHeadingFocused = true
        }
        .onDisappear {
            liveExitHeadingFocused = false
            store.setSheet(liveExitID, presented: false)
        }
    }

    private var liveExitCard: some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                if let portrait = current.host?.portrait ?? current.cover, !textSize.isAccessibilitySize {
                    KakaPortrait(url: portrait, size: 54)
                        .padding(2)
                        .background(KakaTheme.surface, in: Circle())
                }
                Text(current.host?.name ?? current.title)
                    .font(.headline)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                roomCloseButton(label: "Keep watching") { showingLiveExit = false }
            }
            .padding(16)
            .background(KakaTheme.base)
            VStack(alignment: .leading, spacing: 12) {
                KakaSectionHeading("Leave live room?")
                    .accessibilityFocused($liveExitHeadingFocused)
                if connected && onMinimize != nil {
                    Text("Keep watching in a small player while you browse.")
                        .font(.subheadline)
                        .foregroundStyle(KakaTheme.muted)
                }
                if let minutesToReward {
                    HStack(spacing: 8) {
                        KakaGlyph("gift", size: 20)
                        Text("\(minutesToReward) min until your next watch reward")
                            .font(.subheadline.weight(.medium))
                    }
                    .foregroundStyle(KakaTheme.liveAccent)
                    .accessibilityElement(children: .combine)
                }
                if connected, let onMinimize {
                    liveExitChoice("Minimize player", artwork: "line-minimize.png", emphasized: true) {
                        showingLiveExit = false
                        onMinimize()
                    }
                }
                liveExitChoice("Exit room", artwork: "line-close.png", emphasized: false, action: exitRoom)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(18)
        }
        .foregroundStyle(KakaTheme.ink)
        .background(KakaTheme.surface, in: shape)
        .clipShape(shape)
        .environment(\.colorScheme, .light)
        .accessibilityElement(children: .contain)
    }

    private func liveExitChoice(_ title: String, artwork: String, emphasized: Bool,
                                action: @escaping () -> Void) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return Button(action: action) {
            HStack(spacing: 7) {
                KakaNativeImage(asset: artwork)
                    .scaledToFit()
                    .frame(width: 25, height: 25)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.body.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
            .padding(.vertical, 8)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(emphasized ? Color.white : KakaTheme.ink)
            .background(emphasized ? KakaTheme.accent : KakaTheme.base, in: shape)
            .contentShape(shape)
        }
        .buttonStyle(KakaRoomCardPressStyle())
    }

    private func applyMemberBlocks(session: UUID) {
        guard store.session?.token == session else { return }
        if let host = current.host, store.blockedMemberIDs.contains(host.id) {
            stopConnection()
            exitRoom()
            return
        }
        guard connected, let visit, runtime.owns(visit) else { return }
        do {
            try media.applyMemberBlocks(store.blockedMemberIDs, roomID: room.serverID, session: session)
        } catch {
            stopConnection()
            connectionError = "Couldn’t apply your block settings. Reconnect to try again."
        }
    }

    private func exitRoom() {
        showingLiveExit = false
        activeSheet = nil
        if let onClose { onClose() }
        else { store.back() }
    }

    @ViewBuilder
    private func roomFollowButton(_ host: KakaNativeHost) -> some View {
        if followableHostID == host.id {
            let followed = store.followedIDs.contains(host.id)
            KakaStageIconButton(title: followed ? "Following" : "Follow host",
                                artwork: followed ? "line-check.png" : "line-follow.png",
                                accent: followed ? nil : (room.kind == .live ? KakaTheme.liveAccent : KakaTheme.voiceAccent)) {
                Task { await toggleRoomFollow(host) }
            }
            .disabled(changingFollow)
            .opacity(changingFollow ? 0.56 : 1)
            .accessibilityAddTraits(followed ? .isSelected : [])
            .accessibilityHint(followed ? "Unfollows this host" : "Follows this host")
        }
    }

    private func roomHostProfile(_ host: KakaNativeHost) -> some View {
        KakaRoomSheet(title: "Host profile", locked: false, art: roomArt, safetyHost: host) {
            KakaProfileIdentity(portrait: host.portrait, name: host.name, style: host.style, bio: host.bio, cover: current.cover, profileID: host.id) {
                roomFollowButton(host)
                    .background(KakaTheme.base.opacity(0.8), in: Circle())
            }
            roomQuickGrid(count: room.kind == .live ? 3 : 2) {
                roomQuickAction("Message", artwork: "line-chat.png") { activeSheet = .messageHost }
                if room.kind == .live {
                    roomQuickAction("Gift wall", artwork: "line-gift.png") { activeSheet = .giftWall }
                }
                roomQuickAction("Full profile", artwork: "line-profile.png") {
                    activeSheet = nil
                    store.open(.host(host))
                }
            }
        }
        .modifier(VavaSheetPresentation())
    }

    private func loadRoomFollow() async {
        followableHostID = nil
        guard let host = current.host, let session = store.session?.token else { return }
        do {
            let blocked = try await store.request("creator.blocked", ["userID": host.id])
            guard blocked as? Bool == false, !Task.isCancelled, store.session?.token == session else { return }
            try await store.loadFollowing()
            guard !Task.isCancelled, current.host?.id == host.id, store.session?.token == session else { return }
            followableHostID = host.id
        } catch {
            // Keep the action out of the room header when relationship state can't be verified.
        }
    }

    private func toggleRoomFollow(_ host: KakaNativeHost) async {
        guard !changingFollow, followableHostID == host.id, let session = store.session?.token else { return }
        changingFollow = true
        defer { changingFollow = false }
        do {
            try await store.toggleFollow(host)
        } catch {
            if store.session?.token == session { store.notify(store.message(error)) }
        }
    }

    private func liveIdentity(host: KakaNativeHost?) -> some View {
        let name = host?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let headline = name.isEmpty || name == "Host" ? current.title : name
        return HStack(spacing: 8) {
            if let host, !textSize.isAccessibilitySize {
                KakaPortrait(url: host.portrait, size: 34)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: headline)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(textSize.isAccessibilitySize ? 2 : 1)
                if displayingLiveVideo {
                    HStack(spacing: 5) {
                        KakaNativeImage(asset: "line-signal.png")
                            .scaledToFit()
                            .frame(width: 14, height: 14)
                            .accessibilityHidden(true)
                            .foregroundStyle(KakaTheme.liveAccent)
                        Text(media.duel == nil ? "LIVE" : "PK")
                            .font(.caption2.bold())
                            .foregroundStyle(KakaTheme.liveAccent)
                        if let viewers = current.viewers, viewers > 0 {
                            Text(viewers.formatted())
                                .font(.caption2.weight(.medium).monospacedDigit())
                                .foregroundStyle(KakaTheme.ink.opacity(0.84))
                                .lineLimit(1)
                                .accessibilityLabel("\(viewers.formatted()) watching")
                        }
                        if headline != current.title {
                            Text(verbatim: current.title).font(.caption2).lineLimit(1)
                                .foregroundStyle(KakaTheme.ink.opacity(0.88))
                                .layoutPriority(-1)
                        }
                    }
                } else if headline != current.title {
                    Text(verbatim: current.title).font(.caption2).foregroundStyle(KakaTheme.muted).lineLimit(1)
                }
            }
            .multilineTextAlignment(.leading)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func liveConnectionStatus(compact: Bool) -> some View {
        VStack(spacing: 8) {
            if !compact && (openingConnection || connected) {
                KakaRhythmProgress(title: "Loading live video").accessibilityHidden(true)
            }
            Text(liveConnectionTitle)
                .font(compact ? .subheadline.weight(.semibold) : .headline)
                .accessibilityAddTraits(.updatesFrequently)
            if !connectionError.isEmpty {
                Text(connectionError).font(.footnote).foregroundStyle(KakaTheme.muted)
            }
            if !openingConnection && !connected {
                KakaRoomButton(title: connectionTitle, asset: room.kind.actionArt) { startConnection() }
            }
        }
        .multilineTextAlignment(.center)
        .padding(compact ? 10 : 16)
        .background(.black.opacity(0.60), in: RoundedRectangle(cornerRadius: 18))
        .frame(maxWidth: 360)
    }

    private var roomArt: VavaSheetArt { room.kind == .live ? .live : .voice }
    private var utilityTint: Color { room.kind == .live ? KakaTheme.liveAccent : KakaTheme.voiceAccent }

    private var roomOptions: some View {
        KakaRoomSheet(title: current.title, locked: false, art: roomArt,
                      subtitle: current.format.isEmpty ? "Room options" : current.format + " · Room options",
                      portrait: current.cover ?? current.host?.portrait) {
            roomQuickActions
            roomUtilitySection("Room safety") { safetyActions }
            if room.kind == .live {
                if connected || connecting || hasAdjacentLiveRoom {
                    roomUtilitySection("Playback") {
                        if connected { liveQualityOptions }
                        if displayingLiveVideo {
                            roomUtilityRow("Hide controls", artwork: "line-more.png") {
                                prefersCleanLiveView = true
                                activeSheet = nil
                            }
                        }
                        adjacentRoomButton(forward: false)
                        adjacentRoomButton(forward: true)
                        if connected || connecting { stopRoomUtilityRow }
                    }
                }
            } else if voiceManagementContext != nil || connected || connecting {
                roomUtilitySection("Room audio") {
                    if let context = voiceManagementContext {
                        roomUtilityRow("Room music", artwork: "line-voice.png") { activeSheet = .voiceMusic }
                        if context.state(in: store)?.hasRoomIdentity == true {
                            roomUtilityRow("Invite people", artwork: "line-people.png") { activeSheet = .voiceInvite }
                        }
                        KakaVoiceManagementOption(context: context) { activeSheet = .voiceManagement }
                            .padding(.horizontal, 8)
                    }
                    if connected || connecting { stopRoomUtilityRow }
                }
            }
            if connected, visit != nil {
                roomUtilityRow(room.kind == .voice ? "Programs & activities" : "Live activity",
                               artwork: "line-ranks.png") { activeSheet = .roomActivity }
            }
            roomUtilitySection("Your library") { personalActions }
        }
        .modifier(VavaSheetPresentation())
    }

    private var hasAdjacentLiveRoom: Bool {
        store.adjacentLiveRoom(to: room, forward: false) != nil || store.adjacentLiveRoom(to: room, forward: true) != nil
    }

    private var stopRoomUtilityRow: some View {
        roomUtilityRow(connectionTitle, artwork: "line-stop.png") {
            activeSheet = nil
            stopConnection()
        }
    }

    private var roomQuickActions: some View {
        let thirdAction = room.kind == .voice ? current.host != nil : connected
        return roomQuickGrid(count: thirdAction ? 3 : 2) {
            roomQuickAction("Room info", artwork: "line-info.png") { activeSheet = .info }
            roomQuickAction("Share room", artwork: "line-share.png") { activeSheet = .share }
            if room.kind == .voice, current.host != nil {
                roomQuickAction("Message host", artwork: "line-chat.png") { activeSheet = .messageHost }
            }
            if room.kind == .live, connected {
                roomQuickAction("Gift wishlist", artwork: "line-gift.png") { activeSheet = .wishlist }
            }
        }
    }

    private var roomSummary: some View {
        HStack(spacing: 12) {
            if !textSize.isAccessibilitySize, let cover = current.cover {
                KakaRoomArt(asset: room.kind.art, remote: cover, ratio: 1)
                    .frame(width: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(current.title)
                    .font(.headline)
                    .lineLimit(textSize.isAccessibilitySize ? nil : 3)
                    .fixedSize(horizontal: false, vertical: true)
                Text(current.format)
                    .font(.footnote)
                    .foregroundStyle(KakaTheme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func roomQuickGrid<Items: View>(count: Int, @ViewBuilder items: () -> Items) -> some View {
        let column = GridItem(.flexible(minimum: 0), spacing: 8, alignment: .top)
        return LazyVGrid(columns: Array(repeating: column, count: textSize >= .xxLarge ? 1 : count),
                         spacing: 8, content: items)
    }

    private func roomQuickAction(_ title: String, artwork: String, action: @escaping () -> Void) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return Button(action: action) {
            VStack(spacing: 7) {
                KakaNativeImage(asset: artwork)
                    .scaledToFit()
                    .frame(width: 21, height: 21)
                    .foregroundStyle(utilityTint)
                    .frame(width: 38, height: 38)
                    .background(utilityTint.opacity(0.1), in: Circle())
                    .accessibilityHidden(true)
                Text(title)
                    .font(.footnote.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(KakaTheme.surface, in: shape)
            .contentShape(shape)
        }
        .buttonStyle(KakaRoomCardPressStyle())
    }

    private func roomUtilitySection<Items: View>(_ title: String, @ViewBuilder items: () -> Items) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 2, content: items)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
        }
    }

    private func roomUtilityRow(_ title: String, artwork: String? = nil, selected: Bool = false,
                                action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let artwork {
                    KakaNativeImage(asset: artwork)
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .foregroundStyle(utilityTint)
                        .frame(width: 30, height: 30)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                KakaNativeImage(asset: selected ? "line-check.png" : "line-next.png")
                    .scaledToFit()
                    .frame(width: 14, height: 14)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 4)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaRoomCardPressStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var liveQualityOptions: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Video quality")
                .font(.subheadline.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            KakaRoomActionGroup {
                ForEach(KakaRealtimeMedia.LiveQuality.allCases) { quality in
                    let selected = media.liveQuality == quality
                    Button {
                        guard let visit, runtime.owns(visit), let session = store.session?.token else { return }
                        media.setLiveQuality(quality, roomID: room.serverID, session: session)
                    } label: {
                        HStack(spacing: 5) {
                            if selected { KakaGlyph("check", size: 16) }
                            Text(quality.title)
                        }
                        .font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(selected ? KakaTheme.liveAccent : KakaTheme.ink)
                        .background(selected ? KakaTheme.liveAccent.opacity(0.13) : KakaTheme.base,
                                    in: RoundedRectangle(cornerRadius: 11))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(KakaRoomCardPressStyle())
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            Text("Data Saver uses a lower-quality stream when the broadcaster provides one.")
                .font(.caption)
                .foregroundStyle(KakaTheme.muted)
        }
        .padding(8)
    }

    @ViewBuilder
    private func adjacentRoomButton(forward: Bool) -> some View {
        if store.adjacentLiveRoom(to: room, forward: forward) != nil {
            roomUtilityRow(forward ? "Next live" : "Previous live", artwork: "line-live.png") {
                activeSheet = nil
                store.switchLiveRoom(from: room, forward: forward)
            }
        }
    }

    private var roomInfo: some View {
        KakaRoomSheet(title: "Room info", locked: false, art: roomArt) {
            roomSummary
            Text("Room \(current.serverID)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(KakaTheme.muted)
                .textSelection(.enabled)
            roomDescription
            KakaStudioButton(title: "Share room", icon: "line-share.png", emphasis: true) { activeSheet = .share }
        }
        .modifier(VavaSheetPresentation())
    }

    private var voiceRoom: some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            let gutter: CGFloat = geometry.size.width < 350 ? 12 : 16
            let contentWidth = max(1, min(680, geometry.size.width) - gutter * 2)
            let roomForChat = min(150, height * 0.23, max(0, height - (textSize.isAccessibilitySize ? 385 : 300)))
            VStack(spacing: 0) {
                voiceHeader
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if connected {
                            voiceStage(width: contentWidth)
                        } else {
                            voiceConnectionControls
                        }
                        if !connectionError.isEmpty {
                            Text(connectionError)
                                .font(.subheadline)
                                .foregroundStyle(KakaTheme.muted)
                                .accessibilityAddTraits(.updatesFrequently)
                        }
                        practiceControls
                    }
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                if let visit, connected {
                    VStack(alignment: .leading, spacing: 7) {
                        KakaNativeChatView(room: room, visit: visit, liveOverlayHeight: roomForChat,
                                           onGifts: { openVoiceGifts() },
                                           showsQuickReplies: true)
                            .id(visit)
                        if let invite = seatInvite {
                            invitationControls(invite)
                        }
                        KakaGlassGroup {
                            KakaRoomActionGroup { voiceSeatButtons }
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .padding(.top, 8)
                    .layoutPriority(1)
                }
            }
            .padding(.horizontal, gutter)
            .padding(.vertical, 8)
            .frame(maxWidth: 680, maxHeight: .infinity)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(KakaTheme.ink)
        .background { voiceCanvas }
    }

    private var voiceCanvas: some View {
        GeometryReader { geometry in
            let background: URL? = store.session.flatMap { session in
                guard connected, let visit, runtime.owns(visit) else { return nil }
                return media.voiceBackground(roomID: room.serverID, session: session.token)
            }
            // Give the room its own colour while retaining a quiet, legible mic and chat area.
            let custom: URL? = background.flatMap { KakaNativeImage.canDisplay($0) ? $0 : nil }
            if !reduceTransparency, contrast != .increased, let url = custom ?? current.cover,
               KakaNativeImage.canDisplay(url) {
                KakaRelayImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
                            .clipped()
                            .blur(radius: custom == nil ? 32 : 0, opaque: true)
                            .overlay {
                                LinearGradient(colors: [
                                    KakaTheme.base.opacity(0.90),
                                    KakaTheme.base.opacity(0.80),
                                    KakaTheme.base.opacity(0.87),
                                    KakaTheme.base
                                ], startPoint: .top, endPoint: .bottom)
                            }
                    }
                }
            }
        }
        .background(KakaTheme.base)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var roomDescription: some View {
        VStack(alignment: .leading, spacing: 6) {
            if current.topic != current.title {
                Text(current.topic).font(.headline)
            }
            if !current.description.isEmpty {
                Text(current.description).font(.subheadline).foregroundStyle(KakaTheme.muted)
            }
        }
    }

    private var voiceHeader: some View {
        HStack(spacing: 8) {
            HStack(spacing: 9) {
                if !textSize.isAccessibilitySize {
                    KakaNativeImage(asset: room.kind.art, remote: current.cover)
                        .scaledToFill()
                        .frame(width: 42, height: 42)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(current.title)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(textSize.isAccessibilitySize ? 3 : 2)
                        .accessibilityAddTraits(.isHeader)
                    HStack(spacing: 5) {
                        if connected && !textSize.isAccessibilitySize {
                            KakaNativeImage(asset: "line-voice.png")
                                .scaledToFit().frame(width: 14, height: 14)
                                .accessibilityHidden(true)
                        }
                        Text(voiceStatus).font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(connected ? KakaTheme.voiceAccent : KakaTheme.muted)
                    .accessibilityAddTraits(.updatesFrequently)
                }
            }
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 0) {
                KakaStageIconButton(title: "Room options", artwork: "line-more.png") { activeSheet = .options }
                leaveButton
            }
            .kakaGlass(Capsule())
        }
        .padding(.bottom, 5)
        .overlay(alignment: .bottom) { KakaTheme.line.frame(height: 0.5).allowsHitTesting(false) }
    }

    private var voiceStatus: String {
        if connected {
            if let position = seat.queuePosition { return "Seat queue · \(position)" }
            if seat.queued { return "Waiting for a seat" }
            if seat.index == 0 { return media.voiceAudioEnabled ? "Listening" : "Room audio muted" }
            if seatRefreshFailed { return "Seat status unavailable" }
            return seat.microphone ? "Microphone on" : "Microphone muted"
        }
        if openingConnection { return "Connecting" }
        if roomLocked { return "Password required" }
        return current.format
    }

    private func voiceStage(width: CGFloat) -> some View {
        let occupied = seat.stage?.filter { $0.occupant != nil } ?? []
        let unoccupied = seat.stage?.filter { $0.occupant == nil } ?? []
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                voiceStageToolbar
                if occupied.isEmpty, let host = current.host {
                    voiceHostCard(host, prominent: true)
                }
                if !occupied.isEmpty {
                    voiceSpeakers(occupied, width: max(1, width - 24))
                }
                if !unoccupied.isEmpty {
                    let minimum: CGFloat = textSize.isAccessibilitySize ? 112 : 59
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: minimum), spacing: 7, alignment: .top)], spacing: 7) {
                        ForEach(unoccupied) { voiceSeatTile($0) }
                    }
                }
                if seatRefreshFailed || seat.stage == nil {
                    Text(seatRefreshFailed ? "Couldn’t refresh seats. Retrying…" : "Loading seats…")
                        .font(.footnote)
                        .foregroundStyle(KakaTheme.muted)
                } else if occupied.isEmpty && unoccupied.isEmpty {
                    Text("No mic seats available.")
                        .font(.footnote)
                        .foregroundStyle(KakaTheme.muted)
                }
                if !occupied.isEmpty, let host = current.host {
                    Divider().overlay(KakaTheme.line).accessibilityHidden(true)
                    voiceHostCard(host, prominent: false)
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(KakaTheme.surface.opacity(reduceTransparency ? 1 : 0.82),
                        in: RoundedRectangle(cornerRadius: 24, style: .continuous))

            if !media.voiceAnnouncement.isEmpty {
                voiceAnnouncementCard
            }
        }
    }

    private var voiceStageToolbar: some View {
        KakaRoomActionGroup {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                KakaSectionHeading("Stage")
                if let stage = seat.stage, !stage.isEmpty, !seatRefreshFailed {
                    // Count the same seats as the two grids. Only audio seats accept mic requests.
                    let occupied = stage.filter { $0.occupant != nil }.count
                    Text("\(occupied)/\(stage.count)")
                        .font(.caption.monospacedDigit().weight(.bold))
                        .foregroundStyle(KakaTheme.voiceAccent)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(KakaTheme.voiceAccent.opacity(0.09), in: Capsule())
                        .accessibilityLabel("\(occupied) of \(stage.count) seats occupied")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 0) {
                KakaStageIconButton(title: media.voiceAudioEnabled ? "Mute room audio" : "Unmute room audio",
                                    artwork: "line-voice.png",
                                    accent: media.voiceAudioEnabled ? KakaTheme.voiceAccent : nil) { toggleVoiceAudio() }
                    .accessibilityValue(media.voiceAudioEnabled ? "Audio on" : "Audio muted")
                KakaStageIconButton(title: "Room ranking", artwork: "line-ranks.png") { activeSheet = .ranking }
                KakaStageIconButton(title: "Online chat participants", artwork: "line-people.png") {
                    activeSheet = .people
                }
            }
            .padding(.horizontal, 3)
            .kakaGlass(Capsule())
        }
    }

    private func voiceHostCard(_ host: KakaNativeHost, prominent: Bool) -> some View {
        Button { activeSheet = .hostProfile } label: {
            HStack(spacing: 8) {
                KakaPortrait(url: host.portrait, size: prominent ? 60 : 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(host.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                    if host.name != "Host" {
                        Text("Room host").font(.caption2).foregroundStyle(KakaTheme.muted)
                    }
                }
                Spacer(minLength: 4)
                if let tempo {
                    Text("\(tempo) BPM")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(KakaTheme.accent)
                }
                KakaNativeImage(asset: "line-next.png")
                    .scaledToFit()
                    .frame(width: 13, height: 13)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, prominent ? 10 : 5)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the host profile")
    }

    private var voiceAnnouncementCard: some View {
        let shape = RoundedRectangle(cornerRadius: 15, style: .continuous)
        return Button {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) { voiceAnnouncementExpanded.toggle() }
        } label: {
            HStack(alignment: .top, spacing: 9) {
                KakaNativeImage(asset: "line-chat.png")
                    .scaledToFit()
                    .frame(width: 26, height: 26)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Room announcement")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(KakaTheme.voiceAccent)
                    Text(media.voiceAnnouncement)
                        .font(.subheadline)
                        .foregroundStyle(KakaTheme.ink)
                        .lineLimit(voiceAnnouncementExpanded ? nil : 2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                KakaNativeImage(asset: "line-next.png")
                    .scaledToFit()
                    .frame(width: 14, height: 14)
                    .rotationEffect(.degrees(voiceAnnouncementExpanded ? (layoutDirection == .rightToLeft ? -90 : 90) : 0))
                    .padding(.top, 6)
                    .accessibilityHidden(true)
            }
            .padding(11)
            .frame(minHeight: 44, alignment: .leading)
            .background(KakaTheme.surface.opacity(0.95), in: shape)
            .contentShape(shape)
        }
        .buttonStyle(KakaRoomCardPressStyle())
        .accessibilityValue(voiceAnnouncementExpanded ? "Expanded" : "Collapsed")
    }

    private var hasVoiceGifts: Bool {
        guard let visit, runtime.owns(visit), connected, let session = store.session?.token else { return false }
        return media.isVoiceGiftAudience(roomID: room.serverID, session: session)
    }

    private func openVoiceGifts(for user: Int64? = nil) {
        guard hasVoiceGifts else {
            store.notify("Reconnect to the room to open gifts.")
            return
        }
        voiceGiftTarget = user
        activeSheet = .voiceGifts
    }

    private func voiceSpeakers(_ positions: [KakaRealtimeMedia.VoiceStageSeat], width: CGFloat) -> some View {
        let maximumColumns = textSize.isAccessibilitySize ? (width < 340 ? 1 : 2) : (width < 276 ? 2 : width >= 510 ? 4 : 3)
        let columnCount = max(1, min(positions.count, maximumColumns))
        let tileWidth = min(230, max(1, (width - CGFloat(columnCount - 1) * 7) / CGFloat(columnCount)))
        let columns = Array(repeating: GridItem(.flexible(minimum: 0), spacing: 7, alignment: .top), count: columnCount)
        return LazyVGrid(columns: columns, spacing: 7) {
            ForEach(positions) { position in
                voiceSpeaker(position, width: tileWidth)
            }
        }
    }

    private func voiceSpeaker(_ position: KakaRealtimeMedia.VoiceStageSeat, width: CGFloat) -> some View {
        let mine = position.index == seat.index || position.occupant == store.session?.userID
        let blocked = position.occupant.map { store.blockedMemberIDs.contains($0) } == true
        let host = current.host.flatMap { $0.id == position.occupant ? $0 : nil }
        let memberName = position.name.isEmpty ? host?.name ?? "" : position.name
        let name = mine ? "You" : (memberName.isEmpty ? "Seat \(position.index)" : memberName)
        let microphone: Bool? = position.audioSeat ? (mine ? seat.microphone : position.microphoneEnabled) : nil
        let status = microphone.map { $0 ? "Mic on" : "Muted" }
        let side = min(64, max(1, width - 12))
        let canGift = !mine && !blocked && hasVoiceGifts
        return VStack(spacing: 2) {
            if blocked {
                KakaGlyph("stop", size: 24).foregroundStyle(KakaTheme.muted)
                    .frame(width: side, height: side).background(KakaTheme.control, in: Circle())
                Text("Blocked").font(.caption.weight(.semibold))
                    .foregroundStyle(KakaTheme.muted).frame(minHeight: 44)
            } else {
                let face = speakerPortrait(position, side: side, host: host, memberName: memberName,
                                           microphone: microphone, mine: mine, canGift: canGift)
                if canGift, let user = position.occupant {
                    Button { openVoiceGifts(for: user) } label: { face.contentShape(Circle()) }
                        .buttonStyle(KakaPressStyle())
                        .accessibilityLabel("Send a gift to \(name)")
                } else {
                    face
                }
                if !mine, let id = position.occupant {
                    VavaSafetyButton(userID: id, name: name, context: "Party seat #\(position.index)",
                                     roomID: room.serverID, portrait: position.portrait ?? host?.portrait,
                                     caption: status ?? "On stage")
                        .id(id)
                } else {
                    VStack(spacing: 2) {
                        Text(name).font(.caption.bold())
                        if let status { Text(status).font(.caption2).foregroundStyle(KakaTheme.voiceAccent) }
                    }.frame(minHeight: 44)
                }
            }
        }
        .multilineTextAlignment(.center)
        .frame(width: width)
    }

    private func speakerPortrait(_ position: KakaRealtimeMedia.VoiceStageSeat, side: CGFloat, host: KakaNativeHost?,
                                 memberName: String, microphone: Bool?, mine: Bool, canGift: Bool) -> some View {
        ZStack {
            if let portrait = position.portrait ?? host?.portrait {
                KakaPortrait(url: portrait, size: side)
            } else {
                Text(memberName.isEmpty ? position.index.formatted() : String(memberName.prefix(1)))
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(KakaTheme.accent)
                    .accessibilityHidden(true)
            }
        }
        .frame(width: side, height: side)
        .background(KakaTheme.control)
        .clipShape(Circle())
        .overlay {
            if microphone == true || mine {
                Circle().strokeBorder(microphone == true ? KakaTheme.voiceAccent : KakaTheme.accent, lineWidth: 2)
                    .allowsHitTesting(false)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if canGift {
                KakaGlyph("gift", size: 14)
                    .foregroundStyle(KakaTheme.base)
                    .frame(width: 25, height: 25)
                    .background(KakaTheme.liveAccent, in: Circle())
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: microphone)
        .overlay {
            if let expression = seatExpressions[position.index], expression.user == position.occupant {
                KakaVoiceExpressionArtwork(expression: expression.item)
                    .id(expression.id)
                    .frame(width: side, height: side)
                    .allowsHitTesting(false)
                    .accessibilityLabel(expression.item.name.isEmpty ? "Seat expression" : expression.item.name)
            }
        }
    }

    @ViewBuilder
    private func voiceSeatTile(_ position: KakaRealtimeMedia.VoiceStageSeat) -> some View {
        if !position.audioSeat || position.locked {
            voiceSeatBadge(position)
                .accessibilityLabel(position.locked ? "Seat \(position.index), locked" : "Video seat unavailable")
        } else {
            Button {
                let operation = seat.index > 0 ? "voiceSeat.move" : "voiceSeat.take"
                Task { await updateSeat(operation, requestedSeat: position.index) }
            } label: {
                voiceSeatBadge(position)
                    .contentShape(Rectangle())
            }
            .buttonStyle(KakaRoomCardPressStyle())
            .disabled(!media.presenceReady || seat.queued || updatingSeat || seatRefreshFailed)
            .accessibilityLabel(seat.index > 0 ? "Move to seat \(position.index)" : "Request seat \(position.index)")
        }
    }

    private func voiceSeatBadge(_ position: KakaRealtimeMedia.VoiceStageSeat) -> some View {
        let available = position.audioSeat && !position.locked
        let label = position.locked ? "\(position.index) · Locked" : (available ? "Seat \(position.index)" : "Unavailable")
        return VStack(spacing: 5) {
            KakaNativeImage(asset: available ? "line-mic.png" : "line-seat.png")
                .scaledToFit()
                .frame(width: 23, height: 23)
                .foregroundStyle(available ? KakaTheme.voiceAccent : KakaTheme.muted)
                .frame(width: 46, height: 46)
                .background(available ? KakaTheme.voiceAccent.opacity(0.12) : KakaTheme.control, in: Circle())
                .accessibilityHidden(true)
            Text(label)
                .font(.caption2.weight(.semibold).monospacedDigit())
                .foregroundStyle(available ? KakaTheme.ink : KakaTheme.muted)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 3)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: 60)
        .accessibilityElement(children: .combine)
    }

    private var voiceConnectionControls: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return VStack(alignment: .leading, spacing: 10) {
            if roomLocked, !connected {
                Label {
                    Text("Password required")
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    KakaNativeImage(asset: "line-voice.png")
                        .scaledToFit()
                        .frame(width: 30, height: 30)
                        .accessibilityHidden(true)
                }
                SecureField("Room password", text: $enteredPassword)
                    .textContentType(.password)
                    .submitLabel(.go)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 46)
                    .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(KakaTheme.voiceAccent.opacity(0.23))
                            .allowsHitTesting(false)
                    }
                    .accessibilityLabel("Room password")
                    .disabled(connecting)
                    .onSubmit { startConnection() }
            }
            if openingConnection {
                HStack(spacing: 10) {
                    KakaRhythmProgress(title: "Connecting").accessibilityHidden(true)
                    Text("Connecting to room audio…")
                        .font(.subheadline).foregroundStyle(KakaTheme.muted)
                }
            }
            if !waitingForEntry {
                KakaRoomButton(title: connectionTitle, asset: connected || connecting ? "line-stop.png" : room.kind.actionArt,
                               selected: connected) {
                    if connected || connecting { stopConnection() }
                    else { startConnection() }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KakaTheme.surface, in: shape)
    }

    private var connectionTitle: String {
        if connecting { return "Cancel" }
        if connected { return room.kind == .live ? "Stop watching" : "Leave audio" }
        if roomLocked { return "Join room" }
        if !connectionError.isEmpty { return room.kind == .live ? "Retry live" : "Retry audio" }
        return room.kind == .live ? "Resume live" : "Resume audio"
    }

    private func invitationControls(_ invite: (id: String, seat: Int64)) -> some View {
        let available = media.presenceReady && seat.stage?.contains {
            $0.index == invite.seat && $0.audioSeat && $0.occupant == nil && !$0.locked
        } == true
        return KakaRoomActionGroup {
            Text(available ? "Join mic \(invite.seat)?" : "Seat \(invite.seat) isn’t available for audio.")
            if available {
                KakaRoomButton(title: "Accept", asset: "line-seat.png") { Task { await respond(invite, accept: true) } }
            }
            KakaRoomButton(title: "Decline") { Task { await respond(invite, accept: false) } }
        }.disabled(answeringInvite || updatingSeat)
    }

    private func respond(_ invite: (id: String, seat: Int64), accept: Bool) async {
        guard !answeringInvite, seatInvite?.id == invite.id, let context = voiceManagementContext,
              let state = context.state(in: store), state.hasRoomIdentity else { return }
        if accept {
            guard media.presenceReady, seat.stage?.contains(where: {
                $0.index == invite.seat && $0.audioSeat && $0.occupant == nil && !$0.locked
            }) == true else { return }
        }
        answeringInvite = true
        defer { answeringInvite = false }
        do {
            let result = try await store.request(.partySeatRespondInvite(roomId: context.roomID, yxRoomId: state.messagingRoom,
                seatIndex: Int(invite.seat), inviteId: invite.id, action: accept ? 1 : 2, roomTempId: state.templateID))
            guard result as? Bool == true else { throw KakaAccountStore.Failure.rejected }
            if context == voiceManagementContext { await updateSeat("voiceSeat.status") }
        } catch { connectionError = store.message(error) }
        if seatInvite?.id == invite.id { seatInvite = nil }
    }

    @ViewBuilder
    private var voiceSeatButtons: some View {
        let entering = seat.index == 0 && !seat.queued
        let joinTitle = media.presenceReady ? "Take a seat" : (media.presenceUnavailable ? "Listen only" : "Connecting…")
        Button {
            let operation = seat.index > 0 ? "voiceSeat.leave" : seat.queued ? "voiceSeat.withdraw" : "voiceSeat.take"
            Task { await updateSeat(operation) }
        } label: {
            HStack(spacing: 8) {
                KakaNativeImage(asset: "line-seat.png")
                    .scaledToFit().frame(width: 21, height: 21).accessibilityHidden(true)
                Text(seat.index > 0 ? "Leave seat" : seat.queued ? "Leave queue" : joinTitle)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(entering ? KakaTheme.base : KakaTheme.ink)
            .padding(.horizontal, 18)
            .frame(minHeight: 44)
            .contentShape(Capsule())
            .kakaGlass(Capsule(), tint: entering ? KakaTheme.voiceAccent : nil, interactive: true)
        }
        .buttonStyle(.plain)
        .disabled(updatingSeat || (entering && !media.presenceReady))
        if seat.index > 0 {
            KakaStageIconButton(title: seat.microphone ? "Mute microphone" : "Turn microphone on",
                                artwork: "line-mic.png", accent: seat.microphone ? KakaTheme.voiceAccent : nil, floating: true) {
                Task { await updateSeat("voiceSeat.microphone") }
            }
            .accessibilityValue(seat.microphone ? "Microphone on" : "Microphone muted")
            .disabled(updatingSeat || (!seat.microphone && !media.presenceReady))
            KakaStageIconButton(title: "Expressions", artwork: "line-voice.png", floating: true) { activeSheet = .voiceExpressions }
                .disabled(updatingSeat)
        }
    }

    @ViewBuilder
    private var practiceControls: some View {
        if !connected, !openingConnection, let tempo {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 7) {
                    ForEach(0..<4, id: \.self) { index in
                        Text("\(index + 1)")
                            .font(.headline.monospacedDigit())
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity)
                            .background(beat == index ? KakaTheme.accent.opacity(0.32) : KakaTheme.surface,
                                        in: RoundedRectangle(cornerRadius: 10))
                            .accessibilityHidden(true)
                    }
                }
                KakaRoomButton(title: metronome == nil ? "Start \(tempo) BPM metronome" : "Stop metronome",
                               asset: metronome == nil ? "line-play.png" : "line-stop.png",
                               selected: metronome != nil) {
                    if metronome == nil { startBeat(tempo) }
                    else { stopBeat() }
                }
                .disabled(metronomeStart != nil)
            }
        }
        if !current.exercise.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Button {
                    cueExpanded.toggle()
                } label: {
                    HStack(spacing: 10) {
                        Text("Practice cue").font(.subheadline.weight(.semibold))
                        Spacer()
                        KakaNativeImage(asset: "line-next.png")
                            .frame(width: 19, height: 19)
                            .rotationEffect(.degrees(cueExpanded ? (layoutDirection == .rightToLeft ? -90 : 90) : 0))
                            .accessibilityHidden(true)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(cueExpanded ? "Expanded" : "Collapsed")
                if cueExpanded {
                    Text(current.exercise).font(.subheadline).foregroundStyle(KakaTheme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.bottom, 8)
                }
            }
            .padding(.horizontal, 12)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 14))
        }
        if let carried, let topic = carried["topic"] as? String, let lines = carried["bars"] as? [[String: Any]] {
            VStack(alignment: .leading, spacing: 8) {
                Text("Rehearsing · \(topic)").font(.headline)
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    if let text = line["text"] as? String {
                        Text(text).font(.subheadline)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(13)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 14))
        }
    }

    @ViewBuilder
    private var personalActions: some View {
        roomUtilityRow("Write a verse", artwork: "line-write.png") { store.openVerse(current) }
        if room.kind == .live {
            roomUtilityRow("Voice rooms", artwork: "line-voice.png") { store.select(.voice) }
            roomUtilityRow(isFavorite ? "Saved room" : "Save room", artwork: "line-bookmark.png", selected: isFavorite) {
                Task { await toggleFavorite() }
            }
            .disabled(changingSavedRooms)
            roomUtilityRow("Rehearsal note", artwork: "line-info.png") { activeSheet = .notes }
        }
    }

    @ViewBuilder
    private var safetyActions: some View {
        if current.host?.id != store.session?.userID {
            roomUtilityRow(current.host == nil ? "Report room" : "Report room or block host",
                           artwork: "line-info.png") { activeSheet = .report }
        }
        if room.kind == .live, connected, let duel = media.duel {
            let name = duel.opponentName.isEmpty ? "PK opponent" : duel.opponentName
            HStack(spacing: 10) {
                KakaPortrait(url: duel.opponentAvatar, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(name).font(.subheadline.bold()).lineLimit(2)
                    Text("PK opponent").font(.caption).foregroundStyle(KakaTheme.muted)
                }.frame(maxWidth: .infinity, alignment: .leading)
                VavaSafetyButton(userID: Int64(duel.opponent), name: name,
                                 context: "PK in live room #\(room.serverID)",
                                 roomID: duel.opponentRoomID ?? room.serverID, subject: "PK opponent",
                                 portrait: duel.opponentAvatar)
                    .id(duel.opponent)
            }
        }
        roomUtilityRow("Hide room", artwork: "line-stop.png") { activeSheet = .hide }
    }

    private func toggleFavorite() async {
        guard !changingSavedRooms else { return }
        changingSavedRooms = true
        defer { changingSavedRooms = false }
        do {
            let id = room.id
            try await store.updateRecord { state in
                var rooms = state["favorites"] as? [String] ?? []
                if let index = rooms.firstIndex(of: id) { rooms.remove(at: index) }
                else { rooms.append(id) }
                state["favorites"] = rooms
            }
            store.notify(isFavorite ? "Room saved." : "Room removed from saved rooms.")
        } catch {
            store.notify(store.message(error))
        }
    }

    private func startConnection() {
        guard scenePhase == .active, !connecting, !connected, let session = store.session?.token else { return }
        var password: String?
        if roomLocked {
            guard !enteredPassword.isEmpty, enteredPassword.utf8.count <= 96 else {
                connectionError = "Enter the room password."
                return
            }
            password = enteredPassword
            enteredPassword = ""
        }
        stopBeat()
        entryPending = false
        let newVisit = UUID()
        if room.kind == .live {
            if liveViewingVisit == nil { liveViewingVisit = newVisit }
            activeLiveSeconds = 0
            liveMessagingRoom = ""
            liveChatReady = false
        }
        visit = newVisit
        connecting = true
        connectionError = ""
        connectionTask = Task { @MainActor in
            do {
                if room.kind == .live { try await refreshLive(visit: newVisit, session: session) }
                try Task.checkCancellation()
                guard visit == newVisit, store.session?.token == session,
                      scenePhase != .background else { throw CancellationError() }
                try await runtime.join(newVisit, room: current, password: password, session: session,
                                       onLiveChatConnection: { ready in
                    guard visit == newVisit, store.session?.token == session else { return }
                    liveChatReady = ready
                }) { notice in
                    guard visit == newVisit, store.session?.token == session else { return }
                    switch notice {
                    case .voiceClosed(let reason):
                        stopConnection()
                        activeSheet = nil
                        store.back()
                        store.notify(reason)
                    case .voiceRelocked(let time):
                        checkVoiceRelock(time: time, visit: newVisit, session: session)
                    case .seatInvitation(let id, let index, let template):
                        guard let state = voiceManagementContext?.state(in: store),
                              template == nil || state.templateID == template else { return }
                        seatInvite = (id, index)
                    case .voiceSeatsChanged:
                        let now = ProcessInfo.processInfo.systemUptime
                        guard !updatingSeat, now - lastSeatNoticeRefresh >= 1 else { return }
                        lastSeatNoticeRefresh = now
                        Task { @MainActor in
                            guard visit == newVisit, store.session?.token == session else { return }
                            await updateSeat("voiceSeat.status")
                        }
                    case .voiceSeatApprovalChanged(let enabled):
                        media.updateVoiceManagementState(roomID: current.serverID, session: session, seatApproval: enabled)
                    case .voiceBackdropChanged:
                        media.refreshVoiceBackdrop(roomID: current.serverID, session: session)
                    case .gift(let label, let artwork, let effect, let time):
                        guard roomGift?.time != time || roomGift?.label != label else { return }
                        roomGift = RoomGiftBanner(label: label, artwork: artwork, time: time)
                        if let effect { giftEffects.enqueue(effect, time: time) }
                    case .expression(let choice, let user, let index):
                        let expression = SeatExpression(user: user, item: choice)
                        seatExpressions[index] = expression
                        Task { @MainActor in
                            do { try await Task.sleep(nanoseconds: 4_000_000_000) } catch { return }
                            guard visit == newVisit, seatExpressions[index]?.id == expression.id else { return }
                            seatExpressions.removeValue(forKey: index)
                        }
                    }
                }
                try Task.checkCancellation()
                guard visit == newVisit, store.session?.token == session, scenePhase != .background else {
                    runtime.leave(newVisit)
                    throw CancellationError()
                }
                connected = true
                connecting = false
                if room.kind == .voice {
                    if current.awaitingVoiceDetails,
                       let admitted = media.voiceRoomDetails(roomID: current.serverID, session: session) {
                        details = admitted
                        store.remember([admitted])
                    }
                    // The server may exempt this account even when the room is locked.
                    voiceLockOverride = false
                }
                applyMemberBlocks(session: session)
                if connected && room.kind == .voice {
                    observeSeat()
                }
            } catch {
                runtime.leave(newVisit)
                guard visit == newVisit else { return }
                connecting = false
                visit = nil
                store.expireIfNeeded(error)
                guard !(error is CancellationError), !Task.isCancelled else { return }
                if room.kind == .live, (error as? KakaAccountStore.Failure) == .liveRoomEnded {
                    finishEndedLive()
                } else if room.kind == .voice, (error as? KakaAccountStore.Failure) == .roomPasswordRequired {
                    voiceLockOverride = true
                    connectionError = password == nil ? "Enter the room password." : "Incorrect password. Try again."
                } else {
                    connectionError = store.message(error)
                }
            }
        }
    }

    private func checkVoiceRelock(time: TimeInterval, visit: UUID, session: UUID) {
        guard voiceRelockCheck == nil, time > lastVoiceRelockAt,
              let context = voiceManagementContext, context.visit == visit, context.session == session else { return }
        voiceRelockCheck = Task { @MainActor in
            defer { if self.visit == visit { voiceRelockCheck = nil } }
            do {
                let user = try await KakaAccountStore.shared.remoteUserID(session: session)
                let role = try await context.roomRole(for: user, in: store)
                guard !Task.isCancelled, voiceManagementContext == context, context.state(in: store) != nil,
                      role.value == 3, !role.canManage else { return }
                lastVoiceRelockAt = time
                voiceLockOverride = true
                entryPending = false
                enteredPassword = ""
                stopConnection()
                activeSheet = nil
                connectionError = "The room password changed. Enter the new password to rejoin."
            } catch {
                if !Task.isCancelled, voiceManagementContext == context { store.expireIfNeeded(error) }
            }
        }
    }

    private func refreshLive(visit expected: UUID, session: UUID) async throws {
        let source = try await store.request("getLiveRoom", ["roomId": room.serverID])
        guard visit == expected, store.session?.token == session, !Task.isCancelled else { throw CancellationError() }
        if source is NSNull { throw KakaAccountStore.Failure.liveRoomEnded }
        guard let fields = source as? [String: Any] else { throw RoomFailure.unavailable }
        let keys = ["roomId", "id"]
        let own = KakaRoomFields.id(fields, keys: keys) == room.serverID
        guard let values = own ? fields : fields["detail"] as? [String: Any],
              let fresh = KakaNativeRoom.parse(values, kind: .live), fresh.serverID == room.serverID else {
            throw RoomFailure.unavailable
        }
        if let original = room.host, let changed = fresh.host, original.id != changed.id {
            throw RoomFailure.changed
        }
        if !room.channel.isEmpty, !fresh.channel.isEmpty, room.channel != fresh.channel { throw RoomFailure.changed }
        details = fresh
        liveMessagingRoom = KakaRoomFields.text(values, "yxRoomId")
        if liveMessagingRoom.isEmpty { liveMessagingRoom = KakaRoomFields.text(fields, "yxRoomId") }
        store.remember([fresh])
    }

    private func watchLiveEnding(_ expected: UUID) async {
        guard let session = store.session?.token, let details, let host = details.host else { return }
        let channel = details.channel
        while ownsLiveObservation(expected, room: details, hostID: host.id, session: session) {
            do {
                let fields = try await store.request("live.condition", ["channelId": channel]) as? [String: Any]
                guard ownsLiveObservation(expected, room: details, hostID: host.id, session: session) else { return }
                let reportedChannel = fields?["channelId"]
                if reportedChannel == nil || reportedChannel as? String == channel,
                   let flag = fields?["alive"] as? NSNumber, CFGetTypeID(flag) == CFBooleanGetTypeID(), !flag.boolValue {
                    finishEndedLive()
                    return
                }
            } catch {
                guard ownsLiveObservation(expected, room: details, hostID: host.id, session: session) else { return }
                if (error as? KakaAccountStore.Failure) == .liveRoomEnded {
                    finishEndedLive()
                    return
                }
            }
            do { try await Task.sleep(nanoseconds: 15_000_000_000) } catch { return }
        }
    }

    private func reportLiveEntry(_ expected: UUID) async {
        guard let logicalVisit = liveViewingVisit, reportedLiveViewingVisit != logicalVisit,
              let session = store.session?.token, let details, let host = details.host,
              ownsLiveObservation(expected, room: details, hostID: host.id, session: session), media.hasRenderedLiveHostFrame,
              runtime.chat.isConnectedToLiveRoom(visit: expected, roomID: details.serverID,
                                                 channel: liveMessagingRoom, session: session) else { return }
        reportedLiveViewingVisit = logicalVisit
        _ = try? await store.request("live.entryEffect", ["anchorUserId": host.id])
    }

    private func ownsLiveObservation(_ expected: UUID, room: KakaNativeRoom, hostID: Int64, session: UUID) -> Bool {
        !Task.isCancelled && watchingLiveVisit == expected && store.session?.token == session && runtime.owns(expected)
            && !room.channel.isEmpty
            && media.isLiveAudience(roomID: room.serverID, session: session, hostID: hostID, channel: room.channel)
    }

    private func finishEndedLive() {
        let ended = current
        stopConnection()
        activeSheet = nil
        store.markLiveEnded(ended)
        store.notify("This live has ended.")
        if !isMinimized, store.adjacentLiveRoom(to: room, forward: true) != nil {
            store.switchLiveRoom(from: room, forward: true)
        } else if let onClose {
            onClose()
        } else if case .room(let displayed) = store.route, displayed.id == room.id {
            store.back()
        }
    }

    private enum RoomFailure: LocalizedError {
        case unavailable, changed
        var errorDescription: String? {
            switch self {
            case .unavailable: return "This stream is no longer available."
            case .changed: return "This stream changed. Return to Live Rooms to reload it."
            }
        }
    }

    private func stopConnection(preservingLiveVisit: Bool = false) {
        connectionTask?.cancel()
        connectionTask = nil
        voiceRelockCheck?.cancel()
        voiceRelockCheck = nil
        seatPoll?.cancel()
        seatPoll = nil
        if let visit { runtime.leave(visit) }
        visit = nil
        liveChatReady = false
        if !preservingLiveVisit {
            liveViewingVisit = nil
            reportedLiveViewingVisit = nil
        }
        roomGift = nil
        giftEffects.clear()
        seatExpressions = [:]
        connecting = false
        connected = false
        updatingSeat = false
        seat = SeatStatus()
        seatInvite = nil
        lastSeatNoticeRefresh = -Double.infinity
        seatRefreshFailed = false
        showingLiveExit = false
        if let sheet = activeSheet, [.gifts, .voiceGifts, .ranking, .wishlist, .people, .voiceManagement, .voiceInvite, .voiceMusic, .voiceExpressions].contains(sheet) {
            activeSheet = nil
        }
        stopBeat()
    }

    private func observeSeat() {
        seatPoll?.cancel()
        seatPoll = Task { @MainActor in
            while !Task.isCancelled {
                await updateSeat("voiceSeat.status")
                do { try await Task.sleep(nanoseconds: 7_000_000_000) } catch { return }
            }
        }
    }

    private func updateSeat(_ operation: String, requestedSeat: Int64? = nil) async {
        guard !updatingSeat, connected, let visit, runtime.owns(visit), let session = store.session?.token else { return }
        updatingSeat = true
        defer { if self.visit == visit { updatingSeat = false } }
        if operation != "voiceSeat.status" { connectionError = "" }
        do {
            let result = try await runtime.media.voiceSeat(operation: operation, roomID: room.serverID,
                                                            enabled: operation == "voiceSeat.microphone" ? !seat.microphone : nil,
                                                            requestedSeat: requestedSeat, session: session)
            guard self.visit == visit, store.session?.token == session else { return }
            let nextIndex = KakaRemoteClient.userID(result["index"]) ?? 0
            if nextIndex != seat.index, activeSheet == .voiceExpressions { activeSheet = nil }
            seat = SeatStatus(index: nextIndex,
                              microphone: result["microphone"] as? Bool ?? false,
                              queued: result["queued"] as? Bool ?? false,
                              queuePosition: KakaRemoteClient.userID(result["queuePosition"]),
                              stage: result["stageSeats"] as? [KakaRealtimeMedia.VoiceStageSeat])
            seatRefreshFailed = false
        } catch {
            guard self.visit == visit else { return }
            store.expireIfNeeded(error)
            if operation == "voiceSeat.status" { seatRefreshFailed = true }
            else { connectionError = store.message(error) }
        }
    }

    private func toggleVoiceAudio() {
        guard connected, let visit, runtime.owns(visit), let session = store.session?.token else { return }
        do { try media.setVoiceAudio(!media.voiceAudioEnabled, roomID: room.serverID, session: session) }
        catch { store.notify(store.message(error)) }
    }

    private func startBeat(_ tempo: Int) {
        guard metronomeStart == nil else { return }
        metronomeStart = Task { @MainActor in
            await runtime.settle()
            guard !Task.isCancelled else { return }
            metronomeStart = nil
            guard scenePhase == .active, !connected, !connecting else { return }
            let player = KakaRoomMetronome()
            do {
                try player.start(bpm: tempo) { beat = $0 }
                metronome = player
            } catch {
                player.stop()
                store.notify("The beat could not play. Try again.")
            }
        }
    }

    private func stopBeat() {
        metronomeStart?.cancel()
        metronomeStart = nil
        metronome?.stop()
        metronome = nil
        beat = nil
    }
}

@MainActor
private struct KakaRoomAudienceSheet: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    let room: KakaNativeRoom
    let visit: UUID

    @State private var members: [KakaRoomChat.AudienceMember] = []
    @State private var selectedMember: KakaRoomChat.AudienceMember?
    @State private var nextPageToken: String?
    @State private var visitedTokens: Set<String> = []
    @State private var liveViewerCount: Int64?
    @State private var loading = false
    @State private var loaded = false
    @State private var error = ""

    var body: some View {
        KakaRoomSheet(title: room.kind == .live ? "Live audience" : "People in chat", locked: false,
                      art: room.kind == .live ? .live : .voice) {
            audienceCover
            if !members.isEmpty { memberGallery }
            audienceStatus
            if error.isEmpty && (!loading || !members.isEmpty) {
                if nextPageToken != nil {
                    KakaRoomButton(title: loading ? "Loading…" : "Show more") { Task { await load() } }
                        .disabled(loading)
                } else if room.kind == .live, loaded {
                    KakaRoomButton(title: loading ? "Refreshing…" : "Refresh audience") { Task { await load() } }
                        .disabled(loading)
                }
            }
        }
        .modifier(VavaSheetPresentation())
        .task { await load() }
        .sheet(item: $selectedMember) { member in
            let party = room.kind == .voice
            // Party's member ID is a NIM account, even when its spelling is all digits.
            VavaMemberSafety(userID: party ? nil : Int64(member.id), name: member.name,
                             account: party ? member.id : nil,
                             context: party ? "Party participant · \(member.id)" : "Live audience · room #\(room.serverID)",
                             allowsBlock: true, roomID: room.serverID, portrait: member.portrait) {
                members.removeAll { $0.id == member.id }
            }
        }
    }

    private var audienceCount: String? {
        if let count = liveViewerCount { return "\(count.formatted()) watching" }
        if members.count == 1 { return "1 participant shown" }
        if !members.isEmpty { return "\(members.count.formatted()) participants shown" }
        return nil
    }

    private var audienceCover: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(room.title)
                .font(.title3.weight(.semibold))
                .lineLimit(textSize.isAccessibilitySize ? nil : 2)
                .fixedSize(horizontal: false, vertical: true)
            if let count = audienceCount {
                Text(count)
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(room.kind == .live ? KakaTheme.liveAccent : KakaTheme.voiceAccent)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var memberGallery: some View {
        LazyVStack(spacing: 2) {
            ForEach(members) { member in
                HStack(spacing: 12) {
                    KakaPortrait(url: member.portrait, size: 46)
                    Text(member.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(textSize.isAccessibilitySize ? nil : 2)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if canManage(member) {
                        VavaSafetyTrigger(label: "Report or block \(member.name)") {
                            guard canManage(member) else { return }
                            selectedMember = member
                        }
                    }
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private func canManage(_ member: KakaRoomChat.AudienceMember) -> Bool {
        let runtime = KakaNativeRoomRuntime.shared
        guard runtime.owns(visit), let viewer = store.session?.userID else { return false }
        if room.kind == .voice {
            return runtime.chat.canModerateParticipant(member.id, roomID: room.serverID)
        }
        guard let id = Int64(member.id) else { return false }
        return id > 0 && id != viewer
    }

    @ViewBuilder
    private var audienceStatus: some View {
        if !error.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(error).font(.subheadline).foregroundStyle(KakaTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                KakaRoomButton(title: "Try again") { Task { await load() } }
                    .disabled(loading)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 14))
        } else if members.isEmpty {
            HStack(spacing: 12) {
                if loading || !loaded {
                    let title = room.kind == .live ? "Loading viewers…" : "Loading chat participants…"
                    KakaRhythmProgress(title: title).accessibilityHidden(true)
                    Text(title).font(.subheadline.weight(.medium))
                } else {
                    KakaNativeImage(asset: "line-people.png")
                        .scaledToFit()
                        .frame(width: 47, height: 47)
                        .accessibilityHidden(true)
                    Text(nextPageToken == nil ? "No visible participants right now." : "No visible participants on this page.")
                        .font(.subheadline.weight(.medium))
                }
            }
            .foregroundStyle(KakaTheme.muted)
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 68, alignment: .leading)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 14))
        }
    }

    private func load() async {
        let runtime = KakaNativeRoomRuntime.shared
        guard !loading, runtime.owns(visit), let session = store.session?.token else { return }
        loading = true
        error = ""
        defer { loading = false }
        let pageToken = nextPageToken
        do {
            if room.kind == .live {
                try await loadLiveAudience(session)
                return
            }
            let page = try await runtime.chat.audience(kind: room.kind.rawValue, serverID: room.serverID,
                                                       session: session, pageToken: pageToken)
            guard !Task.isCancelled, runtime.owns(visit), store.session?.token == session else { return }
            var known = Set(members.map(\.id))
            members.append(contentsOf: page.members.filter { known.insert($0.id).inserted })
            if let pageToken { visitedTokens.insert(pageToken) }
            nextPageToken = page.nextPageToken.flatMap { visitedTokens.contains($0) ? nil : $0 }
            loaded = true
        } catch {
            guard !Task.isCancelled, runtime.owns(visit), store.session?.token == session else { return }
            store.expireIfNeeded(error)
            self.error = room.kind == .live ? "Couldn’t load the live audience. Try again in a moment."
                : "Couldn’t load chat participants. Try again in a moment."
        }
    }

    private func loadLiveAudience(_ session: UUID) async throws {
        let runtime = KakaNativeRoomRuntime.shared
        guard runtime.media.isLiveAudience(roomID: room.serverID, session: session, hostID: nil, channel: nil) else {
            throw KakaAccountStore.Failure.unavailable
        }
        let data = try await store.request("audience.live", ["roomId": room.serverID])
        let exclusions = try await store.withAPI { try await $0.userBlockIds() }
        guard let ids = exclusions.rows else {
            throw KakaAccountStore.Failure.rejected
        }
        let blockedIDs = Set(ids.compactMap { item in
            KakaRemoteClient.userID((item as? [String: Any])?["userId"] ?? item)
        })
        guard blockedIDs.count == ids.count else { throw KakaAccountStore.Failure.rejected }
        guard !Task.isCancelled, runtime.owns(visit), store.session?.token == session,
              runtime.media.isLiveAudience(roomID: room.serverID, session: session, hostID: nil, channel: nil) else { return }
        let rows = KakaRoomFields.rows(data, keys: ["rows", "records", "roster", "data", "result", "items", "viewers"])
        var seen = Set<Int64>()
        members = rows.compactMap { fields in
            let name = KakaRoomFields.text(fields, "nickname", "nickName")
            let account = KakaRoomFields.text(fields, "yxAccid")
            guard let id = KakaRoomFields.id(fields, keys: ["userId"]), !name.isEmpty,
                  !blockedIDs.contains(id), !store.blockedMemberIDs.contains(id),
                  account.isEmpty || runtime.chat.canShowLiveViewer(account: account, session: session),
                  seen.insert(id).inserted else { return nil }
            return KakaRoomChat.AudienceMember(id: String(id), name: String(name.prefix(80)),
                                              portrait: KakaRoomFields.url(KakaRoomFields.text(fields, "icon", "avatar")))
        }
        liveViewerCount = (data as? [String: Any]).flatMap { KakaRemoteClient.userID($0["total"]) }
            .flatMap { $0 >= 0 ? $0 : nil }
        loaded = true
    }
}

struct KakaRoomSharing: UIViewControllerRepresentable {
    let text: String

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [text], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

@MainActor
final class KakaRoomMetronome {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var clockTask: Task<Void, Never>?
    private var audioLease: UUID?

    func start(bpm: Int, interrupted: (@MainActor () -> Void)? = nil,
               onBeat: @escaping @MainActor (Int) -> Void) throws {
        guard (60...180).contains(bpm),
              let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1),
              let downbeat = pulse(frequency: 1_420, format: format),
              let upbeat = pulse(frequency: 990, format: format) else {
            throw KakaAccountStore.Failure.unavailable
        }

        let audio = AVAudioSession.sharedInstance()
        let lease = UUID()
        try KakaRealtimeMedia.claimLocalAudio(id: lease) { [weak self] in
            self?.stop()
            interrupted?()
        }
        audioLease = lease
        try audio.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try audio.setActive(true)
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.prepare()
        try engine.start()

        clockTask = Task { @MainActor [weak self] in
            let interval = UInt64(60_000_000_000 / Double(bpm))
            var next = DispatchTime.now().uptimeNanoseconds
            var beat = 0
            while let self, !Task.isCancelled {
                self.schedulePulse(beat == 0 ? downbeat : upbeat)
                onBeat(beat)
                beat = (beat + 1) % 4
                let now = DispatchTime.now().uptimeNanoseconds
                next = max(next + interval, now + 15_000_000)
                do { try await Task.sleep(nanoseconds: next - now) } catch { return }
            }
        }
    }

    private func schedulePulse(_ buffer: AVAudioPCMBuffer) {
        player.scheduleBuffer(buffer, completionHandler: nil)
        if !player.isPlaying { player.play() }
    }

    func stop() {
        clockTask?.cancel()
        clockTask = nil
        player.stop()
        engine.stop()
        if let audioLease {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            KakaRealtimeMedia.releaseLocalAudio(id: audioLease)
            self.audioLease = nil
        }
    }

    private func pulse(frequency: Double, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 2_205),
              let samples = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = buffer.frameCapacity
        for index in 0..<Int(buffer.frameLength) {
            let time = Double(index) / format.sampleRate
            samples[index] = Float(sin(time * frequency * .pi * 2) * exp(-95 * time) * min(1, time * 900) * 0.36)
        }
        return buffer
    }
}

@MainActor
struct KakaNativeChatView: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    private let target: Target
    private let expectedAccount: String?
    private var fillsConversation = false
    private let liveOverlayHeight: CGFloat?
    private let onGifts: (() -> Void)?
    private let onGiftSelected: ((Int64) -> Void)?
    private let onRoomOptions: (() -> Void)?
    private let onMessageHost: (() -> Void)?
    private let showsQuickReplies: Bool
    private let isMinimized: Bool
    private let controlsSuspended: Bool
    private let stacksRoomDock: Bool
    @FocusState private var focused: Bool
    @State private var visit = UUID()
    @State private var transcript: [ChatLine] = []
    @State private var safetySender: VavaRoomSender?
    @State private var invitingCypher = false
    @State private var phrases: [String] = []
    @State private var revision = -1
    @State private var connected = false
    @State private var moderatesChat = false
    @State private var recallID: String?
    @State private var recalled = Set<String>()
    @State private var recalling = false
    @State private var messageRate: String?
    @State private var approvedRate = false
    @State private var canSend = false
    @State private var sending = false
    @State private var nearBottom = true
    @State private var measuredRoomChatHeight: CGFloat?

    private struct RoomChatExtent: PreferenceKey {
        static var defaultValue: CGFloat? { nil }
        static func reduce(value: inout CGFloat?, nextValue: () -> CGFloat?) {
            value = nextValue() ?? value
        }
    }

    @GestureState private var draggingMessages = false
    @State private var scrollRequest = UUID()
    @State private var feedback = ""
    @State private var input = ""
    @State private var retry = 0
    @State private var giftVisit: GiftVisit?
    @State private var photoPickerVisit: PhotoVisit?
    @State private var photoSelection: PhotoSelection?
    @State private var photoDraft: PhotoDraft?
    @State private var photoSendTask: Task<Void, Never>?
    @State private var voiceSendTask: Task<Void, Never>?
    @StateObject private var voice = KakaChatVoiceNote()
    @StateObject private var giftEffects = KakaRoomGiftEffects()

    private enum Target {
        case room(KakaNativeRoom, UUID)
        case direct(Int64, String)
        case support

        var service: String {
            switch self {
            case .room: return "roomChat"
            case .direct, .support: return "directChat"
            }
        }

        var limit: Int { service == "roomChat" ? 280 : 500 }
        var title: String { service == "roomChat" ? "Room chat" : "Messages" }
    }

    private struct ChatLine: Identifiable {
        let id: String
        let name: String
        let text: String
        let own: Bool
        let giftQuantity: Int?
        let giftImage: URL?
        let photoURL: URL?
        let voiceURL: URL?
        let voiceMilliseconds: Int?
        let privateID: Int64?
        let recordID: Int64?
        let author: String?
        let serverID: String?
        let time: Int64?
    }

    private struct GiftVisit: Identifiable {
        let id: UUID
        let hostID: Int64
        let hostName: String
        let session: UUID
    }

    private struct PhotoVisit: Identifiable {
        let id = UUID()
        let visit: UUID
        let hostID: Int64
        let session: UUID
    }

    private struct PhotoSelection {
        let context: PhotoVisit
        let provider: NSItemProvider
    }

    private struct PhotoDraft {
        let context: PhotoVisit
        let photo: KakaChatPhoto
        let preview: UIImage
    }

    init(hostID: Int64, hostName: String = "this host", fillsConversation: Bool = false) {
        target = .direct(hostID, hostName)
        self.fillsConversation = fillsConversation
        expectedAccount = nil
        liveOverlayHeight = nil
        onGifts = nil
        onGiftSelected = nil
        onRoomOptions = nil
        onMessageHost = nil
        showsQuickReplies = false
        isMinimized = false
        controlsSuspended = false
        stacksRoomDock = false
    }

    init() {
        target = .support
        expectedAccount = nil
        liveOverlayHeight = nil
        onGifts = nil
        onGiftSelected = nil
        onRoomOptions = nil
        onMessageHost = nil
        showsQuickReplies = false
        isMinimized = false
        controlsSuspended = false
        stacksRoomDock = false
    }

    init(recipient: KakaRoomChat.InboxRecipient) {
        target = recipient.hostID.map { .direct($0, recipient.name) } ?? .support
        fillsConversation = true
        expectedAccount = recipient.id
        liveOverlayHeight = nil
        onGifts = nil
        onGiftSelected = nil
        onRoomOptions = nil
        onMessageHost = nil
        showsQuickReplies = false
        isMinimized = false
        controlsSuspended = false
        stacksRoomDock = false
    }

    init(room: KakaNativeRoom, visit: UUID, liveOverlayHeight: CGFloat? = nil, onGifts: (() -> Void)? = nil,
         onGiftSelected: ((Int64) -> Void)? = nil, onRoomOptions: (() -> Void)? = nil,
         onMessageHost: (() -> Void)? = nil, showsQuickReplies: Bool = false, isMinimized: Bool = false,
         controlsSuspended: Bool = false, stacksRoomDock: Bool = false) {
        target = .room(room, visit)
        expectedAccount = nil
        self.liveOverlayHeight = liveOverlayHeight
        self.onGifts = onGifts
        self.onGiftSelected = onGiftSelected
        self.onRoomOptions = onRoomOptions
        self.onMessageHost = onMessageHost
        self.showsQuickReplies = showsQuickReplies
        self.isMinimized = isMinimized
        self.controlsSuspended = controlsSuspended
        self.stacksRoomDock = stacksRoomDock
    }

    private var acceptsGiftEffects: Bool {
        guard case .direct = target else { return false }
        return scenePhase == .active && connected && !reduceMotion && store.session != nil
    }

    private var showsGiftEffects: Bool { acceptsGiftEffects && giftVisit == nil }

    var body: some View {
        Group {
            if let liveOverlayHeight {
                liveOverlay(transcriptHeight: liveOverlayHeight)
            } else if fillsConversation {
                GeometryReader { viewport in
                    chatPanel(scrollsAccessories: viewport.size.height < 330 || textSize.isAccessibilitySize)
                }
            } else {
                chatPanel()
            }
        }
        .modifier(KakaRoomGiftEffectOverlay(effects: giftEffects, accepting: acceptsGiftEffects, presenting: showsGiftEffects))
        .task(id: retry) { await watch() }
        .onChange(of: store.blockedMemberIDs) { blocked in
            guard case .direct(let id, _) = target, blocked.contains(id) else { return }
            focused = false
            giftVisit = nil
            photoSendTask?.cancel()
            photoDraft = nil
            photoSelection = nil
            hideBlockedConversation()
            discardVoice()
        }
        .task(id: store.session?.token) {
            moderatesChat = false
            guard let context = moderationContext, let user = store.session?.userID else { return }
            let role = try? await context.roomRole(for: user, in: store)
            if !Task.isCancelled { moderatesChat = role?.canManage == true }
        }
        .task(id: store.session?.token) {
            phrases = []
            let response: Any
            if case .direct = target {
                guard let suggestions = try? await store.request(.imBreakIce()), !Task.isCancelled else { return }
                response = suggestions
            } else {
                guard showsQuickReplies, case .room(let room, _) = target, room.kind == .voice,
                      let suggestions = try? await store.request("voice.phrases"), !Task.isCancelled else { return }
                response = suggestions
            }
            var seen = Set<String>()
            phrases = KakaRoomFields.rows(response, keys: ["rows"])
                .map { KakaRoomFields.text($0, "content").trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty && $0.count <= target.limit && seen.insert($0).inserted }
        }
        .task(id: photoSelection?.context.id) {
            if let selection = photoSelection { await preparePhoto(selection) }
        }
        .onChange(of: isMinimized) { minimized in
            if minimized { focused = false }
        }
        .onChange(of: controlsSuspended) { suspended in
            if suspended { focused = false }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background { close() }
            else if phase == .active && !connected { retry += 1 }
        }
        .onChange(of: store.session?.token) { _ in discardVoice() }
        .onChange(of: canSend) { allowed in
            if !allowed { discardVoice() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification).receive(on: RunLoop.main)) { notice in
            if notice.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue {
                voice.interrupt()
            }
        }
        .sheet(isPresented: $invitingCypher) {
            VavaCypherInvite { draft in
                guard input.isEmpty, !sending, canSend, !controlsSuspended, draft.utf16.count <= target.limit else { return }
                input = draft
            }
        }
        .sheet(item: $safetySender) { sender in
            VavaMemberSafety(userID: nil, name: sender.name, account: sender.author,
                             context: "Message #\(sender.reference) · \(sender.author)", allowsBlock: true,
                             sender: sender) {
                transcript.removeAll { $0.author == sender.author }
            }
        }
        .sheet(item: $giftVisit) { context in
            let chat = KakaNativeRoomRuntime.shared.directChat
            KakaPeerGiftSheet(recipientName: context.hostName, showsQuantity: false, loadCatalog: {
                try await chat.directGiftCatalog(hostID: context.hostID, visit: context.id, session: context.session)
            }, sendGift: { gift, quantity in
                try await chat.sendDirectGift(gift, quantity: quantity, hostID: context.hostID,
                                              visit: context.id, session: context.session)
            }, onGiftSent: { effect in
                guard acceptsGiftEffects, giftVisit?.id == context.id, visit == context.id,
                      store.session?.token == context.session else { return }
                giftEffects.enqueue(effect, time: Date().timeIntervalSince1970)
                giftVisit = nil
                store.notify("Gift sent.")
            })
        }
        .sheet(item: $photoPickerVisit) { context in
            KakaChatPhotoPicker { provider in
                guard photoPickerVisit?.id == context.id else { return }
                photoPickerVisit = nil
                if let provider, isCurrentPhotoVisit(context) {
                    photoSelection = PhotoSelection(context: context, provider: provider)
                }
            }
        }
        .onDisappear { close() }
    }

    private func chatPanel(scrollsAccessories: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            if !fillsConversation {
                HStack(spacing: 8) {
                    Text(target.title).font(.headline).accessibilityAddTraits(.isHeader)
                    if case .direct(let hostID, let hostName) = target {
                        Spacer(minLength: 0)
                        directGiftButton(hostID: hostID, hostName: hostName)
                    }
                }
            }
            if fillsConversation || !transcript.isEmpty {
                messages(scrollsAccessories: scrollsAccessories)
            }
            if !scrollsAccessories {
                conversationAccessories
            }
            HStack(spacing: 4) {
                liveComposer
                if fillsConversation, case .direct(let hostID, let hostName) = target {
                    directGiftButton(hostID: hostID, hostName: hostName)
                }
            }
            .padding(4)
            .modifier(KakaStageChrome())
        }
        .padding(fillsConversation ? 0 : 12)
        .background(fillsConversation ? Color.clear : KakaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private var conversationAccessories: some View {
        if case .direct = target, canSend, input.isEmpty, !focused, transcript.isEmpty || fillsConversation {
            quickReplies
        }
        if connected, let rate = messageRate, case .direct = target {
            if !approvedRate {
                Text("Messages use chat cards or free credits first.").font(.footnote)
                KakaRoomButton(title: "Allow up to \(rate) diamonds per message in this chat") {
                    guard let session = store.session?.token else { return }
                    KakaNativeRoomRuntime.shared.directChat.approveMessageRate(rate, session: session, visit: visit)
                }
            } else {
                Text("Up to \(rate) diamonds per message").font(.caption).foregroundStyle(KakaTheme.muted)
            }
        }
        if !feedback.isEmpty {
            Text(feedback).font(.footnote).foregroundStyle(KakaTheme.muted)
        } else if !connected {
            Text("Connecting to chat…").font(.footnote).foregroundStyle(KakaTheme.muted)
        } else if !canSend && (messageRate == nil || approvedRate) {
            Text("Messaging is unavailable for this conversation.").font(.footnote).foregroundStyle(KakaTheme.muted)
        } else if transcript.isEmpty && !fillsConversation {
            Text("Start the conversation.").font(.footnote).foregroundStyle(KakaTheme.muted)
        }
        if !feedback.isEmpty, !connected {
            KakaRoomButton(title: "Retry chat") { retry += 1 }
        }
        if case .direct(let hostID, _) = target {
            attachmentComposer(hostID: hostID)
            if !voice.feedback.isEmpty {
                Text(voice.feedback).font(.footnote).foregroundStyle(KakaTheme.muted)
            }
        }
    }

    private func directGiftButton(hostID: Int64, hostName: String) -> some View {
        KakaStageIconButton(title: "Gifts for \(hostName)", artwork: "line-gift.png",
                            accent: KakaTheme.accent) {
            guard canSend, let session = store.session?.token else { return }
            focused = false
            voice.stopAudio()
            giftVisit = GiftVisit(id: visit, hostID: hostID, hostName: hostName, session: session)
        }
        .disabled(!canSend || voice.recording || voice.requestingPermission)
    }

    @ViewBuilder
    private func attachmentComposer(hostID: Int64) -> some View {
        if let draft = photoDraft {
            Image(uiImage: draft.preview).resizable().scaledToFit()
                .frame(maxWidth: 220, maxHeight: 112, alignment: .leading)
                .accessibilityLabel("Photo to send")
            KakaRoomActionGroup {
                KakaRoomButton(title: sending ? "Sending…" : "Send photo") { submitPhoto(draft) }
                    .disabled(sending || !canSend)
                KakaRoomButton(title: "Remove photo") { photoDraft = nil }
                    .disabled(sending)
            }
        } else if let started = voice.recordingStarted {
            VStack(alignment: .leading, spacing: 6) {
                TimelineView(.periodic(from: started, by: 1)) { timeline in
                    let elapsed = min(KakaChatVoiceClip.recordingLimit, max(0, Int(timeline.date.timeIntervalSince(started))))
                    let duration = elapsed == 0 ? "0:00" : KakaChatVoiceClip.durationLabel(elapsed * 1_000)
                    Text("Recording… \(duration)").monospacedDigit()
                        .font(.footnote).foregroundStyle(KakaTheme.muted)
                }
                KakaRoomActionGroup {
                    KakaRoomButton(title: "Stop recording") { voice.finishRecording() }
                    KakaRoomButton(title: "Cancel recording") { voice.discard() }
                }
            }
        } else if let draft = voice.draft {
            VStack(alignment: .leading, spacing: 6) {
                Text("Voice message · \(KakaChatVoiceClip.durationLabel(Int(draft.milliseconds)))")
                    .font(.footnote).foregroundStyle(KakaTheme.muted)
                KakaRoomActionGroup {
                    KakaRoomButton(title: voice.playing == .draft ? "Stop preview" : "Preview") { voice.togglePreview() }
                        .disabled(sending || !canSend)
                    KakaRoomButton(title: sending ? "Sending…" : "Send voice message") { submitVoice(draft, hostID: hostID) }
                        .disabled(sending || !canSend)
                    KakaRoomButton(title: "Discard") { voice.discard() }
                        .accessibilityLabel("Discard the voice message")
                        .disabled(sending)
                }
            }
        } else {
            HStack(spacing: 6) {
                KakaStageIconButton(title: "Add photo", artwork: "line-photo.png") {
                    guard let session = store.session?.token, canSend, !sending, scenePhase == .active else { return }
                    focused = false
                    feedback = ""
                    voice.discard()
                    photoPickerVisit = PhotoVisit(visit: visit, hostID: hostID, session: session)
                }
                .disabled(!canSend || sending || photoSelection != nil || voice.requestingPermission)
                KakaStageIconButton(title: "Record voice", artwork: "line-mic.png") {
                    guard let token = store.session?.token, scenePhase == .active else { return }
                    let id = visit
                    focused = false
                    feedback = ""
                    voice.startRecording { voiceAllowed(visit: id, session: token) }
                }
                .disabled(!canSend || sending || photoSelection != nil || voice.requestingPermission)
            }
            if photoSelection != nil || voice.requestingPermission {
                KakaRhythmProgress(title: photoSelection != nil ? "Preparing photo" : "Requesting microphone")
            }
        }
    }

    private func voiceAllowed(visit: UUID, session: UUID) -> Bool {
        guard case .direct = target else { return false }
        return self.visit == visit && store.session?.token == session && canSend && scenePhase != .background
    }

    private func submitVoice(_ draft: KakaChatVoiceClip, hostID: Int64) {
        guard !sending, scenePhase == .active, let token = store.session?.token,
              voiceAllowed(visit: visit, session: token) else { return }
        let id = visit
        sending = true
        feedback = ""
        voice.stopAudio()
        voiceSendTask = Task { @MainActor in
            defer {
                if visit == id {
                    sending = false
                    voiceSendTask = nil
                }
            }
            do {
                let result = try await KakaNativeRoomRuntime.shared.directChat.sendDirectVoice(draft,
                    hostID: hostID, visit: id, session: token, expectedAccount: expectedAccount)
                guard voiceAllowed(visit: id, session: token), !Task.isCancelled else { return }
                try consume(result, visit: id, session: token)
                voice.discard()
            } catch {
                guard voiceAllowed(visit: id, session: token), !Task.isCancelled else { return }
                store.expireIfNeeded(error)
                if (error as? KakaAccountStore.Failure) == .network {
                    voice.discard()
                    feedback = "Couldn’t confirm delivery. Check the conversation before recording another voice message."
                } else {
                    feedback = store.message(error)
                }
            }
        }
    }

    private func discardVoice() {
        voiceSendTask?.cancel()
        voiceSendTask = nil
        voice.discard()
    }

    private func isCurrentPhotoVisit(_ context: PhotoVisit) -> Bool {
        guard case .direct(let hostID, _) = target else { return false }
        return hostID == context.hostID && visit == context.visit && store.session?.token == context.session
            && scenePhase != .background
    }

    private func preparePhoto(_ selection: PhotoSelection) async {
        let context = selection.context
        defer { if photoSelection?.context.id == context.id { photoSelection = nil } }
        do {
            let photo = try await KakaChatPhoto.selected(from: selection.provider)
            guard !Task.isCancelled, photoSelection?.context.id == context.id, isCurrentPhotoVisit(context) else { return }
            guard let preview = UIImage(data: photo.jpeg) else { throw KakaAvatarUpload.Failure.image }
            photoDraft = PhotoDraft(context: context, photo: photo, preview: preview)
        } catch {
            guard !Task.isCancelled, isCurrentPhotoVisit(context) else { return }
            feedback = "Couldn’t prepare this photo. Choose another one."
        }
    }

    private func submitPhoto(_ draft: PhotoDraft) {
        let context = draft.context
        guard isCurrentPhotoVisit(context), scenePhase == .active, photoDraft?.context.id == context.id,
              canSend, !sending else { return }
        sending = true
        feedback = ""
        photoSendTask = Task { @MainActor in
            defer {
                if visit == context.visit {
                    sending = false
                    photoSendTask = nil
                }
            }
            do {
                let result = try await KakaNativeRoomRuntime.shared.directChat.sendDirectPhoto(draft.photo,
                    hostID: context.hostID, visit: context.visit, session: context.session, expectedAccount: expectedAccount)
                guard isCurrentPhotoVisit(context), !Task.isCancelled else { return }
                try consume(result, visit: context.visit, session: context.session)
                photoDraft = nil
            } catch {
                guard isCurrentPhotoVisit(context), !Task.isCancelled else { return }
                store.expireIfNeeded(error)
                if (error as? KakaAccountStore.Failure) == .network {
                    photoDraft = nil
                    feedback = "Couldn’t confirm photo delivery. Check the conversation before sending again."
                } else {
                    feedback = store.message(error)
                }
            }
        }
    }

    private var overLiveVideo: Bool {
        if case .room(let room, _) = target { return room.kind == .live }
        return false
    }

    private var liveBackdrop: Color {
        if case .room(let room, _) = target, room.kind == .voice {
            return KakaTheme.surface.opacity(reduceTransparency ? 1 : 0.90)
        }
        return .black.opacity(reduceTransparency ? 1 : 0.74)
    }

    private var liveStatus: String? {
        if !feedback.isEmpty { return feedback }
        if !connected { return "Connecting to chat…" }
        if !canSend { return "Chat is read-only." }
        return nil
    }

    private func liveOverlay(transcriptHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if transcript.contains(where: { !recalled.contains($0.id) }) {
                messages(liveHeight: transcriptHeight)
            }
            if let liveStatus {
                Text(liveStatus)
                    .font(.footnote)
                    .foregroundStyle(KakaTheme.ink)
                    .lineLimit(2)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(liveBackdrop, in: RoundedRectangle(cornerRadius: 12))
                    .padding(.bottom, 7)
            }
            if !feedback.isEmpty, !connected {
                KakaRoomButton(title: "Retry chat") { retry += 1 }
                    .padding(.bottom, 7)
            }
            if let onGiftSelected, case .room(let room, let visit) = target {
                KakaLiveGiftRail(room: room, visit: visit,
                                 availableHeight: isMinimized || focused ? 0 : transcriptHeight,
                                 onSelect: onGiftSelected)
            }
            if showsQuickReplies, canSend, !focused, input.isEmpty, transcriptHeight >= 45 {
                quickReplies.padding(.bottom, 7)
            }
            liveInputDock
        }
    }

    private var liveInputDock: some View {
        let stacked = stacksRoomDock || textSize >= .xxxLarge
        return Group {
            if #available(iOS 16.0, *) {
                // Preserve focus and the insertion point as the available pane changes.
                let layout = stacked ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 4))
                                     : AnyLayout(HStackLayout(spacing: 3))
                layout {
                    liveComposer
                    liveToolStrip
                }
            } else if stacked {
                VStack(alignment: .trailing, spacing: 4) {
                    liveComposer
                    liveToolStrip
                }
            } else {
                HStack(spacing: 3) {
                    liveComposer
                    liveToolStrip
                }
            }
        }
        .padding(4)
        .modifier(KakaStageChrome(video: overLiveVideo, stacked: stacked))
    }

    private var liveToolStrip: some View {
        HStack(spacing: 2) {
            if let onMessageHost {
                KakaStageIconButton(title: "Message the host", artwork: "line-chat.png") {
                    focused = false
                    onMessageHost()
                }
            }
            if let onGifts {
                KakaStageIconButton(title: "Gifts", artwork: "line-gift.png",
                                    accent: KakaTheme.accent) {
                    focused = false
                    onGifts()
                }
            }
            if let onRoomOptions {
                KakaStageIconButton(title: "Room options", artwork: "line-more.png") {
                    focused = false
                    onRoomOptions()
                }
            }
        }
    }

    private var quickReplies: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                Button { invitingCypher = true } label: {
                    HStack(spacing: 6) {
                        KakaGlyph("mic", size: 16)
                        Text("Start a cypher").font(.caption.bold())
                    }
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .foregroundStyle(.white)
                    .background(KakaTheme.accent, in: Capsule())
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(KakaPressStyle())
                .disabled(controlsSuspended || sending)
                .accessibilityHint("Choose a prompt to add to your draft.")
                ForEach(phrases, id: \.self) { prompt in
                    Button {
                        input = prompt
                        focused = true
                    } label: {
                        Text(prompt)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(KakaTheme.voiceAccent)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background(liveBackdrop, in: Capsule())
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Adds this text to the message field")
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var liveComposer: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return HStack(spacing: 2) {
            TextField("Write a message", text: $input,
                      prompt: Text("Write a message").foregroundColor(overLiveVideo ? Color.white.opacity(0.9) : KakaTheme.muted))
                .font(.subheadline)
                .foregroundStyle(KakaTheme.ink)
                .tint(KakaTheme.accent)
                .textInputAutocapitalization(.sentences)
                .submitLabel(.send)
                .focused($focused)
                .padding(.leading, 12)
                .frame(minHeight: 44)
                .onSubmit { if !controlsSuspended { submit() } }
                .disabled(!canSend || controlsSuspended)
            Button { submit() } label: {
                KakaNativeImage(asset: "line-send.png")
                    .scaledToFit()
                    .frame(width: 19, height: 19)
                    .frame(width: 44, height: 44)
                    .foregroundStyle(sending || !canSend || trimmed.isEmpty ? KakaTheme.muted : KakaTheme.accent)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(sending ? "Sending message" : "Send message")
            .disabled(controlsSuspended || sending || !canSend || trimmed.isEmpty)
        }
        .background(overLiveVideo ? Color.clear : KakaTheme.base.opacity(reduceTransparency ? 1 : 0.48), in: shape)
        .overlay {
            if focused {
                shape.strokeBorder(KakaTheme.accent.opacity(0.56)).allowsHitTesting(false)
            }
        }
    }

    @ViewBuilder
    private func roomMessage(_ line: ChatLine) -> some View {
        let content = (Text(line.name + " ").fontWeight(.semibold).foregroundColor(KakaTheme.accent) + Text(line.text))
            .font(.footnote)
            .foregroundStyle(KakaTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)
        HStack(spacing: 0) {
            content.padding(.horizontal, 11).padding(.vertical, 6)
            if !line.own, let author = line.author, KakaRoomChat.isMessageAccount(author),
               case .room(let room, let owner) = target {
                VavaSafetyTrigger(label: "Report message or block \(line.name)", placement: .inline) {
                    guard KakaNativeRoomRuntime.shared.owns(owner) else { return }
                    focused = false
                    // The room and the current message subscription have separate IDs.
                    safetySender = VavaRoomSender(id: line.id, author: author, name: line.name,
                                                  roomID: room.serverID, visit: visit, reference: line.serverID ?? line.id,
                                                  preview: line.text)
                }
            }
        }
        .background(liveBackdrop, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
    }

    private func messages(liveHeight: CGFloat? = nil, scrollsAccessories: Bool = false) -> some View {
        let roomHeight = liveHeight.map { min($0, measuredRoomChatHeight ?? $0) }
        return ScrollViewReader { reader in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6) {
                    if fillsConversation && transcript.isEmpty {
                        VStack(spacing: 8) {
                            KakaNativeImage(asset: "line-chat.png")
                                .scaledToFit()
                                .frame(width: 65, height: 65)
                                .accessibilityHidden(true)
                            if connected && canSend {
                                Text("Start the conversation.").font(.subheadline.weight(.medium))
                                    .foregroundStyle(KakaTheme.muted)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 135)
                    }
                    ForEach(transcript.filter { !recalled.contains($0.id) }) { line in
                        if liveHeight != nil {
                            roomMessage(line)
                            if moderatesChat, line.serverID != nil, line.time != nil {
                                HStack {
                                    KakaRoomButton(title: recallID == line.id ? "Confirm removal" : "Remove message") {
                                        if recallID == line.id { Task { await recall(line) } }
                                        else { recallID = line.id }
                                    }
                                    if recallID == line.id {
                                        KakaRoomButton(title: "Cancel") { recallID = nil }
                                    }
                                }.disabled(recalling)
                            }
                        } else {
                            conversationBubble(line)
                        }
                    }
                    if scrollsAccessories { conversationAccessories }
                    Color.clear.frame(height: 5).id("chat-end")
                        .onAppear { nearBottom = true }
                        .onDisappear {
                            if draggingMessages { nearBottom = false }
                        }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background {
                    if liveHeight != nil {
                        GeometryReader { content in
                            Color.clear.preference(key: RoomChatExtent.self, value: ceil(content.size.height))
                        }
                    }
                }
            }
            .onPreferenceChange(RoomChatExtent.self) { height in
                guard let height, height > 0, height != measuredRoomChatHeight else { return }
                measuredRoomChatHeight = height
            }
            .frame(minHeight: roomHeight ?? (fillsConversation ? 0 : 42),
                   maxHeight: roomHeight ?? (fillsConversation ? .infinity : 185))
            .clipped()
            .accessibilityHidden(liveHeight == 0)
            .allowsHitTesting(liveHeight != 0)
            .defaultScrollAnchorIfSupported()
            .simultaneousGesture(DragGesture(minimumDistance: 6).updating($draggingMessages) { _, active, _ in
                active = true
            })
            .task(id: scrollRequest) {
                guard liveHeight != nil || fillsConversation || !transcript.isEmpty else { return }
                // Wait until SwiftUI has laid out the new last bubble, including multiline text.
                await Task.yield()
                guard !Task.isCancelled, !draggingMessages, nearBottom else { return }
                reader.scrollTo("chat-end", anchor: .bottom)
            }
            .onChange(of: transcript.last?.id) { _ in
                if nearBottom { scrollRequest = UUID() }
            }
            .onChange(of: roomHeight) { _ in
                if nearBottom { scrollRequest = UUID() }
            }
            .onChange(of: scrollsAccessories) { _ in
                if nearBottom { scrollRequest = UUID() }
            }
        }
    }

    private var moderationContext: KakaVoiceManagementContext? {
        guard case .room(let room, let visit) = target, room.kind == .voice,
              let session = store.session?.token else { return nil }
        return KakaVoiceManagementContext(roomID: room.serverID, visit: visit, session: session)
    }

    private static func serverMillis(_ value: Any?) -> Int64? {
        guard let number = value as? NSNumber else { return nil }
        let time = number.doubleValue
        guard time.isFinite, time > 0, time < 10_000_000_000_000 else { return nil }
        return Int64((time < 100_000_000_000 ? time * 1000 : time).rounded())
    }

    private func recall(_ line: ChatLine) async {
        guard !recalling, recallID == line.id, let context = moderationContext, let user = store.session?.userID,
              let serverID = line.serverID, let author = line.author, !author.isEmpty, let time = line.time else { return }
        recalling = true
        defer { recalling = false; recallID = nil }
        do {
            let role = try await context.roomRole(for: user, in: store)
            guard role.canManage, context.state(in: store) != nil, context == moderationContext,
                  case .room(let room, _) = target else { moderatesChat = false; return }
            _ = try await store.request(.partyMsgDelete(roomId: room.serverID, msgIdServer: serverID,
                                                        msgTimetag: time, fromAccid: author))
            recalled.insert(line.id)
        } catch { feedback = store.message(error) }
    }

    private func conversationBubble(_ line: ChatLine) -> some View {
        HStack(alignment: .top, spacing: 0) {
            if line.own { Spacer(minLength: 28) }
            VStack(alignment: .leading, spacing: 4) {
                if connected, case .direct = target, let media = line.privateID, let record = line.recordID {
                    KakaPrivateMedia(media: media, record: record).id(line.id)
                } else if connected, let url = line.photoURL {
                    Text(line.name).font(.caption.weight(.semibold)).foregroundStyle(KakaTheme.muted)
                    KakaChatPhotoThumbnail(url: url, sender: line.name)
                } else if connected, let duration = line.voiceMilliseconds {
                    voiceMessage(line, duration: duration)
                } else {
                    Text(line.name).font(.caption.weight(.semibold)).foregroundStyle(KakaTheme.muted)
                    if let count = line.giftQuantity {
                        HStack(spacing: 8) {
                            KakaNativeImage(asset: "line-gift.png", remote: line.giftImage)
                                .scaledToFit().frame(width: 33, height: 33)
                                .accessibilityHidden(true)
                            Text(count == 1 ? "Gift · \(line.text)" : "Gift · \(line.text) ×\(count)")
                                .font(.subheadline.weight(.semibold))
                        }
                    } else {
                        Text(line.text).font(.subheadline).textSelection(.enabled)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(line.own ? KakaTheme.accent.opacity(0.22) : KakaTheme.surface,
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            if !line.own {
                if case .direct(let id, let name) = target {
                    let plainText = line.privateID == nil && line.photoURL == nil && line.voiceMilliseconds == nil && line.giftQuantity == nil
                    VavaSafetyButton(userID: id, name: name, account: expectedAccount,
                                     context: "Direct message #\(line.id)", subject: "message",
                                     preview: plainText ? line.text : nil, placement: .inline) {
                        canSend = false
                        discardVoice()
                        transcript = []
                    }
                }
                Spacer(minLength: 4)
            }
        }
    }

    private func voiceMessage(_ line: ChatLine, duration: Int) -> some View {
        let label = KakaChatVoiceClip.durationLabel(duration)
        let selection = KakaChatVoiceNote.Playback.message(line.id)
        let title = voice.loading == selection ? "Cancel loading" : voice.playing == selection ? "Stop" : "Play"
        return VStack(alignment: .leading, spacing: 3) {
            Text("\(line.name) · Voice message · \(label)")
                .font(.caption.weight(.semibold)).foregroundStyle(KakaTheme.muted)
            if let url = line.voiceURL {
                KakaRoomButton(title: title, asset: voice.playing == selection || voice.loading == selection ? "line-stop.png" : "line-play.png") {
                    guard let token = store.session?.token, scenePhase == .active else { return }
                    let id = visit
                    voice.toggleMessage(id: line.id, url: url) { voiceAllowed(visit: id, session: token) }
                }
                .accessibilityLabel("\(title) voice message from \(line.name)")
                .accessibilityValue(label)
                .disabled(!canSend || voice.recording || voice.requestingPermission)
            } else {
                Text("Playback unavailable").font(.footnote).foregroundStyle(KakaTheme.muted)
            }
        }
    }

    private var trimmed: String { input.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func watch() async {
        guard scenePhase != .background, let token = store.session?.token else { return }
        let id = visit
        feedback = ""
        revision = -1
        do {
            try consume(await request("open", visit: id, session: token), visit: id, session: token)
            while !Task.isCancelled, visit == id, store.session?.token == token, scenePhase != .background {
                try await Task.sleep(nanoseconds: 2_000_000_000)
                guard visit == id, store.session?.token == token, scenePhase != .background else { return }
                try consume(await request("snapshot", visit: id, session: token), visit: id, session: token)
            }
        } catch {
            guard visit == id, store.session?.token == token, !Task.isCancelled else { return }
            connected = false
            canSend = false
            store.expireIfNeeded(error)
            feedback = store.message(error)
        }
    }

    private func request(_ operation: String, visit: UUID, session: UUID, text: String? = nil) async throws -> Data {
        let runtime = KakaNativeRoomRuntime.shared
        var fields: [String: Any] = ["visit": visit.uuidString]
        if let text { fields["text"] = text }
        switch target {
        case .room(let room, let owner):
            guard runtime.owns(owner) else { throw CancellationError() }
            fields["kind"] = room.kind.rawValue
            fields["serverID"] = String(room.serverID)
            return try await runtime.chat.perform(operation: "roomChat.\(operation)", input: fields, session: session)
        case .direct(let host, _):
            fields["userID"] = host
            if let expectedAccount { fields["expectedAccount"] = expectedAccount }
            return try await runtime.directChat.performDirect(operation: "directChat.\(operation)", input: fields, session: session)
        case .support:
            return try await runtime.directChat.performSupport(operation: operation, visit: visit, session: session,
                                                               text: text, expectedAccount: expectedAccount)
        }
    }

    private func hideBlockedConversation() {
        canSend = false
        transcript = []
        messageRate = nil
        revision = -1
        feedback = "Account blocked."
    }

    private func consume(_ result: Data, visit: UUID, session: UUID) throws {
        guard visit == self.visit, store.session?.token == session, !Task.isCancelled else { return }
        if case .direct(let id, _) = target, store.blockedMemberIDs.contains(id) {
            hideBlockedConversation()
            return
        }
        let fields = try KakaRemoteClient.object(result)
        let nextRevision = fields["revision"] as? Int ?? 0
        guard nextRevision >= revision else { return }
        connected = fields["connected"] as? Bool == true
        messageRate = fields["rate"] as? String
        approvedRate = fields["approved"] as? Bool == true
        canSend = connected && fields["canSend"] as? Bool != false && fields["blocked"] as? Bool != true &&
            (messageRate == nil || approvedRate)
        if nextRevision != revision {
            revision = nextRevision
            let lines = fields["messages"] as? [[String: Any]] ?? []
            var ids = Set<String>()
            transcript = lines.suffix(50).compactMap { line in
                guard let id = line["id"] as? String, ids.insert(id).inserted,
                      let name = line["name"] as? String, let text = line["text"] as? String else { return nil }
                let own = line["own"] as? Bool == true
                return ChatLine(id: id, name: own ? "You" : name, text: text, own: own,
                                giftQuantity: line["giftQuantity"] as? Int,
                                giftImage: (line["giftImage"] as? String).flatMap(URL.init(string:)),
                                photoURL: KakaChatAttachment.remoteURL(line["photoURL"] as? String),
                                voiceURL: KakaChatAttachment.remoteURL(line["voiceURL"] as? String),
                                voiceMilliseconds: (line["voiceMilliseconds"] as? Int).flatMap {
                                    (1...(KakaChatVoiceClip.playbackLimit * 1_000)).contains($0) ? $0 : nil
                                }, privateID: KakaRemoteClient.userID(line["privateId"]),
                                recordID: KakaRemoteClient.userID(line["recordId"]),
                                author: line["author"] as? String, serverID: line["msgIdServer"] as? String,
                                time: Self.serverMillis(line["timestamp"]))
            }
        }
    }

    private func submit() {
        guard !sending, canSend, !trimmed.isEmpty, let session = store.session?.token else { return }
        let id = visit
        let draft = input
        let text = trimmed.utf16.count <= target.limit ? trimmed : ""
        guard !text.isEmpty else {
            feedback = "Keep the message under \(target.limit + 1) characters."
            return
        }
        sending = true
        feedback = ""
        Task { @MainActor in
            defer { if visit == id { sending = false } }
            do {
                try consume(await request("send", visit: id, session: session, text: text), visit: id, session: session)
                if visit == id, store.session?.token == session, !Task.isCancelled {
                    if input == draft { input = "" }
                }
            } catch {
                guard visit == id, store.session?.token == session else { return }
                store.expireIfNeeded(error)
                feedback = store.message(error)
            }
        }
    }

    private func close() {
        let id = visit
        visit = UUID()
        giftVisit = nil
        photoPickerVisit = nil
        photoSelection = nil
        photoDraft = nil
        photoSendTask?.cancel()
        photoSendTask = nil
        discardVoice()
        giftEffects.clear()
        connected = false
        canSend = false
        sending = false
        guard let token = store.session?.token else { return }
        Task { @MainActor in _ = try? await request("close", visit: id, session: token) }
    }
}

@MainActor
struct KakaPeerGiftSheet: View {
    @EnvironmentObject private var store: KakaNativeStore
    let recipientName: String
    let showsQuantity: Bool
    let loadCatalog: @MainActor () async throws -> KakaPeerGifts.Catalog
    let sendGift: @MainActor (KakaPeerGifts.Gift, Int) async throws -> KakaVoiceGifts.Delivery
    var onRecharge: (() -> Void)? = nil
    var onGiftSent: ((URL) -> Void)? = nil

    @State private var catalog: KakaPeerGifts.Catalog?
    @State private var selection: KakaPeerGifts.Gift?
    @State private var quantity = 1
    @State private var busy = false
    @State private var uncertain = false
    @State private var feedback = ""
    @State private var wallet = false
    @State private var visible = false

    var body: some View {
        KakaGiftTray(title: "Gifts for \(recipientName)", locked: busy,
                     showsDock: catalog != nil || uncertain, refresh: refreshAction) {
            peerGiftItems
        } dock: {
            peerGiftDock
        }
        .interactiveDismissDisabled(busy)
        .task { await load() }
        .onAppear { visible = true }
        .onDisappear { visible = false }
        .fullScreenCover(isPresented: $wallet, onDismiss: { refreshCatalog() }) { KakaStudioWalletView() }
    }

    private var refreshAction: (() -> Void)? {
        guard !busy, !uncertain, selection == nil else { return nil }
        return { self.refreshCatalog() }
    }

    @ViewBuilder
    private var peerGiftItems: some View {
        if let gift = selection {
            KakaGiftTrayReceipt(line: "\(quantity) × \(gift.name)", recipients: recipientName,
                                total: cost(gift), artwork: gift.image, accent: KakaTheme.accent)
        } else if let catalog {
            if catalog.gifts.isEmpty {
                KakaGiftTrayEmpty(title: feedback.isEmpty ? "No gifts available." : feedback)
            } else {
                if showsQuantity {
                    KakaGiftTrayPresets(quantity: $quantity, amounts: [1, 5, 10, 99], accent: KakaTheme.accent)
                        .disabled(busy || uncertain)
                }
                PeerGiftGrid(catalog: catalog, quantity: quantity, locked: busy || uncertain) { gift in
                    self.selection = gift
                }
            }
        }
        if busy { KakaRhythmProgress(title: selection == nil ? "Loading gifts" : "Sending gift") }
        if !feedback.isEmpty, catalog?.gifts.isEmpty != true {
            KakaGiftTrayStatus(message: feedback)
        }
    }

    @MainActor
    private struct PeerGiftGrid: View {
        @Environment(\.dynamicTypeSize) private var textSize
        let catalog: KakaPeerGifts.Catalog
        let quantity: Int
        let locked: Bool
        let select: (KakaPeerGifts.Gift) -> Void

        var body: some View {
            let minimum: CGFloat = textSize.isAccessibilitySize ? 144 : 88
            let column = GridItem(.adaptive(minimum: minimum), spacing: 8)
            LazyVGrid(columns: [column], spacing: 8) {
                ForEach(catalog.gifts) { gift in
                    let total: Decimal = gift.cost * Decimal(quantity)
                    KakaGiftTrayTile(name: gift.name, price: KakaLiveGifts.display(total), picture: gift.image,
                                     accent: KakaTheme.accent, selected: false) {
                        select(gift)
                    }
                    .disabled(locked || catalog.balance < total)
                }
            }
        }
    }

    private var peerGiftDock: some View {
        KakaRoomActionGroup {
            if let catalog {
                KakaGiftTrayBalance(amount: KakaLiveGifts.display(catalog.balance), action: openWallet)
                    .disabled(busy)
            }
            if let selection {
                KakaRoomButton(title: "Cancel") { self.selection = nil }
                    .disabled(busy || uncertain)
                KakaGiftTrayAction(title: "Send gift", accent: KakaTheme.accent, enabled: !busy && !uncertain,
                                   total: cost(selection)) {
                    Task { await send(selection, quantity: quantity) }
                }
            } else if uncertain {
                KakaGiftTrayAction(title: "Open wallet", accent: KakaTheme.accent, action: openWallet)
            }
        }
    }

    private func refreshCatalog() {
        Task { await load() }
    }

    private func openWallet() {
        selection = nil
        if let onRecharge { onRecharge() } else { wallet = true }
    }

    private func cost(_ gift: KakaPeerGifts.Gift) -> String { KakaLiveGifts.display(gift.cost * Decimal(quantity)) }

    private func load() async {
        guard !busy, !uncertain, let token = store.session?.token else { return }
        busy = true
        catalog = nil
        selection = nil
        feedback = ""
        defer { busy = false }
        do {
            let next = try await loadCatalog()
            guard store.session?.token == token, !Task.isCancelled else { return }
            catalog = next
            if next.gifts.isEmpty { feedback = "No gifts are available for this conversation." }
        } catch {
            show(error, session: token)
        }
    }

    private func send(_ gift: KakaPeerGifts.Gift, quantity: Int) async {
        guard !busy, !uncertain, selection?.id == gift.id, let token = store.session?.token else { return }
        busy = true
        feedback = ""
        defer { busy = false }
        do {
            let result = try await sendGift(gift, quantity)
            guard store.session?.token == token else { return }
            switch result {
            case .sent(let balance, _, _):
                feedback = balance.map { "Gift sent. Balance \(KakaLiveGifts.display($0)) diamonds." } ?? "Gift sent."
                if !visible { store.notify("Gift sent.") }
                else if let effect = gift.effect { onGiftSent?(effect) }
            case .declined:
                feedback = "The gift wasn’t sent. Refresh gifts to try again."
            case .uncertain:
                uncertain = true
                feedback = "Delivery couldn’t be confirmed. Check your wallet before sending another gift."
                if !visible { store.notify(feedback) }
            }
        } catch {
            show(error, session: token)
        }
        selection = nil
        catalog = nil
    }

    private func show(_ error: Error, session: UUID) {
        guard !Task.isCancelled, store.session?.token == session else { return }
        store.expireIfNeeded(error)
        if (error as? KakaLiveGifts.Failure) == .unavailable {
            feedback = "Gifts aren’t available for this conversation."
        } else {
            feedback = store.message(error)
        }
    }
}

private extension View {
    @ViewBuilder
    func defaultScrollAnchorIfSupported() -> some View {
        if #available(iOS 17.0, *) {
            defaultScrollAnchor(.bottom)
        } else {
            self
        }
    }
}

@MainActor
private struct KakaRoomTextSheet: View {
    enum Mode {
        case note, hide

        var title: String {
            switch self {
            case .note: return "Rehearsal note"
            case .hide: return "Hide this room?"
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: KakaNativeStore
    let mode: Mode
    let room: KakaNativeRoom
    var onHidden: () -> Void = {}

    @FocusState private var noteFocused: Bool
    @State private var text = ""
    @State private var working = false
    @State private var feedback = ""

    var body: some View {
        KakaRoomSheet(title: mode.title, locked: working, art: mode == .note ? .studio : .account, portrait: room.cover) {
            switch mode {
            case .note:
                noteForm
            case .hide:
                Text("This room will be removed from your lists. You can restore it from your profile.")
                    .font(.subheadline)
                    .foregroundStyle(KakaTheme.muted)
                formAction("Hide room", accent: KakaTheme.liveAccent, enabled: !working)
            }
            if !feedback.isEmpty {
                Text(feedback).font(.footnote).foregroundStyle(KakaTheme.muted)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .modifier(VavaSheetPresentation(fraction: mode == .hide ? 0.34 : 0.60))
        .interactiveDismissDisabled(working)
        .onAppear {
            if mode == .note {
                text = (store.record["notes"] as? [[String: Any]] ?? [])
                    .first { $0["roomID"] as? String == room.id }?["text"] as? String ?? ""
            }
        }
    }

    private var noteForm: some View {
        let count = text.utf16.count
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                KakaNativeImage(asset: "line-info.png")
                    .scaledToFit()
                    .frame(width: 30, height: 30)
                    .accessibilityHidden(true)
                Text(room.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
            }
            noteEditor
                .focused($noteFocused)
                .accessibilityLabel("Rehearsal note")
                .frame(minHeight: 144)
                .padding(7)
                .background(KakaTheme.surface, in: shape)
                .overlay {
                    shape.strokeBorder(noteFocused ? KakaTheme.accent.opacity(0.65) : KakaTheme.line)
                        .allowsHitTesting(false)
                }
            Text("\(count) of 480 characters")
                .font(.caption.monospacedDigit())
                .foregroundStyle(count > 480 ? KakaTheme.liveAccent : KakaTheme.muted)
                .frame(maxWidth: .infinity, alignment: .trailing)
            formAction("Save note", accent: KakaTheme.accent, enabled: count <= 480 && !working)
        }
    }

    @ViewBuilder
    private var noteEditor: some View {
        if #available(iOS 16.0, *) {
            TextEditor(text: $text)
                .scrollContentBackground(.hidden)
                .disabled(working)
        } else {
            TextEditor(text: $text)
                .disabled(working)
        }
    }

    private func formAction(_ title: String, accent: Color, enabled: Bool) -> some View {
        Button {
            noteFocused = false
            perform()
        } label: {
            Text(working ? "Working…" : title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(enabled ? KakaTheme.base : KakaTheme.muted)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(enabled ? accent : KakaTheme.surface, in: RoundedRectangle(cornerRadius: 13))
                .contentShape(Rectangle())
        }
        .buttonStyle(KakaRoomCardPressStyle())
        .disabled(!enabled)
    }

    private func perform() {
        guard !working else { return }
        working = true
        feedback = ""
        Task { @MainActor in
            defer { working = false }
            do {
                switch mode {
                case .note:
                    let note = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard note.utf16.count <= 480 else { throw KakaAccountStore.Failure.invalidInput }
                    let id = room.id
                    try await store.updateRecord { state in
                        var notes = state["notes"] as? [[String: Any]] ?? []
                        notes.removeAll { $0["roomID"] as? String == id }
                        if !note.isEmpty { notes.append(["roomID": id, "text": note]) }
                        state["notes"] = notes
                    }
                    store.notify(note.isEmpty ? "Rehearsal note cleared." : "Rehearsal note saved.")
                case .hide:
                    let id = room.id
                    try await store.updateRecord { state in
                        var reports = state["reports"] as? [[String: Any]] ?? []
                        if !reports.contains(where: { $0["roomID"] as? String == id }) {
                            reports.append(["roomID": id, "reason": "Hidden by you",
                                            "createdAt": Date().timeIntervalSince1970 * 1_000])
                        }
                        state["reports"] = reports
                    }
                    onHidden()
                    store.notify("Room hidden from your list.")
                }
                dismiss()
            } catch {
                feedback = store.message(error)
            }
        }
    }
}

private struct KakaLiveGift: Identifiable {
    let id: Int64
    let name: String
    let cost: String
    let image: URL?
    let available: Bool

    @MainActor
    func total(for quantity: Int) -> String {
        guard let amount = Decimal(string: cost, locale: Locale(identifier: "en_US_POSIX")) else { return cost }
        return KakaLiveGifts.display(amount * Decimal(quantity))
    }

    static func catalog(_ fields: [String: Any]) -> [Self] {
        (fields["gifts"] as? [[String: Any]] ?? []).compactMap { entry in
            guard let id = KakaRemoteClient.userID(entry["id"]), id > 0, let name = entry["name"] as? String,
                  let cost = entry["cost"] as? String else { return nil }
            return Self(id: id, name: name, cost: cost,
                        image: KakaRoomFields.url(entry["image"] as? String ?? ""),
                        available: entry["available"] as? Bool == true)
        }
    }

    @ViewBuilder
    func artwork(size: CGFloat) -> some View {
        if let image {
            KakaRelayImage(url: image) { phase in
                if let picture = phase.image {
                    picture.resizable().scaledToFit()
                } else {
                    Color.clear
                }
            }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
        }
    }
}

@MainActor
private func liveRoomGiftRequest(_ operation: String, room: KakaNativeRoom, visit: UUID,
                                 session: UUID, gift: Int64? = nil, quantity: Int = 1) async throws -> [String: Any] {
    let runtime = KakaNativeRoomRuntime.shared
    let audience: KakaLiveGifts.Audience = { host, channel in
        runtime.owns(visit) && runtime.media.isLiveAudience(roomID: room.serverID, session: session,
                                                           hostID: host, channel: channel)
    }
    guard room.kind == .live, audience(nil, nil) else { throw KakaLiveGifts.Failure.unavailable }
    let data: Data
    if operation == "gift.preview" {
        data = try await KakaLiveGifts.shared.preview(roomID: room.serverID, session: session, isAudience: audience)
    } else {
        data = try await KakaLiveGifts.shared.perform(operation: operation, roomID: room.serverID, giftID: gift,
                                                     quantity: quantity, session: session, isAudience: audience)
    }
    return try KakaRemoteClient.object(data)
}

@MainActor
private struct KakaLiveGiftRail: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @ScaledMetric(relativeTo: .caption) private var lineHeight: CGFloat = 17
    let room: KakaNativeRoom
    let visit: UUID
    let availableHeight: CGFloat
    let onSelect: (Int64) -> Void
    @State private var gifts: [KakaLiveGift] = []

    var body: some View {
        // A horizontal LazyHStack accepts all proposed height. Bound the scroll view itself
        // to the artwork or the two scaled labels so the stage owns the remaining space.
        let rowHeight = max(44, ceil(lineHeight * 2) + 6)
        let solid = reduceTransparency || contrast == .increased
        VStack(spacing: 0) {
            if !gifts.isEmpty, availableHeight >= max(70, rowHeight + 6) {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 18) {
                        ForEach(gifts) { gift in
                            giftButton(gift, height: rowHeight)
                        }
                    }
                    .padding(.horizontal, 10)
                }
                .frame(height: rowHeight)
                .padding(.vertical, 3)
                .background(Color.black.opacity(solid ? 1 : 0.44))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.bottom, 7)
                .accessibilityLabel("Live gifts")
            }
        }
        .task(id: visit) {
            gifts = []
            guard let session = store.session?.token,
                  let catalog = try? await liveRoomGiftRequest("gift.preview", room: room, visit: visit, session: session),
                  !Task.isCancelled, store.session?.token == session,
                  KakaNativeRoomRuntime.shared.owns(visit) else { return }
            gifts = KakaLiveGift.catalog(catalog)
        }
    }

    private func giftButton(_ gift: KakaLiveGift, height: CGFloat) -> some View {
        Button { onSelect(gift.id) } label: {
            HStack(spacing: 7) {
                gift.artwork(size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: gift.name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .frame(maxWidth: lineHeight * 6, alignment: .leading)
                    HStack(spacing: 4) {
                        Image("VavaGem").resizable().scaledToFit()
                            .frame(width: 13, height: 12)
                            .accessibilityHidden(true)
                        Text(gift.cost)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.white.opacity(0.92))
                            .fixedSize()
                    }
                }
            }
            .frame(minWidth: 44, minHeight: height, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaRoomCardPressStyle())
        .accessibilityLabel("\(gift.name), \(gift.cost) diamonds")
        .accessibilityHint("Shows gift details")
    }
}

@MainActor
private struct KakaVoiceExpressionsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize
    @EnvironmentObject private var store: KakaNativeStore
    let context: KakaVoiceManagementContext
    let seat: Int64
    @State private var groups: [KakaRoomChat.VoiceExpressionGroup] = []
    @State private var selected = 0
    @State private var loading = false
    @State private var sending = false
    @State private var error = ""

    var body: some View {
        KakaRoomSheet(title: "Expressions", locked: sending) {
            expressionCover
            if groups.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(groups) { group in
                            KakaRoomButton(title: group.name.isEmpty ? "Pack \(group.id + 1)" : group.name,
                                           selected: selected == group.id) { selected = group.id }
                        }
                    }
                }
            }
            if let group = groups.first(where: { $0.id == selected }) {
                expressionGrid(group)
            }
            if loading || sending { KakaRhythmProgress(title: sending ? "Sending expression" : "Loading expressions") }
            if !error.isEmpty {
                KakaGiftTrayStatus(message: error)
                if groups.isEmpty { KakaRoomButton(title: "Try again") { Task { await load() } } }
            } else if groups.isEmpty && !loading {
                Text("No expressions available.").font(.subheadline).foregroundStyle(KakaTheme.muted)
            }
        }
        .modifier(VavaSheetPresentation(fraction: 0.55))
        .interactiveDismissDisabled(sending)
        .task { await load() }
    }

    private var expressionCover: some View {
        Text("Seat \(seat)")
            .font(.subheadline.weight(.medium))
            .foregroundStyle(KakaTheme.accent)
    }

    private func expressionGrid(_ group: KakaRoomChat.VoiceExpressionGroup) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: textSize.isAccessibilitySize ? 132 : 76), spacing: 8)],
                  spacing: 8) {
            ForEach(group.choices.indices, id: \.self) { index in
                let choice = group.choices[index]
                let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
                Button { Task { await send(choice) } } label: {
                    VStack(spacing: 4) {
                        KakaNativeImage(asset: "line-voice.png", remote: choice.artwork)
                            .scaledToFit().frame(width: 48, height: 48)
                            .accessibilityHidden(true)
                        if !choice.name.isEmpty {
                            Text(choice.name).font(.caption.weight(.medium))
                                .lineLimit(textSize.isAccessibilitySize ? nil : 2)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(6)
                    .frame(maxWidth: .infinity, minHeight: 72)
                    .background(KakaTheme.surface, in: shape)
                    .overlay { shape.strokeBorder(KakaTheme.line).allowsHitTesting(false) }
                    .contentShape(shape)
                }
                .buttonStyle(KakaRoomCardPressStyle())
                .accessibilityLabel(choice.name.isEmpty ? "Send expression \(index + 1)" : "Send \(choice.name)")
                .disabled(sending)
            }
        }
    }

    private func load() async {
        guard !loading, context.state(in: store) != nil else { return }
        loading = true
        error = ""
        defer { loading = false }
        do {
            let result = try await KakaNativeRoomRuntime.shared.chat.voiceExpressions(roomID: context.roomID, session: context.session,
                                                                                     visit: context.visit, seat: seat)
            guard context.state(in: store) != nil else { return }
            groups = result
            selected = result.first?.id ?? 0
        } catch {
            show(error, fallback: "Couldn’t load expressions. Make sure you’re still seated.")
        }
    }

    private func send(_ choice: KakaRoomChat.VoiceExpression) async {
        guard !sending, context.state(in: store) != nil else { return }
        sending = true
        error = ""
        defer { sending = false }
        do {
            try await KakaNativeRoomRuntime.shared.chat.sendVoiceExpression(choice, roomID: context.roomID, session: context.session,
                                                                           visit: context.visit, seat: seat)
            if context.state(in: store) != nil { dismiss() }
        } catch {
            show(error, fallback: "Couldn’t send the expression. Make sure you’re still seated.")
        }
    }

    private func show(_ issue: Error, fallback: String) {
        guard context.state(in: store) != nil else { return }
        store.expireIfNeeded(issue)
        error = fallback
    }
}

private struct KakaVoiceExpressionArtwork: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let expression: KakaRoomChat.VoiceExpression
    @State private var animation: UIImage?

    var body: some View {
        Group {
            if !reduceMotion, let animation {
                Player(image: animation)
            } else {
                KakaRelayImage(url: expression.artwork) { phase in
                    if let image = phase.image { image.resizable().scaledToFit() }
                }
            }
        }
        .task(id: reduceMotion) {
            guard !reduceMotion else { return }
            let image = try? await Self.animatedImage(at: expression.animation)
            if !Task.isCancelled { animation = image }
        }
    }

    private struct Player: UIViewRepresentable {
        let image: UIImage

        func makeUIView(context: Context) -> UIImageView {
            let view = UIImageView()
            view.contentMode = .scaleAspectFit
            return view
        }

        func updateUIView(_ view: UIImageView, context: Context) {
            guard let first = image.images?.first, view.image !== first else { return }
            view.image = first
            view.animationImages = image.images
            view.animationDuration = image.duration
            view.startAnimating()
        }
    }

    private nonisolated static func animatedImage(at url: URL) async throws -> UIImage? {
        let limit = 2_000_000
        let data = try await KakaAccountStore.shared.download(url, maximum: limit, timeout: 4)
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source), type as String == "com.compuserve.gif" else { return nil }
        let frames = CGImageSourceGetCount(source)
        guard (2...70).contains(frames) else { return nil }
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                       kCGImageSourceThumbnailMaxPixelSize: 156]
        var images: [UIImage] = []
        var duration: TimeInterval = 0
        for frame in 0..<frames {
            try Task.checkCancellation()
            guard let image = CGImageSourceCreateThumbnailAtIndex(source, frame, options as CFDictionary) else { return nil }
            images.append(UIImage(cgImage: image))
            let values = CGImageSourceCopyPropertiesAtIndex(source, frame, nil) as? [CFString: Any]
            let gif = values?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
            let delay = gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double ?? gif?[kCGImagePropertyGIFDelayTime] as? Double ?? 0.1
            duration += delay.isFinite ? min(max(delay, 0.03), 0.5) : 0.1
        }
        return UIImage.animatedImage(with: images, duration: duration)
    }
}

@MainActor
private struct KakaGiftTray<Items: View, Dock: View>: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @EnvironmentObject private var store: KakaNativeStore
    @State private var sheetID = UUID()
    let title: String
    let locked: Bool
    let showsDock: Bool
    let refresh: (() -> Void)?
    @ViewBuilder let items: () -> Items
    @ViewBuilder let dock: () -> Dock

    var body: some View {
        KakaNativePane { tray }
            .background(KakaTheme.base.ignoresSafeArea(.container))
            .foregroundStyle(KakaTheme.ink)
            .modifier(VavaSheetPresentation(fraction: 0.72))
            .environment(\.colorScheme, .light)
            .interactiveDismissDisabled(locked)
            .onAppear { store.setSheet(sheetID, presented: true) }
            .onDisappear { store.setSheet(sheetID, presented: false) }
    }

    private var tray: some View {
        GeometryReader { viewport in
            let pinsChrome = viewport.size.height >= 380 && textSize < .xxLarge
            VStack(spacing: 0) {
                if pinsChrome { header }
                ScrollView {
                    VStack(spacing: 0) {
                        if !pinsChrome { header }
                        VStack(alignment: .leading, spacing: 12) {
                            items()
                            if !pinsChrome && showsDock { dock() }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .frame(maxWidth: 640)
                        .frame(maxWidth: .infinity)
                    }
                }
                if pinsChrome && showsDock {
                    dock()
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .frame(maxWidth: 640)
                        .frame(maxWidth: .infinity)
                        .background(KakaTheme.surface)
                        .overlay(alignment: .top) {
                            KakaTheme.line.frame(height: 1).allowsHitTesting(false)
                        }
                }
            }
        }
    }

    private var header: some View {
        VavaSheetHeader(title: title, art: .gift, locked: locked, closeLabel: "Close gifts") {
            if let refresh {
                Button(action: refresh) {
                    Text("Refresh")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(KakaTheme.ink)
                        .padding(.horizontal, 10)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Capsule())
                }
                .buttonStyle(KakaPressStyle())
                .kakaGlass(Capsule(), interactive: true)
                .layoutPriority(1)
                .disabled(locked)
                .accessibilityLabel("Refresh gifts")
            }
        }
    }
}

private struct KakaGiftTrayTile: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .caption) private var titleBand: CGFloat = 29
    let name: String
    let price: String
    let picture: URL?
    let accent: Color
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            let shape = RoundedRectangle(cornerRadius: 17, style: .continuous)
            VStack(spacing: 0) {
                KakaNativeImage(asset: "line-gift.png", remote: picture)
                    .scaledToFit()
                    .frame(height: 54)
                    .scaleEffect(selected && !reduceMotion ? 1.12 : 1)
                    .animation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.65), value: selected)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 5)
                    .frame(maxWidth: .infinity)
                    .overlay(alignment: .topTrailing) {
                        if selected {
                            KakaNativeImage(asset: "line-check.png")
                                .scaledToFit()
                                .frame(width: 13, height: 13)
                                .foregroundStyle(KakaTheme.base)
                                .padding(4)
                                .background(accent, in: Circle())
                                .padding(4)
                        }
                    }
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
                VStack(spacing: 2) {
                    Text(name)
                        .font(.caption.weight(.semibold))
                        .lineLimit(textSize.isAccessibilitySize ? nil : 2)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(minHeight: textSize.isAccessibilitySize ? nil : titleBand, alignment: .top)
                    HStack(spacing: 3) {
                        Image("VavaGem").resizable().scaledToFit()
                            .frame(width: 16, height: 16)
                            .accessibilityHidden(true)
                        Text(price)
                            .font(.caption.weight(.bold).monospacedDigit())
                            .foregroundStyle(selected ? accent : KakaTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, 4)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity, minHeight: 42)
            }
            .background(selected ? accent.opacity(0.09) : KakaTheme.surface, in: shape)
            .overlay {
                shape.strokeBorder(selected ? accent : .clear, lineWidth: 1.5)
                    .allowsHitTesting(false)
            }
            .contentShape(shape)
        }
        .buttonStyle(KakaRoomCardPressStyle())
        .accessibilityLabel("\(name), \(price) diamonds")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct KakaGiftTrayEmpty: View {
    let title: String

    var body: some View {
        VStack(spacing: 7) {
            KakaNativeImage(asset: "line-gift.png")
                .scaledToFit()
                .frame(width: 30, height: 30)
                .foregroundStyle(KakaTheme.liveAccent)
                .frame(width: 56, height: 56)
                .background(KakaTheme.liveAccent.opacity(0.08), in: Circle())
                .accessibilityHidden(true)
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(KakaTheme.muted)
                .multilineTextAlignment(.center)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
    }
}

private struct KakaGiftTrayStatus: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.subheadline.weight(.medium))
            .fixedSize(horizontal: false, vertical: true)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 14))
            .accessibilityAddTraits(.updatesFrequently)
    }
}

private struct KakaGiftTrayReceipt: View {
    let line: String
    let recipients: String
    let total: String
    let artwork: URL?
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                KakaNativeImage(asset: "line-gift.png", remote: artwork)
                    .scaledToFit()
                    .frame(width: 60, height: 60)
                    .padding(8)
                    .background(accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Text("Confirm gift").font(.headline).accessibilityAddTraits(.isHeader)
                    Text(line).font(.subheadline.weight(.semibold))
                    Text(recipients).font(.subheadline).foregroundStyle(KakaTheme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            KakaTheme.line.frame(height: 1).accessibilityHidden(true)
            HStack(alignment: .firstTextBaseline) {
                Text("Total").font(.subheadline.weight(.semibold))
                Spacer(minLength: 12)
                Text("\(total) diamonds")
                    .font(.body.weight(.semibold).monospacedDigit())
                    .foregroundStyle(accent)
                    .multilineTextAlignment(.trailing)
            }
            .accessibilityElement(children: .combine)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(14)
        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct KakaGiftTrayBalance: View {
    let amount: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image("VavaGem").resizable().scaledToFit()
                    .frame(width: 30, height: 30)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(amount) diamonds").font(.subheadline.weight(.semibold).monospacedDigit())
                    Text("Recharge").font(.caption.weight(.semibold)).foregroundStyle(KakaTheme.accent)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 6)
            .frame(minWidth: 44, minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Recharge, balance \(amount) diamonds")
    }
}

private struct KakaGiftTrayQuantity: View {
    @Binding var quantity: Int
    let limit: Int

    var body: some View {
        HStack(spacing: 0) {
            step("−", label: "Decrease quantity", disabled: quantity <= 1) { quantity -= 1 }
            Text(quantity.formatted())
                .font(.footnote.weight(.semibold).monospacedDigit())
                .frame(minWidth: 24)
                .accessibilityLabel("Quantity \(quantity)")
            step("+", label: "Increase quantity", disabled: quantity >= limit) { quantity += 1 }
        }
        .background(KakaTheme.base, in: RoundedRectangle(cornerRadius: 12))
    }

    private func step(_ title: String, label: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(disabled ? KakaTheme.muted.opacity(0.45) : KakaTheme.ink)
                .frame(minWidth: 44, minHeight: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .accessibilityLabel(label)
    }
}

private struct KakaGiftTrayPresets: View {
    @Binding var quantity: Int
    let amounts: [Int]
    let accent: Color

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(amounts, id: \.self) { amount in
                    Button { quantity = amount } label: {
                        Text("×\(amount.formatted())")
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(amount == quantity ? KakaTheme.base : KakaTheme.muted)
                            .padding(.horizontal, 8)
                            .frame(minWidth: 44, minHeight: 44)
                            .background(amount == quantity ? accent : KakaTheme.control, in: RoundedRectangle(cornerRadius: 9))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Quantity \(amount)")
                    .accessibilityAddTraits(quantity == amount ? .isSelected : [])
                }
            }
        }
        .accessibilityLabel("Gift quantity presets")
    }
}

private struct KakaGiftTrayAction: View {
    let title: String
    let accent: Color
    var enabled = true
    var total: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Text(title).font(.footnote.weight(.bold))
                if let total {
                    Text("\(total) diamonds").font(.caption2.weight(.semibold).monospacedDigit())
                }
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(enabled ? KakaTheme.base : KakaTheme.muted)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .frame(minWidth: 88, minHeight: 48)
            .kakaGlass(Capsule(), tint: enabled ? accent : KakaTheme.control, interactive: true)
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaRoomCardPressStyle())
        .disabled(!enabled)
        .accessibilityLabel(total.map { "\(title), \($0) diamonds" } ?? title)
    }
}

@MainActor
struct KakaVoiceGiftSheet: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    let room: KakaNativeRoom
    let visit: UUID
    let requestedUser: Int64?
    var initialGiftID: Int64? = nil
    @State private var appliedGift = false
    @State private var appliedRequest = false
    @State private var recipientUnavailable = false

    @State private var catalog: KakaVoiceGifts.Catalog?
    @State private var recipients: [KakaVoiceGifts.Recipient] = []
    @State private var selectedPeople: Set<Int64> = []
    @State private var categoryID: Int?
    @State private var giftID: Int64?
    @State private var quantity = 1
    @State private var review: Review?
    @State private var loading = false
    @State private var sending = false
    @State private var feedback = ""
    @State private var showsWallet = false

    private struct Review {
        let gift: KakaVoiceGifts.Gift
        let quantity: Int
        let recipients: [KakaVoiceGifts.Recipient]

        var total: Decimal { gift.cost * Decimal(quantity * recipients.count) }
    }

    private var runtime: KakaNativeRoomRuntime { .shared }

    private var selection: Review? {
        guard let gift = catalog?.categories.first(where: { $0.id == categoryID })?.gifts.first(where: { $0.id == giftID }) else {
            return nil
        }
        let people = recipients.filter { selectedPeople.contains($0.id) }
        guard !people.isEmpty else { return nil }
        return Review(gift: gift, quantity: quantity, recipients: people)
    }

    var body: some View {
        KakaGiftTray(title: "Voice gifts", locked: sending,
                     showsDock: review != nil || catalog != nil,
                     refresh: loading || review != nil ? nil : { Task { await load() } }) {
            if let review {
                checkout(review)
            } else if let catalog {
                peoplePicker
                if catalog.categories.isEmpty {
                    KakaGiftTrayEmpty(title: "No gifts available right now.")
                } else {
                    giftPicker(catalog)
                    if catalog.quantities.count > 1 {
                        KakaGiftTrayPresets(quantity: $quantity, amounts: catalog.quantities, accent: KakaTheme.voiceAccent)
                    }
                }
            } else if loading {
                KakaRhythmProgress(title: "Loading voice gifts")
                    .padding(.vertical, 18)
                    .frame(maxWidth: .infinity)
            } else if !feedback.isEmpty {
                KakaGiftTrayStatus(message: feedback)
            }
        } dock: {
            if let review {
                checkoutActions(review)
            } else if let catalog {
                giftDock(catalog)
            }
        }
        .task { await load() }
        .onChange(of: selectedPeople) { selection in
            if !selection.isEmpty { recipientUnavailable = false }
        }
        .onChange(of: store.blockedMemberIDs) { hidden in
            guard !sending else { return }
            recipients.removeAll { hidden.contains($0.id) }
            if !selectedPeople.isDisjoint(with: hidden) {
                review = nil
                selectedPeople.removeAll()
                recipientUnavailable = true
            }
        }
        .fullScreenCover(isPresented: $showsWallet, onDismiss: { Task { await load() } }) { KakaStudioWalletView() }
    }

    private var peoplePicker: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("People on stage").font(.subheadline.weight(.semibold)).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 4)
                if !selectedPeople.isEmpty {
                    Text("\(selectedPeople.count) selected")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(KakaTheme.voiceAccent)
                }
            }
            if recipientUnavailable {
                Text("Your selection changed. Choose someone on stage.")
                    .font(.footnote).foregroundStyle(KakaTheme.liveAccent)
            }
            if recipients.isEmpty {
                Text("No one on stage can receive a gift right now.")
                    .font(.footnote).foregroundStyle(KakaTheme.muted)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 6) {
                        if recipients.count > 1 {
                            let limit = min(recipients.count, KakaVoiceGifts.recipientLimit)
                            let full = selectedPeople.count == limit
                            let title = full ? "Clear selection" : limit == recipients.count ? "Everyone" : "Select first \(limit)"
                            recipientChip(title: title, artwork: "line-people.png", remote: nil, selected: full) {
                                selectedPeople = full ? [] : Set(recipients.prefix(limit).map(\.id))
                            }
                        }
                        ForEach(recipients) { person in
                            let selected = selectedPeople.contains(person.id)
                            recipientChip(title: person.name, artwork: "line-profile.png", remote: person.portrait, selected: selected) {
                                if selected { selectedPeople.remove(person.id) }
                                else { selectedPeople.insert(person.id) }
                            }
                            .disabled(!selected && selectedPeople.count >= KakaVoiceGifts.recipientLimit)
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func recipientChip(title: String, artwork: String, remote: URL?, selected: Bool,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                KakaNativeImage(asset: artwork, remote: remote)
                    .scaledToFill()
                    .frame(width: 42, height: 42)
                    .background(KakaTheme.base, in: Circle())
                    .clipShape(Circle())
                    .overlay {
                        Circle().strokeBorder(selected ? KakaTheme.voiceAccent : KakaTheme.line, lineWidth: selected ? 2 : 1)
                            .allowsHitTesting(false)
                    }
                    .overlay(alignment: .bottomTrailing) {
                        if selected {
                            KakaNativeImage(asset: "line-check.png")
                                .scaledToFit()
                                .frame(width: 16, height: 16)
                                .background(KakaTheme.base, in: Circle())
                                .allowsHitTesting(false)
                        }
                    }
                    .accessibilityHidden(true)
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(selected ? KakaTheme.voiceAccent : KakaTheme.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 3)
            .frame(width: textSize.isAccessibilitySize ? 116 : 62, alignment: .top)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaRoomCardPressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func giftPicker(_ catalog: KakaVoiceGifts.Catalog) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if catalog.categories.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(catalog.categories) { category in
                            Button {
                                categoryID = category.id
                                giftID = nil
                            } label: {
                                Text(category.name)
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(category.id == categoryID ? KakaTheme.voiceAccent : KakaTheme.muted)
                                    .padding(.horizontal, 8)
                                    .frame(minWidth: 44, minHeight: 44)
                                    .background(alignment: .bottom) {
                                        if category.id == categoryID {
                                            Capsule().fill(KakaTheme.voiceAccent).frame(height: 2).padding(.horizontal, 8)
                                        }
                                    }
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(category.id == categoryID ? .isSelected : [])
                        }
                    }
                }
                .accessibilityLabel("Gift categories")
            }
            if let category = catalog.categories.first(where: { $0.id == categoryID }) {
                if category.gifts.isEmpty {
                    KakaGiftTrayEmpty(title: "No gifts in this category.")
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: textSize.isAccessibilitySize ? 142 : 74), spacing: 8)], spacing: 8) {
                        ForEach(category.gifts) { gift in
                            KakaGiftTrayTile(name: gift.name, price: KakaLiveGifts.display(gift.cost),
                                             picture: gift.image.flatMap { KakaRoomFields.url($0.absoluteString) },
                                             accent: KakaTheme.voiceAccent, selected: gift.id == giftID) {
                                giftID = gift.id
                            }
                        }
                    }
                }
            }
        }
    }

    private func giftDock(_ catalog: KakaVoiceGifts.Catalog) -> some View {
        let ready = selection.map { $0.total <= catalog.balance } ?? false
        return VStack(alignment: .leading, spacing: 3) {
            if let selection, selection.total > catalog.balance {
                Text("Your balance is too low for this selection.")
                    .font(.footnote).foregroundStyle(KakaTheme.muted)
            }
            KakaRoomActionGroup {
                KakaGiftTrayBalance(amount: KakaLiveGifts.display(catalog.balance)) { showsWallet = true }
                if catalog.categories.contains(where: { !$0.gifts.isEmpty }) {
                    KakaGiftTrayQuantity(quantity: $quantity, limit: KakaVoiceGifts.quantityLimit)
                        .accessibilityHint("Quantity per person")
                    KakaGiftTrayAction(title: "Review", accent: KakaTheme.voiceAccent, enabled: ready,
                                      total: selection.map { KakaLiveGifts.display($0.total) }) {
                        if let selection, selection.total <= catalog.balance { review = selection }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func checkout(_ review: Review) -> some View {
        KakaGiftTrayReceipt(line: "\(review.quantity) × \(review.gift.name) per person",
                            recipients: review.recipients.map(\.name).joined(separator: ", "),
                            total: KakaLiveGifts.display(review.total), artwork: review.gift.image,
                            accent: KakaTheme.voiceAccent)
    }

    private func checkoutActions(_ review: Review) -> some View {
        KakaRoomActionGroup {
            KakaRoomButton(title: "Back to gifts") { self.review = nil }.disabled(sending)
            KakaGiftTrayAction(title: sending ? "Sending…" : "Send gift", accent: KakaTheme.voiceAccent,
                              enabled: !sending) {
                guard !sending else { return }
                sending = true
                Task { await send(review) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private func admitted(_ session: UUID) -> Bool {
        room.kind == .voice && store.session?.token == session && runtime.owns(visit)
            && runtime.media.isVoiceGiftAudience(roomID: room.serverID, session: session)
    }

    private func load() async {
        guard !loading, let session = store.session?.token, admitted(session) else { return }
        loading = true
        defer { loading = false }
        feedback = ""
        catalog = nil
        selectedPeople = []
        giftID = nil
        quantity = 1
        do {
            let current = try await KakaVoiceGifts.catalog(roomID: room.serverID, session: session) { admitted(session) }
            let partyMembers = try await runtime.media.voiceGiftRecipients(roomID: room.serverID, session: session)
            let people = partyMembers.filter { !store.blockedMemberIDs.contains($0.id) }
            guard !Task.isCancelled, admitted(session) else { return }
            recipients = people
            // Never redirect a gift to a new occupant of the same seat.
            if let requestedUser, !appliedRequest {
                appliedRequest = true
                if let index = people.firstIndex(where: { $0.id == requestedUser }) {
                    selectedPeople = [requestedUser]
                    recipients = [people[index]] + people.filter { $0.id != requestedUser }
                } else {
                    recipientUnavailable = true
                }
            }
            categoryID = current.categories.first(where: \.preferred)?.id ?? current.categories.first?.id
            if let initialGiftID, !appliedGift {
                appliedGift = true
                if let group = current.categories.first(where: { $0.gifts.contains { $0.id == initialGiftID } }) {
                    categoryID = group.id
                    giftID = initialGiftID
                } else {
                    feedback = "This gift is unavailable. Choose another gift."
                }
            }
            catalog = current
        } catch {
            guard !Task.isCancelled, admitted(session) else { return }
            store.expireIfNeeded(error)
            feedback = store.message(error)
        }
    }

    private func send(_ review: Review) async {
        defer { sending = false }
        guard let session = store.session?.token, admitted(session) else { return }
        feedback = ""
        do {
            guard review.recipients.allSatisfy({ !store.blockedMemberIDs.contains($0.id) }) else {
                self.review = nil
                selectedPeople.removeAll()
                recipients.removeAll { store.blockedMemberIDs.contains($0.id) }
                recipientUnavailable = true
                return
            }
            let result = try await KakaVoiceGifts.send(review.gift, quantity: review.quantity, recipients: review.recipients,
                                                       roomID: room.serverID, session: session, media: runtime.media) {
                admitted(session) && review.recipients.allSatisfy { !store.blockedMemberIDs.contains($0.id) }
            }
            guard store.session?.token == session else { return }
            if case .sent = result, !admitted(session) { store.notify("Gift sent.") }
            guard admitted(session) else { return }
            switch result {
            case .sent(let balance, let wins, let reward):
                feedback = balance.map { "Gift sent. Balance \(KakaLiveGifts.display($0)) diamonds." } ?? "Gift sent."
                if let wins, wins >= 0 { feedback += "\nWins · \(wins)" }
                if let reward { feedback += "\nTotal reward · \(KakaLiveGifts.display(reward))" }
            case .declined:
                feedback = "The gift wasn’t sent."
            case .uncertain:
                feedback = "Delivery couldn’t be confirmed. Check your balance before sending again."
            }
        } catch {
            guard admitted(session) else { return }
            store.expireIfNeeded(error)
            feedback = store.message(error)
        }
        catalog = nil
        self.review = nil
    }
}

@MainActor
struct KakaRoomGiftSheet: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    let room: KakaNativeRoom
    let visit: UUID
    var initialGiftID: Int64? = nil
    @State private var gifts: [KakaLiveGift] = []
    @State private var balance = ""
    @State private var host = ""
    @State private var feedback = ""
    @State private var busy = false
    @State private var giftID: Int64?
    @State private var choice: KakaLiveGift?
    @State private var quantity = 1
    @State private var showsWallet = false
    @State private var hasCatalog = false

    private var selectedGift: KakaLiveGift? { gifts.first { $0.id == giftID } }
    private let presets = [1, 5, 10, 99]

    var body: some View {
        KakaGiftTray(title: "Live gifts", locked: busy,
                     showsDock: choice != nil || !balance.isEmpty || !gifts.isEmpty,
                     refresh: busy || choice != nil ? nil : { Task { await fetch() } }) {
            if let choice {
                giftConfirmation(choice)
            } else if busy {
                KakaRhythmProgress(title: "Updating gifts")
                    .padding(.vertical, 18)
                    .frame(maxWidth: .infinity)
            } else {
                if !feedback.isEmpty {
                    KakaGiftTrayStatus(message: feedback)
                }
                if !gifts.isEmpty {
                    giftGallery
                    KakaGiftTrayPresets(quantity: $quantity, amounts: presets, accent: KakaTheme.liveAccent)
                } else if hasCatalog {
                    KakaGiftTrayEmpty(title: "No gifts available right now.")
                }
            }
        } dock: {
            if let choice {
                confirmationDock(choice)
            } else if !balance.isEmpty || !gifts.isEmpty {
                giftDock
            }
        }
        .task { await fetch(initial: true) }
        .fullScreenCover(isPresented: $showsWallet, onDismiss: { Task { await fetch() } }) { KakaStudioWalletView() }
    }

    private var giftGallery: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: textSize.isAccessibilitySize ? 142 : 74), spacing: 8)], spacing: 8) {
            ForEach(gifts) { gift in
                KakaGiftTrayTile(name: gift.name, price: gift.cost, picture: gift.image,
                                 accent: KakaTheme.liveAccent, selected: gift.id == giftID) {
                    giftID = gift.id
                }
            }
        }
    }

    private var giftDock: some View {
        VStack(alignment: .leading, spacing: 3) {
            if let selectedGift, !canReview(selectedGift), !busy {
                Text("Your balance is too low for this selection.")
                    .font(.footnote).foregroundStyle(KakaTheme.muted)
            }
            KakaRoomActionGroup {
                if !balance.isEmpty {
                    KakaGiftTrayBalance(amount: balance) { showsWallet = true }.disabled(busy)
                }
                if !gifts.isEmpty {
                    KakaGiftTrayQuantity(quantity: $quantity, limit: presets.last ?? 99).disabled(busy)
                    KakaGiftTrayAction(title: "Review", accent: KakaTheme.liveAccent,
                                      enabled: selectedGift.map(canReview) ?? false,
                                      total: selectedGift.map { $0.total(for: quantity) }) {
                        if let selectedGift, canReview(selectedGift) { choice = selectedGift }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func giftConfirmation(_ gift: KakaLiveGift) -> some View {
        KakaGiftTrayReceipt(line: "\(quantity) × \(gift.name)", recipients: "To \(host)",
                            total: gift.total(for: quantity), artwork: gift.image,
                            accent: KakaTheme.liveAccent)
    }

    private func confirmationDock(_ gift: KakaLiveGift) -> some View {
        KakaRoomActionGroup {
            if !balance.isEmpty {
                KakaGiftTrayBalance(amount: balance) {
                    choice = nil
                    showsWallet = true
                }
                .disabled(busy)
            }
            KakaRoomButton(title: "Back") { choice = nil }.disabled(busy)
            KakaGiftTrayAction(title: busy ? "Sending…" : "Send gift", accent: KakaTheme.liveAccent,
                              enabled: canReview(gift)) {
                let count = quantity
                Task { await send(gift, quantity: count) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private func canReview(_ gift: KakaLiveGift) -> Bool {
        let locale = Locale(identifier: "en_US_POSIX")
        guard !busy, gift.available,
              let cost = Decimal(string: gift.cost, locale: locale),
              let balance = Decimal(string: balance, locale: locale) else { return false }
        return cost * Decimal(quantity) <= balance
    }

    private func fetch(initial: Bool = false) async {
        guard !busy, let session = store.session?.token else { return }
        busy = true
        feedback = ""
        gifts = []
        hasCatalog = false
        defer { busy = false }
        do {
            let fields = try await liveRoomGiftRequest("gift.catalog", room: room, visit: visit, session: session)
            guard !Task.isCancelled, store.session?.token == session, KakaNativeRoomRuntime.shared.owns(visit) else { return }
            balance = fields["balance"] as? String ?? ""
            host = fields["host"] as? String ?? room.host?.name ?? "the host"
            gifts = KakaLiveGift.catalog(fields)
            hasCatalog = true
            if selectedGift == nil { giftID = nil }
            if !gifts.isEmpty, initial, let initialGiftID {
                if let selected = gifts.first(where: { $0.id == initialGiftID && $0.available }) {
                    giftID = selected.id
                    choice = selected
                } else {
                    feedback = "This gift is unavailable. Check your balance or choose another gift."
                }
            }
        } catch {
            guard !Task.isCancelled, store.session?.token == session else { return }
            store.expireIfNeeded(error)
            feedback = store.message(error)
        }
    }

    private func send(_ gift: KakaLiveGift, quantity: Int) async {
        guard canReview(gift), gifts.contains(where: { $0.id == gift.id }),
              let session = store.session?.token else { return }
        busy = true
        feedback = ""
        gifts = []
        hasCatalog = false
        defer {
            busy = false
            giftID = nil
            choice = nil
        }
        do {
            let result = try await liveRoomGiftRequest("gift.send", room: room, visit: visit, session: session,
                                                       gift: gift.id, quantity: quantity)
            guard store.session?.token == session else { return }
            balance = result["balance"] as? String ?? ""
            switch result["status"] as? String {
            case "sent":
                feedback = "Gift sent."
            case "declined": feedback = "The gift wasn’t sent."
            default: feedback = "Delivery couldn’t be confirmed. Check your balance before sending again."
            }
        } catch {
            guard store.session?.token == session else { return }
            store.expireIfNeeded(error)
            feedback = store.message(error)
        }
    }
}

struct KakaRoomSheet<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let locked: Bool
    var art: VavaSheetArt = .voice
    var subtitle: String? = nil
    var scrolls = true
    var portrait: URL? = nil
    var safetyContact: KakaRoomChat.InboxRecipient? = nil
    var safetyHost: KakaNativeHost? = nil
    var safetySubject = "account"
    @ViewBuilder let content: () -> Content

    var body: some View {
        VavaSheetFrame(scrolls: scrolls) {
            VavaSheetHeader(title: title, art: art, locked: locked, subtitle: subtitle,
                            portrait: portrait, compact: !scrolls) {
                if let host = safetyHost {
                    VavaSafetyButton(userID: host.id, name: host.name, subject: safetySubject,
                                     portrait: host.portrait, placement: .toolbar) { dismiss() }
                } else if let contact = safetyContact, let id = contact.hostID {
                    VavaSafetyButton(userID: id, name: contact.name, account: contact.id, subject: "conversation",
                                     portrait: portrait, placement: .toolbar) { dismiss() }
                }
            }
        } content: {
            content()
        }
    }
}

@MainActor
fileprivate struct KakaRoomRankingSheet: View {
    let room: KakaNativeRoom
    let visit: UUID

    var body: some View { KakaRankingSheet(room: room, visit: visit) }
}

@MainActor
private struct KakaRankingSheet: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    private let room: KakaNativeRoom?
    private let visit: UUID?
    private let voiceDirectory: Bool
    @State private var podium: KakaV2API.PartyRoomRankGetTop3RanksAvatarResult?
    @State private var selection: Selection
    @State private var entries: [Entry] = []
    @State private var ownEntry: Entry?
    @State private var loadedSelection: Selection?
    @State private var requestID = UUID()
    @State private var loadError = ""

    private enum Board: String {
        case wealth, charm, contribution, honor, room, family

        var title: String {
            switch self {
            case .wealth: return "Wealth"
            case .charm: return "Charm"
            case .contribution: return "Contribution"
            case .room: return "Rooms"
            case .family: return "Party wealth"
            case .honor: return "Honor"
            }
        }
    }

    private enum Period: String {
        case now, day, week, month

        func title(liveRoom: Bool) -> String {
            switch self {
            case .now: return "This room"
            case .day: return liveRoom ? "Today" : "Daily"
            case .week: return liveRoom ? "This week" : "Weekly"
            case .month: return "Monthly"
            }
        }
    }

    private struct Selection: Hashable {
        var board: Board
        var period: Period
    }

    private struct Entry: Identifiable {
        let id: Int
        let userID: Int64?
        let rank: Int64?
        let name: String
        let portrait: URL?
        let score: String

        init?(_ fields: [String: Any], index: Int, voice: Bool, scoreField: String, fallbackRank: Int64? = nil) {
            let name = KakaRoomFields.text(fields, "nickname", "nickName", "roomName")
            let userID = KakaRoomFields.id(fields, keys: ["userId"])
            let rank = KakaRoomFields.id(fields, keys: [voice ? "rankIndex" : "rank"]) ?? fallbackRank
            guard !name.isEmpty || rank != nil || userID != nil else { return nil }
            self.id = index
            self.userID = userID
            self.rank = rank
            self.name = String(name.prefix(80))
            portrait = KakaRoomFields.url(KakaRoomFields.text(fields, voice ? "avatar" : "icon", "avatar"))
            let value: String
            if let number = fields[scoreField] as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() {
                value = number.stringValue
            } else {
                value = KakaRoomFields.text(fields, scoreField)
            }
            score = value.utf8.count <= 32 && value.range(of: #"^[0-9]+(?:\.[0-9]+)?$"#, options: .regularExpression) != nil
                ? value : ""
        }
    }

    init(room: KakaNativeRoom? = nil, visit: UUID? = nil, voiceDirectory: Bool = false) {
        self.voiceDirectory = voiceDirectory
        self.room = room
        self.visit = visit
        let firstBoard: Board = room?.kind == .voice ? .contribution : .wealth
        _selection = State(initialValue: Selection(board: firstBoard,
                                                   period: room?.kind == .live ? .now : .day))
    }

    private var boards: [Board] {
        if voiceDirectory { return [.wealth, .charm, .room, .family] }
        if room?.kind == .voice { return [.contribution, .honor, .charm, .room, .wealth, .family] }
        return room == nil ? [.wealth, .charm] : []
    }

    private var periods: [Period] { room?.kind == .live ? [.now, .day, .week] : [.day, .week, .month] }
    private var accent: Color { KakaTheme.accent }

    private var visibleEntries: [Entry] {
        entries.filter { !store.blockedMemberIDs.contains($0.userID ?? 0) }
    }

    var body: some View {
        Group {
            if room != nil {
                rankingPanel.modifier(VavaSheetPresentation())
            } else {
                rankingPanel
            }
        }
        .task(id: selection) { await load(selection) }
        .task(id: store.session?.token) {
            if voiceDirectory { podium = try? await store.withAPI { try await $0.partyRoomRankGetTop3RanksAvatar() } }
        }
    }

    private var rankingPanel: some View {
        KakaRoomSheet(title: room == nil ? "Rankings" : "Room rankings", locked: false,
                      art: voiceDirectory || room?.kind == .voice ? .voice : .live) {
            rankingFilters
            if let podium, selection.period == .day, store.blockedMemberIDs.isEmpty,
               loadedSelection == selection, !showsLeaders(visibleEntries), loadError.isEmpty {
                let images = selection.board == .wealth ? podium.partyRichTop3Avatar :
                    (selection.board == .family ? podium.familyTop3Avatar : (selection.board == .room ? podium.roomTop3Avatar : nil))
                if let images, !images.isEmpty {
                    HStack {
                        ForEach(Array(images.indices.prefix(3)), id: \.self) { i in
                            KakaPortrait(url: KakaRoomFields.url(images[i]), size: 38)
                        }
                    }.accessibilityHidden(true)
                }
            }
            if loadedSelection != selection {
                rankingCover { KakaRhythmProgress(title: "Loading rankings") }
            } else if !loadError.isEmpty {
                rankingCover {
                    Text(loadError).font(.subheadline).foregroundStyle(KakaTheme.muted)
                    KakaRoomButton(title: "Try again") { Task { await load(selection) } }
                }
            } else if visibleEntries.isEmpty && ownEntry == nil {
                rankingCover {
                    Text("No rankings for this period.")
                        .font(.headline)
                }
            } else {
                standings
            }
        }
    }

    private var rankingFilters: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !boards.isEmpty {
                VavaCategoryBar(items: boards, selected: selection.board, title: { $0.title }) {
                    selection.board = $0
                }
            }
            KakaSectionPicker(titles: periods.map { $0.title(liveRoom: room?.kind == .live) },
                              selected: periods.firstIndex(of: selection.period) ?? 0, compact: true) {
                selection.period = periods[$0]
            }
            .accessibilityLabel("Ranking period")
        }
    }

    private func showsLeaders(_ entries: [Entry]) -> Bool {
        textSize <= .xLarge && entries.prefix(3).compactMap(\.rank) == [1, 2, 3]
            && entries.prefix(3).allSatisfy { $0.score.count <= 10 }
    }

    private var standings: some View {
        let visible = visibleEntries
        let hasLeaders = showsLeaders(visible)
        let rows = visible.dropFirst(hasLeaders ? 3 : 0)
        return VStack(alignment: .leading, spacing: 14) {
            if hasLeaders {
                HStack(alignment: .top, spacing: 4) {
                    leader(visible[1])
                    leader(visible[0])
                    leader(visible[2])
                }
                .padding(.horizontal, 5)
                .padding(.top, 16)
                .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            if !rows.isEmpty {
                LazyVStack(spacing: 0) {
                    ForEach(rows) { entry in
                        rankingRow(entry)
                        if entry.id != rows.last?.id {
                            KakaTheme.line.frame(height: 0.5)
                                .padding(.leading, textSize.isAccessibilitySize ? 14 : 90)
                        }
                    }
                }
                .padding(.vertical, 4)
                .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            if let ownEntry {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your rank")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 11)
                        .padding(.top, 9)
                        .accessibilityAddTraits(.isHeader)
                    rankingRow(ownEntry)
                }
                .background(accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
            } else if room == nil {
                Text("You aren’t ranked for this period.").font(.footnote).foregroundStyle(KakaTheme.muted)
            }
        }
    }

    private func rankingCover<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8, content: content)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
            .overlay(alignment: .bottom) { KakaTheme.line.frame(height: 0.5) }
    }

    @ViewBuilder
    private func rankSafety(_ entry: Entry) -> some View {
        let source = "\(selection.board.title) rankings · \(selection.period.rawValue)"
        if let id = entry.userID {
            VavaSafetyButton(userID: id, name: entry.name.isEmpty ? "Member \(id)" : entry.name,
                             context: source, roomID: room?.serverID, portrait: entry.portrait)
                .id(id)
        } else if entry.id >= 0, !entry.name.isEmpty {
            VavaSafetyButton(userID: nil, name: entry.name, context: "\(source) · \(entry.name)", roomID: room?.serverID,
                             subject: "entry", portrait: entry.portrait)
        }
    }

    private func leader(_ entry: Entry) -> some View {
        let first = entry.rank == 1
        return VStack(spacing: 0) {
            rankingPortrait(entry, size: first ? 68 : 54)
                .padding(3)
                .background(first ? KakaTheme.gold : KakaTheme.control, in: Circle())
                .overlay(alignment: .bottom) {
                    if let rank = entry.rank {
                        Text(rank.formatted())
                            .font(.caption.bold().monospacedDigit())
                            .foregroundStyle(first ? Color.black : KakaTheme.surface)
                            .frame(width: 24, height: 21)
                            .background(first ? KakaTheme.gold : KakaTheme.ink, in: Capsule())
                            .accessibilityLabel("Rank \(rank)")
                            .offset(y: 8)
                    }
                }
                .padding(.top, first ? 0 : 14)
            Text(verbatim: entry.name.isEmpty ? "Member" : entry.name)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .padding(.top, 15)
                .padding(.horizontal, 3)
            if !entry.score.isEmpty {
                let score = Int64(entry.score)?.formatted() ?? entry.score
                Text(verbatim: score)
                    .font(.caption.monospacedDigit().weight(.medium))
                    .foregroundStyle(KakaTheme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.top, 3)
                    .accessibilityLabel("Score \(score)")
            }
            rankSafety(entry)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilitySortPriority(first ? 3 : (entry.rank == 2 ? 2 : 1))
    }

    private func rankingPortrait(_ entry: Entry, size: CGFloat = 44) -> some View {
        KakaRelayImage(url: entry.portrait) { phase in
            if let photo = phase.image {
                photo.resizable().scaledToFill()
            } else {
                Text(verbatim: String(entry.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1)).uppercased())
                    .font(.headline.bold())
                    .foregroundStyle(accent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(KakaTheme.control)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }

    private func rankingRow(_ entry: Entry) -> some View {
        let top = entry.rank.map { (1...3).contains($0) } ?? false
        return HStack(spacing: 10) {
            if let rank = entry.rank {
                Text(rank.formatted())
                    .font(.system(top ? .headline : .subheadline, design: .rounded).bold().monospacedDigit())
                    .foregroundStyle(top ? KakaTheme.rankInk : KakaTheme.muted)
                    .frame(minWidth: 28, minHeight: 28)
                    .background(top ? KakaTheme.gold.opacity(0.22) : Color.clear, in: Circle())
                    .accessibilityLabel("Rank \(rank.formatted())")
            }
            if !textSize.isAccessibilitySize {
                rankingPortrait(entry)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: entry.name.isEmpty ? "Member" : entry.name)
                    .font(.body.weight(.semibold))
                    .lineLimit(textSize.isAccessibilitySize ? nil : 2)
                if !entry.score.isEmpty {
                    let score = Int64(entry.score)?.formatted() ?? entry.score
                    Text(verbatim: score)
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(KakaTheme.muted)
                        .accessibilityLabel("Score \(score)")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            rankSafety(entry)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .accessibilityElement(children: .contain)
    }

    private func load(_ requested: Selection) async {
        loadedSelection = nil
        loadError = ""
        let request = UUID()
        requestID = request
        guard let session = store.session?.token, isCurrentRoom else {
            loadedSelection = requested
            loadError = "The rankings are unavailable right now."
            return
        }
        let operation: String
        let fields: [String: Any]
        let rankingKind: KakaNativeRoom.Kind? = voiceDirectory ? .voice : room?.kind
        switch rankingKind {
        case .live:
            operation = "ranking.liveRoom"
            fields = ["roomId": room?.serverID ?? 0,
                      "rankType": requested.period == .day ? "today" : requested.period.rawValue]
        case .voice:
            operation = "ranking.voice.\(requested.board.rawValue)"
            var input: [String: Any] = ["rankType": requested.period.rawValue]
            if requested.board == .contribution || requested.board == .honor {
                input["roomId"] = room?.serverID
            }
            fields = input
        case nil:
            operation = "ranking.directory"
            fields = ["boardType": requested.board == .charm ? "anchor" : "wealth",
                      "period": requested.period.rawValue]
        }
        do {
            let source = try await store.request(operation, fields)
            let directoryUser: Int64?
            if room == nil && !voiceDirectory { directoryUser = try await KakaAccountStore.shared.remoteUserID(session: session) }
            else { directoryUser = nil }
            guard !Task.isCancelled, requestID == request, requested == selection,
                  store.session?.token == session, isCurrentRoom else { return }
            if voiceDirectory || room?.kind == .voice {
                guard let contents = source as? [String: Any],
                      contents["rankList"] == nil || contents["rankList"] is NSNull || contents["rankList"] is [[String: Any]] else {
                    throw KakaRemoteClient.Fault.response
                }
                let rows = contents["rankList"] as? [[String: Any]] ?? []
                entries = rows.enumerated().compactMap { index, fields in
                    Entry(fields, index: index, voice: true, scoreField: "rankValue", fallbackRank: Int64(index + 1))
                }
                let mine = (contents["myRank"] as? [String: Any]).flatMap { Entry($0, index: -1, voice: true, scoreField: "rankValue") }
                if let id = mine?.userID, entries.contains(where: { $0.userID == id }) { ownEntry = nil }
                else { ownEntry = mine }
            } else {
                let rows = KakaRoomFields.rows(source, keys: ["rows", "records", "roster", "data", "result", "items", "rankList"])
                let scoreField = room == nil ? "num" : "costNum"
                entries = rows.enumerated().compactMap { index, fields in
                    Entry(fields, index: index, voice: false, scoreField: scoreField)
                }
                .filter { room != nil || $0.userID != nil || !$0.name.isEmpty }
                .sorted { ($0.rank ?? .max, $0.id) < ($1.rank ?? .max, $1.id) }
                ownEntry = directoryUser.flatMap { id in entries.first { $0.userID == id } }
            }
            loadedSelection = requested
        } catch {
            guard !Task.isCancelled, requestID == request, requested == selection,
                  store.session?.token == session, isCurrentRoom else { return }
            loadedSelection = requested
            loadError = store.message(error)
        }
    }

    private var isCurrentRoom: Bool {
        guard let visit else { return room == nil }
        return KakaNativeRoomRuntime.shared.owns(visit)
    }
}

@MainActor
struct KakaHostGiftWallSheet: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    let host: KakaNativeHost
    @State private var received = true
    @State private var receivedGifts: [Gift] = []
    @State private var sentGifts: [Gift] = []
    @State private var loaded = false
    @State private var loading = false
    @State private var loadError = ""

    private struct Gift: Identifiable {
        let id: Int
        let name: String
        let art: URL?
        let quantity: Int64?
    }

    var body: some View {
        KakaRoomSheet(title: "Gift wall", locked: false, art: .gift) {
            KakaGiftCollectionCover(name: host.name, portrait: host.portrait)
            giftDirection
            if loading || !loaded && loadError.isEmpty {
                KakaRhythmProgress(title: "Loading gift wall")
                    .padding(.vertical, 24)
                    .frame(maxWidth: .infinity)
            } else if !loadError.isEmpty {
                KakaGiftTrayStatus(message: loadError)
                KakaRoomButton(title: "Try again") { Task { await load() } }
            } else {
                let gifts = received ? receivedGifts : sentGifts
                if gifts.isEmpty {
                    KakaGiftTrayEmpty(title: received ? "No gifts received yet." : "No gifts sent yet.")
                } else {
                    giftDisplay(gifts)
                }
            }
        }
        .task(id: host.id) { await load() }
    }

    private var giftDirection: some View {
        KakaRoomActionGroup {
            directionButton("Received", count: receivedGifts.count, showsReceived: true)
            directionButton("Sent", count: sentGifts.count, showsReceived: false)
        }
        .padding(4)
        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Gift direction")
    }

    private func directionButton(_ title: String, count: Int, showsReceived: Bool) -> some View {
        let selected = received == showsReceived
        let showsCount = loaded && !loading && loadError.isEmpty
        let shape = RoundedRectangle(cornerRadius: 12)
        return Button { received = showsReceived } label: {
            VStack(spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(selected ? KakaTheme.ink : KakaTheme.muted)
                if showsCount {
                    Text(count.formatted())
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(selected ? KakaTheme.liveAccent : KakaTheme.muted)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(selected ? KakaTheme.accent.opacity(0.12) : .clear, in: shape)
            .overlay {
                if selected {
                    shape.strokeBorder(KakaTheme.accent.opacity(0.24)).allowsHitTesting(false)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(KakaRoomCardPressStyle())
        .accessibilityLabel(title)
        .accessibilityValue(showsCount ? (count == 1 ? "1 gift entry" : "\(count.formatted()) gift entries") : "")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder
    private func giftDisplay(_ gifts: [Gift]) -> some View {
        if textSize.isAccessibilitySize {
            LazyVStack(spacing: 10) {
                ForEach(gifts) { gift in giftCard(gift) }
            }
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 98), spacing: 10, alignment: .top)], spacing: 10) {
                ForEach(gifts) { gift in giftCard(gift) }
            }
        }
    }

    private func giftCard(_ gift: Gift) -> some View {
        Group {
            if textSize.isAccessibilitySize {
                HStack(spacing: 12) {
                    giftArtwork(gift)
                        .frame(width: 65)
                    giftCaption(gift, alignment: .leading)
                }
                .padding(8)
            } else {
                VStack(spacing: 0) {
                    giftArtwork(gift)
                    giftCaption(gift, alignment: .center)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func giftArtwork(_ gift: Gift) -> some View {
        KakaNativeImage(asset: "line-gift.png", remote: gift.art)
            .scaledToFit()
            .frame(height: 62)
            .padding(7)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }

    private func giftCaption(_ gift: Gift, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 4) {
            Text(gift.name)
                .font(.footnote.weight(.semibold))
                .lineLimit(textSize.isAccessibilitySize ? nil : 2)
                .multilineTextAlignment(alignment == .leading ? .leading : .center)
                .fixedSize(horizontal: false, vertical: true)
            if let quantity = gift.quantity {
                Text("×\(quantity.formatted())")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(KakaTheme.liveAccent)
                    .accessibilityLabel("Quantity \(quantity.formatted())")
            }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 55, alignment: alignment == .leading ? .leading : .center)
    }

    private func load() async {
        guard !loading else { return }
        guard let session = store.session?.token else {
            loadError = "The gift wall is unavailable."
            return
        }
        loading = true
        loadError = ""
        defer { loading = false }
        do {
            let source = try await store.request("getHost", ["userId": host.id])
            guard !Task.isCancelled, session == store.session?.token else { return }
            guard let fields = source as? [String: Any] else { throw KakaRemoteClient.Fault.response }
            let profile = (fields["detail"] as? [String: Any]) ?? (fields["profile"] as? [String: Any]) ?? fields
            if let id = KakaRoomFields.id(profile, keys: ["userId", "id"]), id != host.id {
                throw KakaRemoteClient.Fault.response
            }
            let card = fields["giftWalls"] != nil || fields["receiveGiftWalls"] != nil ? fields : profile
            for key in ["giftWalls", "receiveGiftWalls"] {
                if let value = card[key], !(value is NSNull), !(value is [[String: Any]]) {
                    throw KakaRemoteClient.Fault.response
                }
            }
            let isAnchor = [2, 3].contains(KakaRemoteClient.userID(card["userType"]) ?? 0)
            receivedGifts = parse(card[isAnchor ? "giftWalls" : "receiveGiftWalls"])
            sentGifts = parse(card[isAnchor ? "receiveGiftWalls" : "giftWalls"])
            loaded = true
        } catch {
            guard !Task.isCancelled, session == store.session?.token else { return }
            loadError = store.message(error)
        }
    }

    private func parse(_ value: Any?) -> [Gift] {
        let gifts = value as? [[String: Any]] ?? []
        return gifts.enumerated().compactMap { index, fields in
            let name = KakaRoomFields.text(fields, "giftName")
            let art = KakaRoomFields.url(KakaRoomFields.text(fields, "giftImg"))
            guard !name.isEmpty || art != nil else { return nil }
            let quantity = KakaRemoteClient.userID(fields["giftCount"]).flatMap { $0 >= 0 ? $0 : nil }
            return Gift(id: index, name: name.isEmpty ? "Gift" : String(name.prefix(80)), art: art, quantity: quantity)
        }
    }
}

@MainActor
fileprivate struct KakaLiveWishlistSheet: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    let room: KakaNativeRoom
    let visit: UUID
    @State private var wishes: [Wish] = []
    @State private var loading = false
    @State private var loaded = false
    @State private var loadError = ""

    private struct Wish: Identifiable {
        let id: Int64
        let name: String
        let image: URL?
        let completed: Int64?
        let target: Int64?
    }

    var body: some View {
        KakaRoomSheet(title: "Gift wish list", locked: false, art: .gift) {
            KakaGiftCollectionCover(name: room.host?.name ?? room.title, portrait: room.host?.portrait ?? room.cover)
            if loading || !loaded && loadError.isEmpty {
                KakaRhythmProgress(title: "Loading gift wishes")
                    .padding(.vertical, 24)
                    .frame(maxWidth: .infinity)
            } else if !loadError.isEmpty {
                KakaGiftTrayStatus(message: loadError)
                KakaRoomButton(title: "Try again") { Task { await load() } }
            } else if wishes.isEmpty {
                KakaGiftTrayEmpty(title: "The host hasn’t added any gift wishes.")
            } else {
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(wishes) { wish in wishRow(wish) }
                }
            }
        }
        .task { await load() }
    }

    private func wishRow(_ wish: Wish) -> some View {
        let shape = RoundedRectangle(cornerRadius: 15, style: .continuous)
        let art = KakaNativeImage(asset: "line-gift.png", remote: wish.image)
            .scaledToFit()
            .frame(width: 62, height: 62)
            .padding(5)
            .background(KakaTheme.base, in: RoundedRectangle(cornerRadius: 11))
            .accessibilityHidden(true)
        return Group {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    art
                    wishDetails(wish)
                }
            } else {
                HStack(spacing: 12) {
                    art
                    wishDetails(wish)
                }
            }
        }
        .padding(10)
        .background(KakaTheme.surface, in: shape)
        .overlay { shape.strokeBorder(KakaTheme.line).allowsHitTesting(false) }
        .accessibilityElement(children: .combine)
    }

    private func wishDetails(_ wish: Wish) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(wish.name)
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            if let completed = wish.completed, let target = wish.target {
                Text("\(completed.formatted()) of \(target.formatted()) received")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(KakaTheme.muted)
                ProgressView(value: Double(min(completed, target)), total: Double(target))
                    .tint(KakaTheme.liveAccent)
                    .accessibilityHidden(true)
                if completed >= target {
                    HStack(spacing: 4) {
                        KakaNativeImage(asset: "line-check.png")
                            .scaledToFit()
                            .frame(width: 16, height: 16)
                            .accessibilityHidden(true)
                        Text("Goal reached")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(KakaTheme.liveAccent)
                    }
                }
            } else if let completed = wish.completed {
                Text("\(completed.formatted()) received")
                    .font(.caption.monospacedDigit()).foregroundStyle(KakaTheme.muted)
            } else if let target = wish.target {
                Text("Goal: \(target.formatted())")
                    .font(.caption.monospacedDigit()).foregroundStyle(KakaTheme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func load() async {
        guard !loading, let session = store.session?.token, isActive(session) else {
            if !loading { loadError = "The live room is unavailable." }
            return
        }
        loading = true
        loadError = ""
        defer { loading = false }
        do {
            let response = try await store.request("live.wishlist", ["roomId": room.serverID])
            guard !Task.isCancelled, store.session?.token == session, isActive(session) else { return }
            var seen = Set<Int64>()
            wishes = KakaRoomFields.rows(response, keys: ["rows"]).compactMap { fields in
                let name = KakaRoomFields.text(fields, "giftName")
                guard let id = KakaRoomFields.id(fields, keys: ["giftId"]), !name.isEmpty, seen.insert(id).inserted else { return nil }
                let completed = KakaRemoteClient.userID(fields["completeGiftNum"]).flatMap { $0 >= 0 ? $0 : nil }
                return Wish(id: id, name: String(name.prefix(80)), image: KakaRoomFields.url(KakaRoomFields.text(fields, "giftSmallImg")),
                            completed: completed, target: KakaRoomFields.id(fields, keys: ["giftNum"]))
            }
            loaded = true
        } catch {
            guard !Task.isCancelled, store.session?.token == session, isActive(session) else { return }
            loadError = store.message(error)
        }
    }

    private func isActive(_ session: UUID) -> Bool {
        let runtime = KakaNativeRoomRuntime.shared
        return room.kind == .live && runtime.owns(visit)
            && runtime.media.isLiveAudience(roomID: room.serverID, session: session, hostID: nil, channel: nil)
    }
}

private struct KakaGiftCollectionCover: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let name: String
    let portrait: URL?

    var body: some View {
        HStack(spacing: 10) {
            if !textSize.isAccessibilitySize, let portrait {
                KakaPortrait(url: portrait, size: 37)
            }
            Text(name)
                .font(.title3.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
    }
}

@MainActor
private struct KakaPrivateMedia: View {
    let media: Int64
    let record: Int64
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.scenePhase) private var phase
    @State private var price: Int64?
    @State private var url: URL?
    @State private var player: AVPlayer?
    @State private var busy = false
    @State private var feedback = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let player {
                KakaRoomGiftEffect.VideoSurface(player: player).frame(height: 200)
                HStack {
                    KakaStudioButton(title: "Play") { player.play() }
                    KakaStudioButton(title: "Pause") { player.pause() }
                }
            } else if let url {
                KakaChatPhotoThumbnail(url: url, sender: "Private media")
            } else if let price {
                KakaStudioButton(title: "Unlock for \(price) diamonds") { Task { await check(approved: price) } }
                KakaStudioButton(title: "Cancel") { self.price = nil }
            } else {
                KakaStudioButton(title: "View private media") { Task { await check() } }
            }
            if busy { KakaRhythmProgress(title: "Checking access…") }
            if !feedback.isEmpty { Text(feedback).font(.caption) }
        }
        .disabled(busy)
        .onChange(of: phase) { if $0 != .active { player?.pause() } }
        .onDisappear { player?.pause() }
        .onChange(of: store.session?.token) { _ in
            player?.pause()
            player = nil
            url = nil
            price = nil
        }
    }

    // A locked record is not a quote. Never infer the charge from a chat attachment.
    private func quotedCost(_ row: KakaV2API.ImPrivateCheckResult.RowsValue) -> Int64? {
        guard let data = row.raw as? KakaMemberFields, let cost = data.number("giftPrice"), cost >= 0 else { return nil }
        return cost
    }

    private func check(approved: Int64? = nil) async {
        guard !busy, let owner = store.session?.token else { return }
        busy = true
        price = nil
        feedback = ""
        defer { busy = false }
        do {
            let entry = try await store.withAPI { api in
                let result = try await api.imPrivateCheck(privateIds: [media])
                guard let row = result.rows?.first(where: { $0.privateId == media && $0.del == 0 }) else {
                    throw KakaAccountStore.Failure.unavailable
                }
                if row.lockStatus == 0, let approved, quotedCost(row) == approved {
                    guard owner == store.session?.token, phase == .active else { throw CancellationError() }
                    _ = try await api.imPrivateUnlock(recordId: record, privateId: media)
                    let refreshed = try await api.imPrivateCheck(privateIds: [media])
                    guard let active = refreshed.rows?.first(where: { $0.privateId == media && $0.del == 0 && $0.lockStatus == 1 }) else {
                        throw KakaAccountStore.Failure.rejected
                    }
                    return active
                }
                return row
            }
            if entry.lockStatus == 0, let cost = quotedCost(entry) {
                price = cost
                if approved != nil { feedback = "The price changed. Review it before unlocking." }
            } else if entry.lockStatus == 0 {
                feedback = "The unlock price is unavailable. No diamonds were spent."
            } else if entry.lockStatus == 1, let link = KakaChatAttachment.remoteURL(entry.privateUrl) {
                if ["mp4", "m4v", "m3u8", "mov"].contains(link.pathExtension.lowercased()) {
                    let playback = try await KakaAccountStore.shared.playbackURL(link)
                    guard owner == store.session?.token, phase == .active else { return }
                    player = AVPlayer(url: playback)
                } else { url = link }
            } else { feedback = "This media is no longer available." }
        } catch { feedback = store.message(error) }
    }
}
