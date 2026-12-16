import SwiftUI
import UIKit
import WebKit
import AVFoundation
import Combine

// Each section owns its request and presentation. No server-provided route is executable.
enum MemberSection: String, Identifiable {
    case events = "Party events", online = "Online now", friends = "Friends", fans = "Followers"
    case connections = "CP Space", hosts = "Discover hosts", support = "Support ratings"
    case stars = "Weekly stars", games = "Game rewards", leaderboards = "Leaderboards", packs = "Welcome pack"
    case invite = "Invitations", clubs = "Club applications", blocked = "Blocked accounts", reports = "My reports"
    case gifts = "Gift wall", medals = "Medals", items = "Inventory", vehicles = "Vehicles"
    case tasks = "Tasks", levels = "Level benefits", vip = "VIP benefits", cards = "Chat cards"
    case balance = "Diamond history", exchanges = "Gem history", bonuses = "Recharge rewards", rebates = "Daily rebates"
    var id: String { rawValue }

    @MainActor var title: String {
        if self == .packs && !KakaServiceBridge.supports(.firstPackGetEntryInfo) { return "Events" }
        return rawValue
    }

    @MainActor var isAvailable: Bool {
        if self == .support {
            return KakaServiceBridge.supports(.customerServiceTicketsPendingRating)
                && KakaServiceBridge.supports(.customerServiceTicketsRating)
                && KakaServiceBridge.supports(.customerServiceTicketsRatingSubmit)
        }
        return true
    }

    // Preserve the logical tab numbers used by requests, actions, and checkout.
    @MainActor var availableTabs: [Int] {
        tabs.indices.filter { index in
            switch (self, index) {
            case (.hosts, 4): return KakaServiceBridge.supports(.homeTags)
            case (.bonuses, 1): return KakaServiceBridge.supports(.agentGetAgentUserList)
            case (.packs, 0): return KakaServiceBridge.supports(.firstPackGetEntryInfo)
                && KakaServiceBridge.supports(.firstPackClaim)
            default: return true
            }
        }
    }

    var sheetArt: VavaSheetArt {
        switch self {
        case .blocked, .reports, .support: return .account
        case .gifts, .packs, .bonuses: return .gift
        case .hosts, .stars, .leaderboards, .games: return .live
        case .balance, .exchanges, .rebates, .levels, .vip, .medals, .items, .vehicles, .tasks: return .studio
        case .events, .online, .friends, .fans, .connections, .invite, .clubs, .cards: return .voice
        }
    }

    var tabs: [String] {
        switch self {
        case .hosts:
            var options = ["Online", "Live", "Following", "Featured", "Topics"]
            #if DEBUG
            options.append("Review catalog")
            #endif
            return options
        case .online: return ["Following", "Connections", "In a room"]
        case .friends: return ["Friends", "Following", "Party following", "Party followers"]
        case .connections: return ["Relations", "Levels"]
        case .levels: return ["My benefits", "All levels"]
        case .games: return ["Tasks", "Ranking", "Full screen", "Mini games"]
        case .packs: return ["Welcome", "Events"]
        case .bonuses: return ["Rewards", "Service providers"]
        case .vip: return ["Benefits", "Plans"]
        case .leaderboards: return ["Charm", "Wealth", "Couples"]
        case .tasks: return ["My tasks", "Recent rewards"]
        case .events: return ["All", "Subscribed", "Created"]
        case .gifts: return ["All", "Lit", "Unlit"]
        case .rebates: return ["Today", "History", "Plans", "Past plans", "Available plans"]
        case .invite: return ["My code", "Invited", "Top inviters", "Recent rewards"]
        case .medals: return ["Collection", "Wearing", "Party badges"]
        default: return []
        }
    }

    var paged: Bool {
        switch self {
        case .events, .friends, .fans, .blocked, .reports, .items, .balance, .exchanges, .rebates, .hosts, .connections: return true
        default: return false
        }
    }
}

// Stable hit areas, even when the labels need more than one viewport.
struct KakaSectionPicker: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var indicator
    let titles: [String]
    let selected: Int
    var compact = false
    let select: (Int) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: compact ? 6 : 20) {
                    ForEach(titles.indices, id: \.self) { index in
                        let active = index == selected
                        Button {
                            if !active { select(index) }
                        } label: {
                            Text(titles[index])
                                .font(compact ? .subheadline.weight(.medium) : .headline)
                                .fixedSize()
                                .foregroundStyle(active ? (compact ? KakaTheme.base : KakaTheme.ink) : KakaTheme.muted)
                                .padding(.horizontal, compact ? 14 : 0)
                                .padding(.vertical, 7)
                                .background {
                                    if compact && active {
                                        Capsule().fill(KakaTheme.accent)
                                            .matchedGeometryEffect(id: "compact", in: indicator)
                                            .allowsHitTesting(false)
                                    }
                                }
                                .frame(minWidth: 44, minHeight: 44)
                                .overlay(alignment: .bottom) {
                                    if !compact && active {
                                        Capsule().fill(KakaTheme.accent)
                                            .frame(width: 20, height: 3)
                                            .matchedGeometryEffect(id: "section", in: indicator)
                                            .allowsHitTesting(false)
                                    }
                                }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(active ? .isSelected : [])
                        .id(index)
                    }
                }
                .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: selected)
            }
            .onChange(of: selected) { index in
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) {
                    proxy.scrollTo(index, anchor: .center)
                }
            }
        }
    }
}

private extension MemberSection {
    var symbol: String {
        switch self {
        case .events: return "line-voice.png"
        case .friends, .clubs: return "line-people.png"
        case .online: return "line-signal.png"
        case .hosts: return "line-live.png"
        case .fans, .connections: return "line-follow.png"
        case .invite: return "line-share.png"
        case .medals, .stars, .leaderboards: return "line-ranks.png"
        case .gifts, .packs, .bonuses: return "line-gift.png"
        case .tasks: return "line-check.png"
        case .games: return "line-play.png"
        case .levels, .vip: return "line-profile.png"
        case .cards: return "line-chat.png"
        case .balance, .exchanges, .rebates: return "line-wallet.png"
        case .blocked: return "line-stop.png"
        case .reports: return "line-info.png"
        case .support: return "line-help.png"
        case .items, .vehicles: return "line-bookmark.png"
        }
    }
}

struct KakaMemberCenter: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var selected: MemberSection?
    @State private var circleCounts: [MemberSection: Int64] = [:]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var category = 0
    #if DEBUG
    @State private var checks = false
    #endif

    var body: some View {
        KakaRoomSheet(title: "Community", locked: false, art: .live) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: textSize >= .xxLarge ? 1 : 2), spacing: 10) {
                KakaActionTile(title: "Moments", detail: "Photos & posts", icon: "photo", tint: KakaTheme.accent) {
                    dismiss()
                    store.select(.moments)
                }
                KakaActionTile(title: "Party events", detail: "Upcoming rooms", icon: "voice", tint: KakaTheme.voiceAccent) {
                    selected = .events
                }
            }
            KakaSectionPicker(titles: ["People", "Collection", "Rewards", "Account"], selected: category) { index in
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { category = index }
            }
            switch category {
            case 0:
                group("My circle", [.online, .friends, .fans, .connections, .invite, .clubs])
                group("Discover", [.hosts, .stars, .leaderboards])
            case 1:
                group("My collection", [.gifts, .medals, .items, .vehicles])
            case 2:
                group("Earn", [.tasks, .cards, .games, .packs])
                group("Benefits", [.levels, .vip, .bonuses, .rebates])
            default:
                group("Transactions", [.balance, .exchanges])
                group("Privacy & support", [.blocked, .reports, .support])
                #if DEBUG
                KakaStudioRow(title: "Developer checks", detail: "Debug only", icon: "line-sliders.png") { checks = true }
                #endif
            }
        }
        .fullScreenCover(item: $selected) { section in MemberList(section: section) }
        .task(id: store.session?.token) {
            circleCounts = [:]
            guard let profile = try? await store.withAPI({ try await $0.userInfo() }) else { return }
            if let friends = profile.friendNum, friends >= 0 { circleCounts[.friends] = friends }
            if let followers = profile.fansNum, followers >= 0 { circleCounts[.fans] = followers }
        }
        #if DEBUG
        .fullScreenCover(isPresented: $checks) { KakaDeveloperChecks() }
        #endif
    }

    private func group(_ name: String, _ sections: [MemberSection]) -> some View {
        let columns = [GridItem(.adaptive(minimum: textSize >= .xxLarge ? 220 : 92), spacing: 8)]
        return VStack(alignment: .leading, spacing: 10) {
            Text(name).font(.headline).accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(sections.filter { $0.isAvailable }) { section in
                    Button { selected = section } label: {
                        VStack(spacing: 8) {
                            KakaNativeImage(asset: section.symbol).scaledToFit()
                                .frame(width: 25, height: 25)
                                .foregroundStyle(category == 0 ? KakaTheme.voiceAccent : KakaTheme.accent)
                                .accessibilityHidden(true)
                            Text(circleCounts[section].map { "\(section.title) · \($0)" } ?? section.title)
                                .font(.footnote.weight(.medium))
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 5).padding(.vertical, 12)
                        .frame(maxWidth: .infinity, minHeight: 90, maxHeight: .infinity)
                        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(KakaPressStyle())
                }
            }
        }
    }
}

struct KakaPartyEvents: View {
    var body: some View { MemberList(section: .events) }
}

typealias KakaMemberFields = [String: Any]

extension Dictionary where Key == String, Value == Any {
    func string(_ key: String) -> String {
        if let number = self[key] as? NSNumber { return number.stringValue }
        return KakaRoomFields.text(self, key)
    }
    func number(_ key: String) -> Int64? { KakaRemoteClient.userID(self[key]) }
    func flag(_ key: String) -> Bool { KakaRoomFields.flag(self[key]) }
    func picture(_ key: String) -> URL? { KakaRoomFields.url(string(key)) }
    func dateLabel(_ key: String) -> String {
        guard let ms = number(key), ms > 0 else { return string(key) }
        return Date(timeIntervalSince1970: Double(ms) / 1000).formatted(date: .abbreviated, time: .shortened)
    }
}

struct MemberRow: Identifiable {
    let id = UUID()
    var data: KakaMemberFields
}

private struct VavaCampaignDetails: View {
    let fields: KakaMemberFields
    @State private var standings: MemberRow?

    var body: some View {
        let rounds = KakaRoomFields.rows(fields, keys: ["subActivityList"]).filter {
            $0.string("activityId").isEmpty || $0.number("activityId") == fields.number("id")
        }
        let name = fields.string("activityName")
        KakaRoomSheet(title: name.isEmpty ? "Event" : name, locked: false, art: .gift) {
            if let banner = fields.picture("banner") ?? fields.picture("backgroundImage") {
                KakaNativeImage(asset: "line-gift.png", remote: banner).scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .accessibilityHidden(true)
            }
            dates(fields, start: "startTime", end: "endTime")
            if !fields.string("activityRule").isEmpty {
                Text(verbatim: fields.string("activityRule")).fixedSize(horizontal: false, vertical: true)
            }
            ForEach(rounds.indices, id: \.self) { index in
                roundCard(rounds[index], index: index)
            }
        }
        .fullScreenCover(item: $standings) { board in
            VavaMemberDetail(section: .stars, item: board.data)
        }
    }

    @ViewBuilder private func dates(_ data: KakaMemberFields, start: String, end: String) -> some View {
        let range = [data.dateLabel(start), data.dateLabel(end)].filter { !$0.isEmpty }
        if !range.isEmpty {
            Text(range.joined(separator: " – ")).font(.subheadline).foregroundStyle(KakaTheme.muted)
        }
    }

    private func roundCard(_ round: KakaMemberFields, index: Int) -> some View {
        let name = round.string("subActivityName")
        let title = name.isEmpty ? "Round \(index + 1)" : name
        let gifts = KakaRoomFields.rows(round, keys: ["gifts"]).filter { $0.number("vaild") != 0 }
        return VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            dates(round, start: "subStartTime", end: "subEndTime")
            ForEach(gifts.indices, id: \.self) { i in
                let gift = gifts[i]
                HStack(spacing: 10) {
                    if let art = gift.picture("giftSmallImg") ?? gift.picture("giftImg") {
                        KakaNativeImage(asset: "line-gift.png", remote: art).scaledToFit()
                            .frame(width: 40, height: 40).accessibilityHidden(true)
                    }
                    Text(gift.string("giftName"))
                    Spacer(minLength: 0)
                    if let cost = gift.number("giftPrice"), cost >= 0 {
                        Text("\(cost) diamonds").font(.footnote).foregroundStyle(KakaTheme.muted)
                    }
                }
            }
            if let id = round.number("id"), id > 0 {
                KakaStudioButton(title: "View leaderboard") {
                    standings = MemberRow(data: ["subActivityId": id, "subActivityName": title])
                }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .modifier(KakaControlSurface(fill: KakaTheme.surface))
    }
}

private struct VavaConnectionBenefits: View {
    let fields: KakaMemberFields

    var body: some View {
        let benefits = KakaRoomFields.rows(fields, keys: ["benefits"])
        ForEach(benefits.indices, id: \.self) { i in
            let benefit = benefits[i]
            let text = benefit.string("benefitRemark")
            if !text.isEmpty {
                HStack(spacing: 10) {
                    if let url = benefit.picture("propIcon") {
                        KakaNativeImage(asset: "line-gift.png", remote: url).scaledToFit()
                            .frame(width: 38, height: 38).accessibilityHidden(true)
                    }
                    Text(verbatim: text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    if benefit.flag("unlocked") {
                        KakaGlyph("check", size: 17).foregroundStyle(KakaTheme.voiceAccent).accessibilityLabel("Unlocked")
                    }
                }
            }
        }
    }
}

@MainActor
struct MemberList: View {
    @EnvironmentObject private var store: KakaNativeStore
    let section: MemberSection
    @State private var selectedIndex = 0
    private var tab: Int {
        let available = section.availableTabs
        return available.indices.contains(selectedIndex) ? available[selectedIndex] : 0
    }
    @State private var page = 1
    @State private var more = false
    @State private var rows: [MemberRow] = []
    @State private var header: KakaMemberFields = [:]
    @State private var loading = false
    @State private var changing = false
    @State private var feedback = ""
    @State private var entry = ""
    @State private var exchange: Int64?
    @State private var offers: [KakaCommerce.MemberOffer] = []
    @State private var checkout: KakaCommerce.MemberOffer?
    @State private var orderNumber: String?
    @State private var purchaseMessage = ""
    @State private var score = 0
    @State private var selected: MemberRow?
    @State private var creatingEvent = false
    @State private var sharing = false
    @State private var game: GameSession?
    @State private var campaign: MemberRow?
    @State private var reviewStatus = false
    @State private var period = 1
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var currentRequest = UUID()
    private let size = 20

    private var visibleRows: [MemberRow] {
        let blocked = store.blockedMemberIDs
        guard !blocked.isEmpty else { return rows }
        return rows.filter { row in
            let data = row.data
            switch section {
            case .events, .online, .friends, .fans, .hosts, .leaderboards:
                return !blocked.contains(data.number("userId") ?? 0)
                    && !blocked.contains(data.number("anchorUid") ?? 0)
            case .connections:
                return !blocked.contains(data.number("targetUserId") ?? 0)
            case .stars:
                return !blocked.contains((data["topUser"] as? KakaMemberFields)?.number("userId") ?? 0)
            case .invite where tab == 1:
                return !blocked.contains(data.number("uid") ?? 0)
            case .tasks where tab == 1, .games where tab == 1, .bonuses where tab == 1:
                return !blocked.contains(data.number("userId") ?? 0)
            default: return true
            }
        }
    }

    var body: some View {
        let visible = visibleRows
        let titles = section.tabs
        let options = section.availableTabs.map { titles[$0] }
        return KakaRoomSheet(title: section.title, locked: changing, art: section.sheetArt) {
            if options.count > 1 {
                KakaSectionPicker(titles: options, selected: selectedIndex) { index in
                    // Never display the previous tab's actions against the new endpoint.
                    currentRequest = UUID()
                    rows = []
                    header = [:]
                    more = false
                    feedback = ""
                    selectedIndex = index
                }
            }
            if section == .leaderboards {
                KakaSectionPicker(titles: ["Today", "This week"], selected: period, compact: true) {
                    period = $0
                }
            }
            if section == .clubs {
                HStack {
                    TextField("Club ID", text: $entry).keyboardType(.numberPad)
                        .padding(13).modifier(KakaControlSurface(fill: KakaTheme.surface))
                    Button {
                        if let id = Int64(entry), id > 0 { selected = MemberRow(data: ["clubId": id]) }
                    } label: {
                        KakaNativeImage(asset: "line-search.png").scaledToFit().frame(width: 21, height: 21)
                            .frame(width: 46, height: 46).modifier(KakaControlSurface())
                    }.buttonStyle(.plain).accessibilityLabel("Find club").disabled((Int64(entry) ?? 0) <= 0)
                }
            }
            if section == .events && tab == 2 {
                KakaStudioButton(title: "Schedule an event", icon: "line-create.png", emphasis: true) { creatingEvent = true }
            }
            if !purchaseMessage.isEmpty {
                Text(purchaseMessage).font(.subheadline).foregroundStyle(KakaTheme.accent)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            if !header.isEmpty { summary }
            if !feedback.isEmpty {
                Text(feedback).font(.subheadline).foregroundStyle(KakaTheme.muted)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            if visible.isEmpty && !loading && feedback.isEmpty && showsEmptyState {
                emptyState
            }
            if section == .gifts || section == .medals || section == .vehicles {
                LazyVGrid(columns: [GridItem(textSize.isAccessibilitySize ? .flexible() : .adaptive(minimum: 124), spacing: 10)], spacing: 10) {
                    ForEach(rows) { item in collectible(item) }
                }
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(visible) { item in
                        switch section {
                        case .events: eventCard(item)
                        default: itemView(item)
                        }
                    }
                }
            }
            if loading || changing {
                KakaRhythmProgress(title: changing ? "Updating…" : "Loading…")
            } else {
                HStack {
                    if more {
                        KakaStudioButton(title: "Load more", emphasis: true) { Task { await load(next: true) } }
                    }
                    KakaStudioButton(title: "Refresh") { Task { await load() } }
                }
            }
        }
        .disabled(changing)
        .interactiveDismissDisabled(changing)
        .task(id: [tab, period]) { await load() }
        .task(id: orderNumber) { await trackOrder() }
        .fullScreenCover(item: $checkout) { offer in
            KakaRoomSheet(title: "Review purchase", locked: changing, art: .gift) {
                Text(offer.title).font(.title2.weight(.semibold))
                Text(offer.price).font(.title.monospacedDigit())
                KakaStudioButton(title: "Continue to App Store", emphasis: true) {
                    Task { await startCheckout(offer) }
                }.disabled(changing)
                if changing { KakaRhythmProgress(title: "Checking availability…") }
            }.modifier(VavaSheetPresentation(height: 308)).interactiveDismissDisabled(changing)
        }
        .fullScreenCover(isPresented: $reviewStatus, onDismiss: { Task { await load() } }) { StoreReviewStatus() }
        .fullScreenCover(item: $game) { launch in GamePlayer(session: launch) }
        .fullScreenCover(item: $campaign) { item in VavaCampaignDetails(fields: item.data) }
        .sheet(isPresented: $sharing) { KakaRoomSharing(text: invitation) }
        .fullScreenCover(isPresented: $creatingEvent, onDismiss: { Task { await load() } }) { PartyEventEditor() }
        .fullScreenCover(item: $selected, onDismiss: { Task { await load() } }) { item in
            VavaMemberDetail(section: section == .vehicles ? .items : section, item: item.data)
        }
    }

    private var invitation: String {
        var message = header.string("shareContent")
        let code = header.string("inviteCode")
        if !code.isEmpty && !message.contains(code) { message += "\n" + code }
        if let link = header.picture("shareUrl")?.absoluteString, !message.contains(link) { message += "\n" + link }
        return message.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func request(_ api: KakaV2API, user: Int64, page: Int) async throws -> Any {
        switch section {
        case .hosts:
            #if DEBUG
            // Keep the review-only dataset available for QA without changing production discovery.
            if tab == 5 {
                guard try await KakaAccountStore.shared.hasReviewCatalog(session: api.session) else {
                    throw KakaAccountStore.Failure.unavailable
                }
                return try await api.discoverAnchorReview(currentPage: page, pageSize: size).raw
            }
            #endif
            if tab == 3 { return try await api.luckySlotsRecommendAnchors(limit: 10).raw }
            if tab == 4 { return try await api.homeTags().raw }
            if tab == 1 { return try await api.discoverAnchorLive(currentPage: page, pageSize: size).raw }
            if tab == 2 { return try await api.discoverAnchorFollow(currentPage: page, pageSize: size).raw }
            return try await api.discoverAnchorOnline(currentPage: page, pageSize: size).raw
        case .connections:
            if tab == 1 { return try await api.cpConfig().raw }
            return try await api.cpList(targetUserId: user, pageNum: page, pageSize: size).raw
        case .leaderboards: return try await api.discoverUserRank(boardType: ["charm", "wealth", "couple"][tab], period: period == 0 ? "day" : "week").raw
        case .games:
            if tab == 3 { return try await api.gameHalfList().raw }
            if tab == 2 { return try await api.gameFullList(lang: "en").raw }
            if tab == 1 { return try await api.gameRetentionRank().raw }
            return try await api.gameRetentionPanel().raw
        case .stars: return try await api.weeklyStarGiftRack().raw
        case .packs:
            if tab == 1 {
                // This feed counts impressions. Fetch only on explicit presentation of Events.
                let feed = try await api.popupMergeAllPopupV2()
                return feed.activityPopups?.raw ?? KakaMemberFields()
            }
            return try await api.firstPackGetEntryInfo().raw
        case .support: return try await api.customerServiceTicketsPendingRating().raw
        case .events:
            if tab == 1 { return try await api.partyEventMySubscribed(page: page, size: size).raw }
            if tab == 2 { return try await api.partyEventMyCreated(page: page, size: size).raw }
            return try await api.partyEventList(page: page, size: size).raw
        case .online:
            if tab == 1 { return try await api.imConnectionList().raw }
            if tab == 2 { return try await api.imLiveList().raw }
            return try await api.userFollowAnchorsOnline().raw
        case .friends where tab >= 2:
            return try await api.partyRoomGetFollowInfoList(followType: tab - 2, pageIndex: page, pageSize: size).raw
        case .friends, .fans:
            let type = section == .fans ? 2 : (tab == 1 ? 3 : 1)
            return try await api.userRelations(currentPage: page, pageSize: size, type: type).raw
        case .invite:
            if tab == 1 { return try await api.inviteFissionMyInvitees().raw }
            if tab == 2 { return try await api.inviteFissionLeaderboard().raw }
            if tab == 3 { return try await api.inviteFissionMarquee().raw }
            return try await api.inviteFissionMyCode().raw
        case .clubs: return try await api.clubMyApplications().raw
        case .blocked: return try await api.userBlockList(currentPage: page, pageSize: size).raw
        case .reports: return try await api.feedbackMyList(language: "en", page: page, size: size).raw
        case .gifts: return try await api.userGiftWall(userId: user, tab: ["all", "lit", "unlit"][tab]).raw
        case .medals:
            if tab == 0 { return try await api.userMedalWall().raw }
            if tab == 2 { return try await api.partyUserGet(userId: user).raw }
            return try await api.userMedalSummary().raw
        case .items: return try await api.itemPage(pageIndex: page, pageSize: size, needTotalCount: true).raw
        case .vehicles: return try await api.vehicleWall(userId: user).raw
        case .tasks:
            if tab == 1 { return try await api.taskMarquee().raw }
            return try await api.taskList().raw
        case .levels: return try await api.userLevelDetail().raw
        case .vip:
            if tab == 1 { return try await api.vipPackages().raw }
            return try await api.vipInfo().raw
        case .cards: return try await api.chatcardBalance().raw
        case .balance: return try await api.walletDiamondFlowList(pageNum: page, pageSize: size).raw
        case .exchanges: return try await api.gemExchangeRecord(pageIndex: page, pageSize: size).raw
        case .bonuses:
            if tab == 1 { return try await api.agentGetAgentUserList().raw }
            return try await api.rechargeIncentiveInfo().raw
        case .rebates:
            if tab == 1 { return try await api.rebateHistory(page: page, size: size).raw }
            if tab == 2 { return try await api.rebatePlans().raw }
            if tab == 3 { return try await api.rebateRebateHistory().raw }
            if tab == 4 { return try await api.rebateInvestPlans().raw }
            return try await api.rebateToday().raw
        }
    }

    private func load(next: Bool = false) async {
        guard let session = store.session, !next || (more && !loading) else { return }
        let stamp = UUID()
        currentRequest = stamp
        let requestedPage = next ? page + 1 : 1
        let selectedTab = tab
        if !next { rows = []; header = [:]; more = false; offers = [] }
        loading = true
        feedback = ""
        defer { if stamp == currentRequest { loading = false } }
        do {
            let result = try await store.withAPI { api in
                try await request(api, user: session.userID, page: requestedPage)
            }
            var fields = result as? KakaMemberFields ?? [:]
            var listKeys = ["rows"]
            switch section {
            case .connections:
                listKeys = selectedTab == 1 ? ["levels"] : ["list"]
                if !next && selectedTab == 0 { fields["space"] = try await store.request(.cpSpace(targetUserId: session.userID)) }
            case .games:
                if selectedTab == 0 { listKeys = ["tasks"] }
                if selectedTab == 1 { listKeys = ["list"] }
                if selectedTab == 3 {
                    listKeys = ["allGames"]
                    if KakaRoomFields.rows(fields, keys: listKeys).isEmpty {
                        fields["allGames"] = groupedGames(fields["groupedGames"])
                    }
                }
            case .stars: listKeys = ["items"]
            case .packs where selectedTab == 1:
                listKeys = ["activityList"]
                fields["activityList"] = KakaRoomFields.rows(fields, keys: listKeys).filter {
                    $0.number("isEnable") != 0 && ($0.number("id") ?? 0) > 0
                }
            case .packs:
                listKeys = ["available"]
                let tiers = KakaRoomFields.rows(fields, keys: ["tiers", "rows"])
                let purchased = tiers.first { $0.number("packConfigId") == fields.number("boughtPackConfigId") }
                if let purchased, fields.flag("bought") {
                    fields["available"] = KakaRoomFields.rows(purchased, keys: ["awards", "rows"])
                } else if fields.flag("enabled"), fields.flag("show"), !fields.flag("bought") {
                    fields["available"] = tiers.filter { $0.number("tierStatus") == 1 }
                }
            case .support:
                if let ticket = fields.number("ticketId"), ticket > 0 {
                    let result = try await store.request(.customerServiceTicketsRating(ticketId: ticket))
                    fields = result as? KakaMemberFields ?? [:]
                }
                fields["support"] = try? await store.request(.customerServiceChannel())
            case .bonuses where selectedTab == 0:
                if let status = try? await store.request(.checkinDetail()) as? KakaMemberFields {
                    fields["bonus"] = status["rechargeBonus"]
                    fields["rechargeAwards"] = status["rechargeAwards"]
                }
            case .cards:
                fields["newbie"] = try await store.request(.chatcardNewbieStatus())
                fields["sign"] = try await store.request(.chatcardSigninInfo())
                let taskInfo = try await store.request(.chatcardTaskStatus()) as? KakaMemberFields
                fields["cardStatus"] = taskInfo
                fields["tasks"] = taskInfo?.flag("visible") == true ? taskInfo?["tasks"] : nil
                listKeys = ["tasks"]
            case .invite where selectedTab == 0:
                fields["binding"] = try await store.request(.inviteFissionBindInfo())
                fields["display"] = try? await store.request(.inviteFissionDisplayConfig())
            case .invite where selectedTab == 1: listKeys = ["last7Days"]
            case .vip:
                listKeys = selectedTab == 0 ? ["privileges"] : ["skuList"]
                if selectedTab == 1 { fields["offer"] = try? await store.request(.vipFirstPurchasePopup()) }
            case .levels: listKeys = selectedTab == 0 ? ["benefits"] : ["levelList"]
            case .medals where selectedTab == 1: listKeys = ["slots"]
            case .medals where selectedTab == 2:
                listKeys = ["medals"]
                let result = try? await store.withAPI { try await $0.configQueryByKeys(keys: "medals_num") }
                let config = result?.configs as? KakaMemberFields
                fields["badgeLimit"] = config?.number("medals_num") ?? 3
            case .exchanges where !next:
                fields["account"] = try await store.request(.userInfo())
            case .online where selectedTab == 1:
                let ids = KakaRoomFields.rows(fields, keys: ["rows"]).map { $0.string("yxAccid") }.filter { !$0.isEmpty }
                if !ids.isEmpty, let statuses = try? await store.request(.anchorBatchQueryYxStat(yxAccIds: ids)) {
                    let people = KakaRoomFields.rows(statuses, keys: ["rows"])
                    var contacts = KakaRoomFields.rows(fields, keys: ["rows"])
                    for i in contacts.indices {
                        let key = contacts[i].string("yxAccid")
                        if let match = people.first(where: { $0.string("yxAccid") == key }) {
                            contacts[i]["nickname"] = match.string("nickname")
                            contacts[i]["onlineGroupStatus"] = match["onlineGroupStatus"]
                        }
                    }
                    fields["rows"] = contacts
                }
            case .rebates where selectedTab == 0:
                fields["unclaimed"] = try? await store.request(.rebateHasUnclaimed())
                listKeys = ["calendarDays"]
            case .items where !next:
                fields["dots"] = try? await store.request(.itemRedDot())
                fields["guardian"] = try? await store.request(.guardianActiveLevels())
            case .vehicles:
                fields["dots"] = try? await store.request(.vehicleUnread())
                fields["mounts"] = try? await store.request(.mountQuickConfig())
            default: break
            }
            guard !Task.isCancelled, currentRequest == stamp, tab == selectedTab, store.session?.token == session.token else { return }
            let values = KakaRoomFields.rows(result is KakaMemberFields ? fields : result, keys: listKeys)
            let pricing = pricingSource(fields: fields, values: values)
            var products: [KakaCommerce.MemberOffer] = []
            if let (kind, templates) = pricing {
                do {
                    products = try await KakaCommerce.shared.memberOffers(templates, kind: kind, session: session.token)
                } catch {
                    guard stamp == currentRequest, !Task.isCancelled else { return }
                    feedback = store.message(error)
                }
                guard !Task.isCancelled, currentRequest == stamp, tab == selectedTab, store.session?.token == session.token else { return }
                offers = products
            }
            if !next { header = fields }
            rows += values.filter { row in
                if let (kind, _) = pricing, kind != .chatBoost {
                    if kind == .rebate && row.flag("purchased") { return true }
                    let batch = row.string(kind == .welcome ? "productId" : "batchNo")
                    return products.contains { $0.id == batch }
                }
                if section == .games && tab >= 2 {
                    return row.number("vaild") != 0 && !row.string("gameName").isEmpty
                }
                if section == .medals && tab == 1 { return row.flag("worn") }
                return true
            }.map { MemberRow(data: $0) }
            page = requestedPage
            let total = fields.number("total")
            more = section.paged && values.count == size && (section != .rebates || tab == 1)
                && (total.map { $0 > Int64(requestedPage * size) } ?? true)
            if section == .connections && selectedTab == 1 { more = false }
            if section == .hosts && (selectedTab == 3 || selectedTab == 4) { more = false }
        } catch {
            if !Task.isCancelled && stamp == currentRequest { feedback = store.message(error) }
        }
    }

    private func apply(_ request: () throws -> KakaV2Request) async {
        guard !changing, !loading else { return }
        changing = true
        defer { changing = false }
        do {
            let operation = try request()
            let response = try await store.request(operation)
            let answer = response as? KakaMemberFields
            guard (response as? Bool) != false, answer?["success"] as? Bool != false,
                  answer?["claimed"] as? Bool != false, answer?["published"] as? Bool != false else {
                throw KakaAccountStore.Failure.rejected
            }
            entry = ""
            exchange = nil
            await load()
            if feedback.isEmpty, let answer {
                switch operation.path {
                case .rebateClaim:
                    if let amount = answer.number("claimedAmount") { feedback = "Claimed \(amount) diamonds." }
                case .chatcardSigninPerform, .chatcardSigninVip:
                    if let count = answer.number("count") { feedback = "Received \(count) chat cards." }
                case .taskClaim:
                let rewards = KakaRoomFields.rows(answer, keys: ["rewards"]).compactMap { reward -> String? in
                    let type = reward.string("rewardType").replacingOccurrences(of: "_", with: " ").lowercased()
                    guard !type.isEmpty, let count = reward.number("amount"), count > 0 else { return nil }
                    return "\(count) \(type)"
                }
                if !rewards.isEmpty {
                    feedback = "Received " + rewards.joined(separator: " · ")
                } else if let amount = answer.number("rewardDiamonds"), amount > 0 {
                        feedback = "Received \(amount) diamonds."
                    }
                default: break
                }
            }
        } catch { feedback = store.message(error) }
    }

    private func groupedGames(_ payload: Any?) -> [KakaMemberFields] {
        let groups = payload as? KakaMemberFields ?? [:]
        var candidates = payload as? [KakaMemberFields] ?? []
        if !groups.string("gameId").isEmpty { candidates.append(groups) }
        for key in groups.keys.sorted() {
            if let group = groups[key] as? [KakaMemberFields] { candidates += group }
            else if let game = groups[key] as? KakaMemberFields { candidates.append(game) }
        }
        var seen = Set<String>()
        return candidates.filter { row in
            let id = row.string("gameId")
            return !id.isEmpty && row.number("vaild") != 0 && seen.insert(id).inserted
        }
    }

    private func action(_ title: String, _ request: @escaping () throws -> KakaV2Request) -> some View {
        KakaStudioButton(title: title, emphasis: true) {
            Task { await apply(request) }
        }.disabled(loading || changing)
    }

    @ViewBuilder private var summary: some View {
        switch section {
        case .stars:
            let dates = [header.dateLabel("weekStartTime"), header.dateLabel("weekEndTime")].filter { !$0.isEmpty }
            if !dates.isEmpty { Text(dates.joined(separator: " – ")).font(.subheadline).foregroundStyle(KakaTheme.muted) }
        case .cards:
            Text("\(header.string("totalCount")) chat cards").font(.title2.bold())
            if let permanent = header.number("permanentCount"), let temporary = header.number("temporaryCount") {
                Text("\(permanent) permanent · \(temporary) temporary").font(.subheadline)
                if temporary > 0, (header.number("earliestExpireTime") ?? 0) > 0 {
                    Text("Next expiry · \(header.dateLabel("earliestExpireTime"))").font(.footnote).foregroundStyle(KakaTheme.muted)
                }
            }
            if let newbie = header["newbie"] as? KakaMemberFields, newbie.flag("eligible"), !newbie.flag("claimed") {
                if let count = newbie.number("count"), let hours = newbie.number("validityHours"), hours > 0 {
                    Text("\(count) welcome cards · Valid for \(hours) hours").font(.subheadline)
                }
                action("Claim welcome cards") { try .chatcardNewbieClaim() }
            }
            if let sign = header["sign"] as? KakaMemberFields {
                if let days = sign.number("consecutiveDays"), days > 0 { Text("Day \(days) of your streak").font(.headline) }
                if sign.flag("signedToday") {
                    Text("Checked in today").foregroundStyle(KakaTheme.voiceAccent)
                } else {
                    action(sign.number("freeCount").map { "Daily check-in · \($0) cards" } ?? "Daily check-in") {
                        try .chatcardSigninPerform()
                    }
                }
                if sign.flag("boostedToday") { Text("Today’s boost is active").font(.subheadline) }
                if let boost = offers.first { purchaseButton(boost) }
                if sign.flag("isVip") && !sign.flag("vipSignedToday") {
                    action(sign.number("vipCount").map { "VIP check-in · \($0) cards" } ?? "VIP check-in") {
                        try .chatcardSigninVip()
                    }
                }
            }
            if let tasks = header["cardStatus"] as? KakaMemberFields, tasks.flag("visible"), tasks.flag("allCompleted"), !tasks.flag("claimed") {
                action("Claim task cards") { try .chatcardTaskClaim() }
            }
        case .invite where tab == 0:
            if !header.string("inviteCode").isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Your invite code").font(.subheadline).foregroundStyle(KakaTheme.muted)
                    Text(header.string("inviteCode")).font(.system(.title, design: .monospaced).bold()).textSelection(.enabled)
                    KakaStudioButton(title: "Share invitation", icon: "line-share.png") { sharing = true }
                }.padding(16).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
            }
            if let config = header["display"] as? KakaMemberFields, config.flag("available") {
                Text(config.string("rewardRuleText")).font(.subheadline)
            }
            if let binding = header["binding"] as? KakaMemberFields {
                if binding.flag("canBind") && !binding.flag("bound") {
                    TextField("Inviter’s code", text: $entry)
                        .textInputAutocapitalization(.never).disableAutocorrection(true)
                        .padding(14).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                    action("Link inviter") { try .inviteFissionBind(inviteCode: entry.trimmingCharacters(in: .whitespacesAndNewlines)) }
                        .disabled(entry.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                } else if let inviter = binding["inviter"] as? KakaMemberFields {
                    Text("Invited by \(inviter.string("nickname"))")
                }
            }
        case .invite where tab == 1:
            Text("\(header.string("totalUsersInvited")) invited · \(header.string("cumulativeReward")) earned")
        case .exchanges:
            if let account = header["account"] as? KakaMemberFields, let available = account.number("gem") {
                Text("\(available) gems · 1 diamond per gem")
                if let exchange {
                    action("Confirm \(exchange) gems for \(exchange) diamonds") { try .gemExchangeDiamond(gemNum: Decimal(exchange)) }
                    KakaStudioButton(title: "Cancel") { self.exchange = nil }
                } else if available > 0 {
                    TextField("Gems to exchange", text: $entry).keyboardType(.numberPad)
                        .padding(12).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                    if let value = Int64(entry), value > 0, value <= available {
                        KakaStudioButton(title: "Review exchange") { exchange = value }
                    }
                }
            }
        case .rebates where tab == 0:
            if let summary = header["unclaimed"] as? KakaMemberFields, summary.flag("hasUnclaimed") {
                Text("Unclaimed · \(summary.string("unclaimedAmount")) diamonds")
            }
            Text("\(header.string("todayClaimable")) diamonds available").font(.headline)
            if let claimed = header.number("claimedTotal"), let remaining = header.number("remainingClaimable") {
                Text("\(claimed) claimed · \(remaining) remaining").font(.subheadline)
            }
            if let status = header["unclaimed"] as? KakaMemberFields, let amount = status.number("tomorrowTotal"), amount > 0 {
                Text("Tomorrow · \(amount) diamonds").foregroundStyle(KakaTheme.muted)
            }
            if let status = header["unclaimed"] as? KakaMemberFields, !status.flag("riskBlocked"),
               (header.number("todayClaimable") ?? 0) > 0 {
                action("Claim today’s rebate") { try .rebateClaim() }
            }
        case .support: supportRating
        case .connections where tab == 0:
            if let space = header["space"] as? KakaMemberFields, let visible = space["visible"] as? Bool {
                action(visible ? "Hide my CP Space" : "Show my CP Space to everyone") { try .cpSpaceSwitch(visible: !visible) }
            }
        case .connections:
            if let points = header.number("pointPerDiamond") { Text("\(points) CP points per diamond").font(.subheadline) }
        case .levels:
            if let progress = header["progress"] as? KakaMemberFields, let level = progress.number("level") {
                Text("Level \(level)").font(.title2.bold())
                if progress.flag("maxLevel") {
                    Text("Highest level reached").foregroundStyle(KakaTheme.accent)
                } else if let distance = progress.number("distanceToNext"), let next = progress.number("nextLevel") {
                    Text("\(distance) points to Level \(next)").font(.subheadline)
                }
                if let growth = progress.number("growthValue") {
                    Text("\(growth) growth points").font(.footnote).foregroundStyle(KakaTheme.muted)
                }
            }
        case .medals where tab == 1:
            if let worn = header.number("wornCount"), let valid = header.number("validMedalCount") {
                Text("\(worn) worn · \(valid) active medals").font(.subheadline)
            }
        case .medals where tab == 2:
            if let limit = header.number("badgeLimit"), limit > 0 {
                Text("Wear up to \(limit) Party badges. A new one replaces the oldest when full.")
                    .font(.footnote).foregroundStyle(KakaTheme.muted)
            }
        case .games where tab >= 2:
            KakaStudioButton(title: "Pick a game for me") { chooseGame(nil) }.disabled(loading)
        case .games where tab == 1:
            if let personal = header["myRank"] as? KakaMemberFields, let rank = personal.number("rank"), rank > 0 {
                Text("My rank · \(rank)").font(.headline)
            }
            let awards = KakaRoomFields.rows(header, keys: ["awards"])
            ForEach(awards.indices, id: \.self) { index in
                let award = awards[index]
                if let start = award.number("rankFrom"), let end = award.number("rankTo") {
                    Text("Ranks \(start)–\(end) · \(award.string("name")) × \(award.string("quantity"))").font(.subheadline)
                }
            }
        case .games where tab == 0:
            if rows.contains(where: { $0.data.number("status") == 1 }) {
                action("Collect all rewards") { try .gameRetentionClaimAll() }
            }
        case .bonuses:
            VavaCheckInSchedule(fields: header, recharge: true)
            if let bonus = header["bonus"] as? KakaMemberFields, bonus.flag("thresholdMet") && !bonus.flag("bonusClaimed") {
                action("Collect check-in bonus") { try .checkinBonusPerform() }
            }
        case .vip where tab == 1:
            if !offers.isEmpty, let offer = header["offer"] as? KakaMemberFields,
               offer.flag("show"), offer.flag("enabled"), let ratio = offer.number("discountPercent"), (1..<100).contains(ratio) {
                Text("First purchase · \(100 - ratio)% off").font(.subheadline)
            }
        case .vip:
            Text(header.flag("isVip") ? "\(header.string("remainingDays")) days left" : "VIP privileges").font(.headline)
            if header.flag("isVip"), (header.number("expireMs") ?? 0) > 0 {
                Text("Expires \(header.dateLabel("expireMs"))").font(.footnote).foregroundStyle(KakaTheme.muted)
            }
        case .items:
            if let guardian = header["guardian"] as? KakaMemberFields, let levels = guardian["levels"] as? [Int], !levels.isEmpty {
                let labels = levels.compactMap { [1: "Bronze", 2: "Silver", 3: "Gold"][$0] }
                Text("Guardian · \(labels.joined(separator: ", "))")
            }
            if (header["dots"] as? KakaMemberFields)?.flag("hasNew") == true { action("Mark as seen") { try .itemMarkRead() } }
            if (header["dots"] as? KakaMemberFields)?.flag("hasExpiring") == true {
                Text("Some items expire soon.").font(.subheadline).foregroundStyle(KakaTheme.liveAccent)
            }
        case .vehicles:
            if let mounts = header["mounts"] as? KakaMemberFields, let owned = mounts["ownedMounts"] as? [Any] {
                Text("\(owned.count) vehicles in your collection")
            }
            if (header["dots"] as? KakaMemberFields)?.flag("hasUnread") == true { action("Mark as seen") { try .vehicleMarkRead() } }
        default: EmptyView()
        }
    }


    @ViewBuilder private var supportRating: some View {
        if let support = header["support"] as? KakaMemberFields {
            Text(support.string("name")).font(.headline)
        }
        if let ticket = header.number("ticketId"), header.number("ratingStatus") == 1 {
            Text("Rate your support experience").font(.headline)
            HStack {
                ForEach(1...5, id: \.self) { value in
                    KakaStudioButton(title: String(value), emphasis: score == value) { score = value }
                }
            }
            TextField("Optional feedback", text: $entry)
                .padding(12).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            action("Send rating") {
                try .customerServiceTicketsRatingSubmit(ticketId: ticket, score: score, reason: entry.isEmpty ? nil : entry)
            }.disabled(score == 0 || entry.utf16.count > 1000)
        } else { Text("No tickets awaiting a rating.").foregroundStyle(KakaTheme.muted) }
    }

    private func labels(_ row: KakaMemberFields) -> (String, String, URL?) {
        let name = row.string("nickname")
        let icon = row.picture("icon")
        switch section {
        case .support: return (name, "", icon)
        case .connections:
            if tab == 1 { return ("Level \(row.string("cpLevel"))", row.string("cpThreshold"), nil) }
            return (row.string("targetNickname"), "\(row.string("cpDays")) days · Level \(row.string("cpLevel"))", row.picture("targetAvatar"))
        case .hosts where tab == 4:
            let tags = KakaRoomFields.rows(row, keys: ["childrenTags"]).map { $0.string("tagName") }
            return (row.string("tagName"), tags.joined(separator: " · "), nil)
        case .hosts: return (name, row.string("anchorLevelName"), icon)
        case .leaderboards:
            let pair = [name, row.string("anchorNickname")].filter { !$0.isEmpty }.joined(separator: " & ")
            return (pair, "Rank \(row.string("rank"))", icon ?? row.picture("anchorIcon"))
        case .games:
            if tab >= 2 {
                let online = row.number("onlineCount").map { "\($0) online" } ?? ""
                let tags = [row.flag("isNew") ? "New" : "", row.flag("isRecommend") ? "Recommended" : "", online]
                return (row.string("gameName"), tags.filter { !$0.isEmpty }.joined(separator: " · "), row.picture("listPageIcon"))
            }
            if tab == 1 { return (name, "Rank \(row.string("rank"))", row.picture("avatarUrl")) }
            return (row.string("taskName"), "\(row.string("currentValue")) / \(row.string("targetValue"))", row.picture("rewardImage"))
        case .stars:
            let winner = row["topUser"] as? KakaMemberFields
            var stats = [String]()
            if let count = row.number("topGiftCount") { stats.append("\(count) gifts") }
            if let mine = row.number("myGiftCount") { stats.append("Mine · \(mine)") }
            if row.flag("currentUserTop") { stats.append("You’re leading") }
            else if let left = row.number("remainingGiftCount"), left > 0 { stats.append("\(left) to go") }
            return (winner?.string("nickname") ?? "Weekly star", stats.joined(separator: " · "), winner?.picture("avatar"))
        case .packs where tab == 1:
            return (row.string("activityName"), row.dateLabel("startTime"), row.picture("banner"))
        case .packs:
            if row.number("tierStatus") == 1 {
                let awards = KakaRoomFields.rows(row, keys: ["awards", "rows"])
                let names = awards.prefix(3).map { $0.string("awardName") }.filter { !$0.isEmpty }
                return ("Welcome pack", names.joined(separator: " · "), awards.first?.picture("icon"))
            }
            return (row.string("awardName"), "Day \(row.string("rewardDay"))", icon)
        case .tasks where tab == 1: return (name, row.string("reward"), icon)
        case .vip where tab == 1: return ("VIP · \(row.string("vipDays")) days", "", nil)
        case .events: return (row.string("title"), row.dateLabel("startTimeMs"), row.picture("coverUrl"))
        case .friends, .fans, .online:
            let label = name.isEmpty ? "Member " + row.string("userId") : name
            return (label, KakaRoomFields.text(row, "levelName", "level", "anchorLevelName"), icon ?? row.picture("avatar"))
        case .blocked: return (name, row.dateLabel("blockTime"), icon)
        case .reports: return (row.string("typeName"), "", nil)
        case .clubs: return (row.string("clubName"), row.string("status"), row.picture("clubAvatar"))
        case .gifts: return (row.string("name"), row.flag("lit") ? "Sent × \(row.string("count"))" : "Not sent yet", icon)
        case .medals:
            let wearing = row.flag("worn") || row.number("wearStatus") == 1
            return (row.string("medalName"), wearing ? "Wearing" : row.string("conditionText"), row.picture("medalImageUrl"))
        case .items, .vehicles:
            let expiry = (row.number("expireTime") ?? 0) > 0 ? row.dateLabel("expireTime") : ""
            let price = KakaLiveGifts.number(row["minSkuPrice"]).map { "From \(KakaLiveGifts.display($0)) diamonds" }
            let ownership = row.flag("isFromBag") ? (row.number("wearStatus") == 1 ? "Wearing" : "Owned") : (price ?? "")
            let badges = [ownership, row.flag("isNew") ? "New" : "", row.flag("isExpiring") ? "Expiring soon" : "", expiry]
            return (row.string("itemName"), badges.filter { !$0.isEmpty }.joined(separator: " · "), row.picture("itemSmallImg"))
        case .tasks:
            let title = KakaRoomFields.text(row, "taskName", "promptText", "description")
            let progress = row.number("status") == 3 ? "Claimed" : "\(row.string("progress")) / \(row.string("allProgress"))"
            return (title, progress, row.picture("iconUrl"))
        case .levels where tab == 1:
            let start = row.number("startGrowthValue").map { "\($0) points" } ?? ""
            return ("Level \(row.string("userLevel"))", start, icon)
        case .levels: return (row.string("name"), row.string("durationText"), icon)
        case .vip: return (row.string("name"), row.string("content"), icon)
        case .cards: return (row.string("taskCode").replacingOccurrences(of: "_", with: " ").capitalized,
                             "\(row.string("currentProgress")) / \(row.string("targetProgress"))", nil)
        case .balance, .exchanges: return (row.string("remark"), "", nil)
        case .bonuses where tab == 1: return (row.string("nickname"), row.string("supportLanguages"), row.picture("avatar"))
        case .bonuses: return ("\(row.string("rewardDiamondNum")) diamonds", row.dateLabel("rechargeTime"), nil)
        case .rebates:
            if tab >= 2 { return (row.string("name"), "\(row.string("dailyAmount")) per day", nil) }
            return (row.string(tab == 0 ? "date" : "claimDate"), "\(row.string("amount")) diamonds", nil)
        case .invite: return (name, tab >= 2 ? row.string("diamond") : row.dateLabel("boundTime"), icon)
        }
    }

    private var opensDetail: Bool {
        switch section {
        case .connections: return tab == 0
        case .hosts: return tab != 4
        case .friends, .fans, .online, .stars, .clubs: return true
        default: return false
        }
    }

    private func listedMember(_ row: KakaMemberFields) -> Int64? {
        switch section {
        case .friends, .fans, .online, .hosts: return row.number("userId")
        case .stars: return (row["topUser"] as? KakaMemberFields)?.number("userId")
        case .connections: return row.number("targetUserId")
        default: return nil
        }
    }

    @ViewBuilder private func itemView(_ item: MemberRow) -> some View {
        let row = item.data
        let (title, description, image) = labels(row)
        if opensDetail {
            let member = listedMember(row).flatMap { $0 > 0 && $0 != store.session?.userID ? $0 : nil }
            HStack(spacing: 8) {
                Button { selected = item } label: {
                    HStack(spacing: 12) {
                        KakaPortrait(url: image, size: textSize.isAccessibilitySize ? 38 : 50)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(title).font(.headline)
                            if !description.isEmpty {
                                Text(description).font(.subheadline).foregroundStyle(KakaTheme.muted)
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        if member == nil {
                            KakaNativeImage(asset: "line-next.png").scaledToFit().frame(width: 15, height: 15)
                                .foregroundStyle(KakaTheme.muted).accessibilityHidden(true)
                        }
                    }
                    .multilineTextAlignment(.leading)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }.buttonStyle(KakaPressStyle())
                if let member {
                    VavaSafetyButton(userID: member, name: title, context: section.rawValue, portrait: image)
                }
            }
            .padding(12)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        } else if section == .reports {
            reportCard(row)
        } else if section == .leaderboards {
            VStack(alignment: .leading, spacing: 6) {
                Text(description).font(.caption.bold().monospacedDigit()).foregroundStyle(KakaTheme.accent)
                rankedMember(row.number("userId"), name: row.string("nickname"), portrait: row.picture("icon"))
                if row.number("anchorUid") != row.number("userId") || row.number("anchorUid") == nil {
                    rankedMember(row.number("anchorUid"), name: row.string("anchorNickname"), portrait: row.picture("anchorIcon"))
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        } else if section == .balance || section == .exchanges {
            VStack(spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title.isEmpty ? section.rawValue : title).font(.subheadline.weight(.semibold))
                        Text(row.dateLabel("createTime")).font(.caption).foregroundStyle(KakaTheme.muted)
                    }
                    Spacer(minLength: 0)
                    Text(row.string("costNum")).font(.headline.monospacedDigit())
                        .foregroundStyle(KakaTheme.accent).layoutPriority(1)
                }
                KakaTheme.line.frame(height: 0.5)
            }.padding(.top, 6)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    if let image {
                        KakaNativeImage(asset: section.symbol, remote: image)
                            .scaledToFit().frame(width: 54, height: 54)
                            .clipShape(RoundedRectangle(cornerRadius: 10)).accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: 5) {
                        Text(title).font(.headline)
                        if !description.isEmpty {
                            Text(description).font(.subheadline).foregroundStyle(KakaTheme.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    if (section == .games || section == .tasks || section == .bonuses) && tab == 1, let id = row.number("userId") {
                        VavaSafetyButton(userID: id, name: title, context: section.rawValue)
                    } else if section == .invite, tab == 1, let id = row.number("uid") {
                        VavaSafetyButton(userID: id, name: title, context: section.rawValue)
                    } else if section == .invite, tab >= 2, !title.isEmpty {
                        let source = tab == 2 ? "Invitation leaderboard" : "Invitation activity"
                        VavaSafetyButton(userID: nil, name: title, context: "\(source) · \(title.prefix(54)) · \(description) diamonds",
                                         subject: "entry")
                    }
                }
                if section == .tasks && tab == 0 {
                    let rewards = KakaRoomFields.rows(row, keys: ["rewards"])
                    ForEach(rewards.indices, id: \.self) { i in
                        let reward = rewards[i]
                        if let amount = reward.number("amount"), amount > 0 {
                            HStack(spacing: 6) {
                                if let icon = reward.picture("iconUrl") {
                                    KakaNativeImage(asset: "line-gift.png", remote: icon).scaledToFit()
                                        .frame(width: 26, height: 26).accessibilityHidden(true)
                                }
                                Text(reward.string("rewardType").replacingOccurrences(of: "_", with: " ").capitalized)
                                Text("× \(amount)").monospacedDigit()
                            }.font(.subheadline).foregroundStyle(KakaTheme.accent)
                        }
                    }
                }
                rowActions(item)
            }
            .padding(14)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    @ViewBuilder private func rankedMember(_ id: Int64?, name: String, portrait: URL?) -> some View {
        if !name.isEmpty {
            HStack(spacing: 10) {
                KakaPortrait(url: portrait, size: 42)
                Text(name).font(.subheadline.weight(.semibold)).lineLimit(textSize.isAccessibilitySize ? nil : 2)
                Spacer(minLength: 4)
                if let id { VavaSafetyButton(userID: id, name: name, context: "Leaderboard", portrait: portrait) }
            }
        }
    }

    private func reportCard(_ row: KakaMemberFields) -> some View {
        let type = KakaNativeStore.reportReasons.first { $0.code == row.string("feedbackType") }?.name ?? row.string("typeName")
        let states: [Int64: String] = [0: "Received", 1: "In review", 2: "Reviewed", 3: "No action needed"]
        let note = row.string("suggestion")
        let reply = row.string("lastReply")
        return VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Text(type.isEmpty ? "Report" : type).font(.headline)
                Spacer(minLength: 4)
                if let reference = row.number("id") {
                    Text("#\(String(reference))").font(.caption.monospacedDigit()).foregroundStyle(KakaTheme.muted)
                }
            }
            if row.number("createTime") != nil {
                Text(row.dateLabel("createTime")).font(.caption).foregroundStyle(KakaTheme.muted)
            }
            if let status = row.number("handleStatus"), let label = states[status] {
                Text(label).font(.subheadline.bold()).foregroundStyle(KakaTheme.voiceAccent)
                if let time = row.number("handleTime"), time > 0 {
                    Text(row.dateLabel("handleTime")).font(.caption).foregroundStyle(KakaTheme.muted)
                }
            }
            if !note.isEmpty {
                Text(verbatim: note).font(.subheadline).textSelection(.enabled)
            }
            if !reply.isEmpty {
                KakaTheme.line.frame(height: 0.5)
                Text("Support reply").font(.caption.bold()).foregroundStyle(KakaTheme.voiceAccent)
                Text(verbatim: reply).font(.subheadline).textSelection(.enabled)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
    }

    @ViewBuilder private func rowActions(_ item: MemberRow) -> some View {
        let row = item.data
        switch section {
        case .vip where tab == 1, .rebates where tab == 4, .packs where tab == 0 && row.number("tierStatus") == 1:
            if section == .rebates && row.flag("purchased") {
                Text("Active plan").font(.subheadline).foregroundStyle(KakaTheme.accent)
            } else if let offer = offers.first(where: { $0.id == row.string(section == .packs ? "productId" : "batchNo") }) {
                purchaseButton(offer)
            }
        case .games where tab >= 2 && KakaGameLaunch.canLaunch(row):
            KakaStudioButton(title: "Play") { chooseGame(row) }
        case .packs where tab == 1:
            if let campaignID = row.number("id") {
                KakaStudioButton(title: "Event details") {
                    Task {
                        guard !changing else { return }
                        changing = true
                        defer { changing = false }
                        do {
                            let info = try await store.withAPI { try await $0.activityGetActivityById(id: campaignID) }
                            if let data = info.raw as? KakaMemberFields, info.id == campaignID, info.valid != 0 {
                                campaign = MemberRow(data: data)
                            } else { feedback = "This event has ended." }
                        } catch { feedback = store.message(error) }
                    }
                }
            }
        case .games where tab == 0 && row.number("status") == 1:
            if let task = row.number("taskId") { action("Collect") { try .gameRetentionClaim(taskId: task) } }
        case .packs where row.flag("claimable"):
            if let day = row.number("rewardDay") { action("Collect") { try .firstPackClaim(rewardDay: Int(day)) } }
        case .items, .vehicles:
            if row.flag("isFromBag"), let bag = row.number(section == .vehicles ? "bagId" : "id"), bag > 0,
               let worn = row.number("wearStatus"), worn == 0 || worn == 1 {
                action(worn == 1 ? "Remove" : "Wear") { try .itemOps(type: worn == 1 ? 0 : 1, id: bag) }
            }
            if (row.number("shopConfigId") ?? 0) > 0 { KakaStudioButton(title: "Details") { selected = item } }
        case .connections where tab == 1:
            VavaConnectionBenefits(fields: row)
        case .medals where tab == 2:
            if let medal = row.number("id"), let wearing = row.number("wearStatus") {
                action(wearing == 1 ? "Remove badge" : "Wear badge") {
                    try .partyUserWearMedal(medalIds: [medal], wearStatus: wearing == 1 ? 0 : 1)
                }
            }
        case .medals where row.number("medalId") != nil:
            KakaStudioButton(title: "Details") { selected = item }
        case .tasks where tab == 0 && row.string("taskCode") == "T-L01" && row.number("status") != 2:
            KakaStudioButton(title: "Review status") { reviewStatus = true }
        case .tasks where row.number("status") == 2 && !row.string("taskCode").isEmpty:
            action("Claim reward") { try .taskClaim(taskCode: row.string("taskCode")) }
        case .levels where tab == 1:
            let rights = KakaRoomFields.rows(row, keys: ["rights"])
            ForEach(rights.indices, id: \.self) { i in
                let text = KakaRoomFields.text(rights[i], "functionDescription", "functionContent")
                if !text.isEmpty { Text(verbatim: text).font(.subheadline).fixedSize(horizontal: false, vertical: true) }
            }
            let gifts = KakaRoomFields.rows(row, keys: ["userLevelGiftVos"]).filter { $0.number("vaild") != 0 }
            if !gifts.isEmpty {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 84))]) {
                    ForEach(gifts.indices, id: \.self) { index in
                        let gift = gifts[index]
                        if let image = gift.picture("giftSmallImg") ?? gift.picture("giftImg") {
                            VStack {
                                KakaNativeImage(asset: "line-gift.png", remote: image).scaledToFit().frame(width: 52, height: 52)
                                if let price = gift.number("giftPrice") { Text("\(price) diamonds").font(.caption) }
                            }
                        }
                    }
                }
            }
        case .levels where row.string("actionType") == "CLAIM":
            if let level = row.number("userLevel"), let prop = row.number("propId"), prop > 0, row.string("status") != "CLAIMED" {
                action("Claim benefit") { try .userLevelBenefitClaim(userLevel: Int(level), benefitType: row.string("benefitType"), propId: prop) }
            }
        case .bonuses where tab == 0 && row.number("rewardStatus") == 1:
            if let record = row.number("recordId") {
                action("Collect diamonds") { try .rechargeIncentiveClaim(recordId: record) }
            }
        case .blocked:
            if let user = row.number("userId"), user > 0 {
                KakaStudioButton(title: "Unblock") {
                    Task { await unblock(user, account: row.string("yxAccid")) }
                }.disabled(loading)
            }
        default: EmptyView()
        }
    }

    private func unblock(_ user: Int64, account: String) async {
        guard let token = store.session?.token, !changing else { return }
        changing = true
        defer { changing = false }
        do {
            try await store.setMemberBlocked(user, blocked: false,
                                               expectedAccount: KakaRoomChat.isMessageAccount(account) ? account : nil)
            guard store.session?.token == token else { return }
            rows.removeAll { $0.data.number("userId") == user }
            store.notify("Account unblocked.")
            await load()
        } catch {
            guard store.session?.token == token else { return }
            store.expireIfNeeded(error)
            feedback = store.message(error)
        }
    }
}

private extension MemberList {
    func pricingSource(fields: KakaMemberFields, values: [KakaMemberFields]) -> (KakaCommerce.OfferKind, [KakaMemberFields])? {
        switch section {
        case .vip where tab == 1: return (.vip, values)
        case .rebates where tab == 4: return (.rebate, values)
        case .packs where tab == 0 && !fields.flag("bought"): return (.welcome, values)
        case .cards:
            if let sign = fields["sign"] as? KakaMemberFields { return (.chatBoost, [sign]) }
            return nil
        default: return nil
        }
    }

    func purchaseButton(_ offer: KakaCommerce.MemberOffer) -> some View {
        KakaStudioButton(title: "\(offer.title) · \(offer.price)", emphasis: true) { checkout = offer }
            .disabled(orderNumber != nil || changing || loading)
    }

    func startCheckout(_ offer: KakaCommerce.MemberOffer) async {
        guard let session = store.session?.token, !changing, orderNumber == nil, checkout?.id == offer.id else { return }
        changing = true
        defer { changing = false; checkout = nil }
        do {
            let order = try await KakaCommerce.shared.purchase(offer, session: session)
            guard store.session?.token == session else { return }
            purchaseMessage = "Waiting for the App Store…"
            orderNumber = order
        } catch {
            store.expireIfNeeded(error)
            purchaseMessage = store.message(error)
        }
    }

    func trackOrder() async {
        guard let number = orderNumber, let session = store.session?.token else { return }
        do {
            while !Task.isCancelled && store.session?.token == session && orderNumber == number {
                try await Task.sleep(nanoseconds: 1_500_000_000)
                switch try KakaCommerce.shared.checkout(number, session: session) {
                case .approved:
                    purchaseMessage = "Purchase confirmed."
                    await load()
                case .cancelled: purchaseMessage = "Purchase cancelled."
                case .failed: purchaseMessage = "Purchase failed. Please try again."
                case .pending:
                    purchaseMessage = "Waiting for approval or verification. You can close this screen."
                    continue
                case .waiting: continue
                }
                orderNumber = nil
                return
            }
        } catch is CancellationError { return }
        catch {
            purchaseMessage = store.message(error)
            orderNumber = nil
        }
    }

    var showsEmptyState: Bool {
        switch section {
        case .support, .cards: return false
        case .levels: return header["progress"] == nil || tab == 1
        case .invite, .rebates, .vip: return tab != 0
        default: return true
        }
    }

    var emptyMessage: String {
        switch section {
        case .events: return ["No upcoming events.", "Events you subscribe to will appear here.", "You haven’t scheduled any events."][tab]
        case .gifts: return tab == 2 ? "You’ve lit up the whole wall." : "Gifts you send will appear here."
        case .blocked: return "You haven’t blocked anyone."
        case .medals: return tab == 1 ? "Choose a medal in Collection to wear it." : "No medals yet."
        case .reports: return "You haven’t sent any reports."
        case .balance, .exchanges: return "No transactions yet."
        case .online: return "Nobody in this group is online."
        case .tasks: return "No tasks or rewards right now."
        case .hosts: return "No hosts in this group right now."
        case .packs: return tab == 0 ? "No welcome rewards available." : "No events running right now."
        default: return "No entries in this section yet."
        }
    }

    var emptyState: some View {
        VStack(spacing: 12) {
            KakaNativeImage(asset: section.symbol).scaledToFit().frame(width: 34, height: 34)
                .foregroundStyle(KakaTheme.accent).accessibilityHidden(true)
            Text(emptyMessage).font(.subheadline).foregroundStyle(KakaTheme.muted).multilineTextAlignment(.center)
        }
        .padding(24).frame(maxWidth: .infinity).padding(.vertical, 18)
    }

    func collectible(_ item: MemberRow) -> some View {
        let (title, caption, image) = labels(item.data)
        return VStack(spacing: 8) {
            KakaNativeImage(asset: section.symbol, remote: image)
                .scaledToFit().frame(width: 80, height: 80).accessibilityHidden(true)
            Text(title).font(.subheadline.weight(.semibold))
            if !caption.isEmpty {
                Text(caption).font(.caption).foregroundStyle(KakaTheme.muted)
            }
            rowActions(item)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(12).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    func eventCard(_ item: MemberRow) -> some View {
        let event = item.data
        return Button { selected = item } label: {
            VStack(alignment: .leading, spacing: 0) {
                if let cover = event.picture("coverUrl") {
                    Color.clear.aspectRatio(2.5, contentMode: .fit)
                        .overlay { KakaNativeImage(asset: "line-voice.png", remote: cover).scaledToFill() }
                        .clipped().accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 7) {
                    Text(event.dateLabel("startTimeMs")).font(.subheadline.weight(.medium)).foregroundStyle(KakaTheme.accent)
                    Text(event.string("title")).font(.title3.weight(.semibold))
                    HStack(spacing: 8) {
                        KakaPortrait(url: event.picture("avatar"), size: 26)
                        Text(event.string("nickname")).font(.subheadline).lineLimit(2)
                        Spacer(minLength: 4)
                        if event.flag("subscribed") {
                            KakaNativeImage(asset: "line-check.png").scaledToFit().frame(width: 18, height: 18)
                                .foregroundStyle(KakaTheme.accent).accessibilityLabel("Subscribed")
                        }
                        KakaNativeImage(asset: "line-next.png").scaledToFit().frame(width: 16, height: 16).accessibilityHidden(true)
                    }.foregroundStyle(KakaTheme.muted)
                }.padding(14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KakaTheme.surface).clipShape(RoundedRectangle(cornerRadius: 16))
            .multilineTextAlignment(.leading)
        }.buttonStyle(.plain)
    }
}

@MainActor
struct VavaMemberDetail: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize
    private let section: MemberSection?
    private let item: KakaMemberFields
    private let onViewPosts: (() -> Void)?
    @State private var info: KakaMemberFields = [:]
    @State private var children: [MemberRow] = []
    @State private var error = ""
    @State private var page = 0
    @State private var more = false
    @State private var busy = false
    @State private var purchaseID: Int64?
    @State private var clubMember: KakaMemberFields?
    @State private var clubTasks: [MemberRow] = []
    @State private var chatHost: KakaNativeHost?
    @State private var followReady = false
    @State private var narrowProfile = false
    @State private var purchaseUncertain = false
    @State private var confirming = false
    @State private var editing = false
    @State private var inviting = false

    fileprivate init(section: MemberSection, item: KakaMemberFields) {
        self.section = section
        self.item = item
        self.onViewPosts = nil
    }

    // A post or comment's own "id" must never reach the account lookup.
    init(member: KakaNativeHost, onViewPosts: (() -> Void)? = nil) {
        self.section = nil
        self.item = ["userId": member.id, "nickname": member.name, "icon": member.portrait?.absoluteString ?? ""]
        self.onViewPosts = onViewPosts
    }

    private var profileOwner: KakaNativeHost? {
        guard section == nil, !info.flag("isRestricted"),
              let id = info.number("uid"), id == item.number("userId") else { return nil }
        let name = info.string("nickname")
        return KakaNativeHost(id: id, name: name.isEmpty ? item.string("nickname") : name, bio: "",
                              portrait: info.picture("avatarUrl") ?? item.picture("icon"), style: "")
    }

    private var locked: Bool { busy && (section != nil || followReady) }

    var body: some View {
        VavaSheetFrame {
            VavaSheetHeader(title: section == .stars && !item.string("subActivityName").isEmpty ? "Leaderboard" : section?.rawValue ?? "Profile", art: section?.sheetArt ?? .account,
                            locked: locked, compact: section == nil) {
                if let owner = profileOwner {
                    VavaSafetyButton(userID: owner.id, name: owner.name, context: "Community profile",
                                     portrait: owner.portrait, placement: .toolbar)
                }
            }
        } content: {
            if !error.isEmpty { Text(error).foregroundStyle(KakaTheme.liveAccent) }
            if !info.isEmpty {
                switch section {
                case .events: event
                case .medals: medals
                case .connections, .stars, .clubs, .items: collectionDetails
                default:
                    if info.flag("isRestricted") {
                        let reason = info.string("restrictedReason")
                        KakaSectionHeading("Profile unavailable")
                        if !reason.isEmpty { Text(verbatim: reason).foregroundStyle(KakaTheme.muted) }
                    } else {
                        profile
                    }
                }
            }
            if busy { KakaRhythmProgress(title: "Updating…") }
            if !error.isEmpty && !purchaseUncertain { KakaStudioButton(title: "Retry") { Task { await update() } } }
        }
        .disabled(locked)
        .interactiveDismissDisabled(locked)
        .task {
            if section != nil || info.isEmpty { await update() }
        }
        .onChange(of: store.blockedMemberIDs) { ids in
            if let id = item.number("userId"), section == nil || info.number("uid") == id,
               ids.contains(id), chatHost == nil {
                dismiss()
            }
        }
        .fullScreenCover(item: $chatHost, onDismiss: {
            if let id = item.number("userId"), store.blockedMemberIDs.contains(id) { dismiss() }
        }) { host in
            KakaProfileConversation(host: host)
        }
        .fullScreenCover(isPresented: $editing, onDismiss: { Task { await update() } }) { PartyEventEditor(event: info) }
        .fullScreenCover(isPresented: $inviting) {
            if let id = info.number("eventId") { PartyEventInvites(eventID: id) }
        }
    }

    @ViewBuilder private var event: some View {
        if let cover = info.picture("coverUrl") {
            KakaNativeImage(asset: "line-profile.png", remote: cover).scaledToFit().clipShape(RoundedRectangle(cornerRadius: 14))
        }
        VStack(alignment: .leading, spacing: 8) {
            Text(info.dateLabel("startTimeMs")).font(.subheadline.bold()).foregroundStyle(KakaTheme.voiceAccent)
            KakaSectionHeading(info.string("title"))
            if !info.string("description").isEmpty {
                Text(info.string("description")).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            }
            if let event = info.number("eventId"), event == item.number("eventId"),
               let id = info.number("userId") {
                HStack(spacing: 10) {
                    KakaPortrait(url: info.picture("avatar"), size: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(info.string("nickname")).font(.subheadline.bold()).lineLimit(2)
                        Text("Event host").font(.caption).foregroundStyle(KakaTheme.muted)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    if !info.flag("owner") {
                        VavaSafetyButton(userID: id, name: info.string("nickname"), context: "Party event #\(event)",
                                         roomID: info.number("partyRoomId"), subject: "event") { dismiss() }
                    }
                }
                .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        let upcoming = info.string("status") == "Upcoming"
        let approved = info.number("reviewStatus") == 1
        if info.number("reviewStatus") == 0 { Text("Awaiting review").foregroundStyle(KakaTheme.muted) }
        if info.number("reviewStatus") == 2 { Text("Event declined").foregroundStyle(KakaTheme.liveAccent) }
        if let id = info.number("eventId") {
            if approved && (upcoming || info.string("status") == "Ongoing") {
                KakaStudioButton(title: "Invite friends", icon: "line-share.png") { inviting = true }
            }
            if upcoming && info.flag("owner") {
                if info.number("reviewStatus") != 2 {
                    KakaStudioButton(title: approved ? "Change time" : "Edit event", icon: "line-pencil.png") { editing = true }
                }
                destructive("Cancel event") { try .partyEventCancel(eventId: id) }
            } else if approved && upcoming && !info.flag("owner") {
                let subscribed = info.flag("subscribed")
                KakaStudioButton(title: subscribed ? "Unsubscribe" : "Subscribe", emphasis: !subscribed) {
                    Task {
                        await update({
                            if subscribed { return try .partyEventUnsubscribe(eventId: id) }
                            return try .partyEventSubscribe(eventId: id)
                        })
                    }
                }
            }
        }
        Text("\(info.string("subscribeCount")) subscribers").font(.subheadline)
        ForEach(children) { member in
            if !store.blockedMemberIDs.contains(member.data.number("userId") ?? 0) {
                HStack(spacing: 10) {
                    KakaPortrait(url: member.data.picture("avatar"), size: 38)
                    Text(member.data.string("nickname")).font(.subheadline.weight(.semibold))
                    Spacer(minLength: 4)
                    if let id = member.data.number("userId") {
                        VavaSafetyButton(userID: id, name: member.data.string("nickname"),
                                         context: "Party event #\(info.string("eventId"))", portrait: member.data.picture("avatar"))
                    }
                }
            }
        }
    }

    @ViewBuilder private var medals: some View {
        Text(item.string("medalName")).font(.title2.bold())
        ForEach(children) { medal in
            let row = medal.data
            VStack(alignment: .leading, spacing: 4) {
                Text(row.string("medalName")).font(.headline)
                Text(row.string("conditionText")).foregroundStyle(KakaTheme.muted)
                if let value = row["levelProgress"] as? KakaMemberFields {
                    Text("\(value.string("progressValue")) / \(value.string("thresholdValue")) \(value.string("metricUnit"))")
                }
            }
        }
        if info.flag("editable"), let medal = item.number("userMedalId"), medal > 0 {
            ForEach((info["slots"] as? [KakaMemberFields] ?? []).indices, id: \.self) { index in
                let slot = (info["slots"] as? [KakaMemberFields] ?? [])[index]
                if let number = slot.number("slotNo") {
                    let current = slot.number("userMedalId") ?? 0
                    if current == medal {
                        KakaStudioButton(title: "Remove from slot \(number)") {
                            Task { await update({ try .userMedalWearUnequip(slotNo: Int(number)) }, close: true) }
                        }
                    } else if item.flag("worn") && current > 0 {
                        KakaStudioButton(title: "Swap with \(slot.string("medalName"))") {
                            Task { await update({ try .userMedalWearSwap(userMedalId: medal, slotNo: Int(number)) }, close: true) }
                        }
                    } else if !item.flag("worn") && current > 0 {
                        KakaStudioButton(title: "Replace \(slot.string("medalName"))") {
                            Task { await update({ try .userMedalWearReplace(userMedalId: medal, slotNo: Int(number)) }, close: true) }
                        }
                    } else if !item.flag("worn") {
                        KakaStudioButton(title: "Wear in slot \(number)") {
                            Task { await update({ try .userMedalWearEquip(userMedalId: medal, slotNo: Int(number)) }, close: true) }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var collectionDetails: some View {
        switch section {
        case .connections:
            Text("Level \(info.string("cpLevel")) · \(info.string("cpValue")) points").font(.headline)
            if let days = info.number("cpDays") { Text("Together for \(days) days").font(.subheadline) }
            if let current = info.number("cpValue"), let next = info.number("nextLevelCpValue"), next > current, current >= 0 {
                Text("\(next - current) points to the next level").foregroundStyle(KakaTheme.muted)
            }
            if let left = info.number("userContributed"), let right = info.number("anchorContributed") {
                Text("Member · \(left) points\nHost · \(right) points").font(.subheadline.monospacedDigit())
            }
            if let decay = info.number("dailyDecay"), decay > 0 {
                Text("Daily decay · \(decay) points").font(.footnote).foregroundStyle(KakaTheme.muted)
            }
            VavaConnectionBenefits(fields: info)
        case .clubs:
            if let clubMember {
                Text("\(clubMember.string("nickname")) · \(clubMember.string("levelName"))")
                Text("\(clubMember.string("countryName")) · Following \(clubMember.string("followCount"))")
            }
            HStack {
                KakaPortrait(url: info.picture("avatar"), size: 52)
                VStack(alignment: .leading, spacing: 4) {
                    Text(info.string("name")).font(.title2.bold())
                    Text("\(info.string("memberCount")) members").font(.subheadline).foregroundStyle(KakaTheme.muted)
                }
                Spacer(minLength: 4)
                if let id = info.number("ownerUserId"), let club = info.number("clubId"), club == item.number("clubId") {
                    VavaSafetyButton(userID: id, name: "Owner of \(info.string("name"))",
                                     context: "Club #\(club)", subject: "club") { dismiss() }
                } else if let club = item.number("clubId"), club > 0 {
                    VavaSafetyButton(userID: nil, name: info.string("name"), context: "Club #\(club)",
                                     subject: "club", portrait: info.picture("avatar"))
                }
            }
            if !info.string("topic").isEmpty { Text(info.string("topic")) }
            if info.string("viewerJoinStatus") == "pending" { Text("Application pending").foregroundStyle(KakaTheme.accent) }
            ForEach(clubTasks) { task in
                VStack(alignment: .leading, spacing: 4) {
                    Text(task.data.string("taskName")).font(.headline)
                    Text(task.data.string("taskDesc")).font(.subheadline).foregroundStyle(KakaTheme.muted)
                    Text(task.data.string("status")).font(.caption).foregroundStyle(KakaTheme.accent)
                }.frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14).modifier(KakaControlSurface(fill: KakaTheme.surface))
            }
            if let clubID = item.number("clubId"), info.string("viewerJoinStatus") == "none", !info.flag("full") {
                KakaStudioButton(title: "Apply to join") {
                    Task { await update({ try .clubApply(clubId: clubID) }) }
                }
            }
            if let clubID = item.number("clubId"), info.string("viewerJoinStatus") == "member" {
                destructive("Request to leave") { try .clubExitRequest(clubId: clubID) }
            }
        case .stars:
            if !item.string("subActivityName").isEmpty { Text(item.string("subActivityName")).font(.title3.bold()) }
            if let rank = info.number("rank"), rank > 0 {
                Text("My rank · \(rank)").font(.headline)
            } else { Text("Not ranked yet").foregroundStyle(KakaTheme.muted) }
            if children.isEmpty { Text("No scores yet.").foregroundStyle(KakaTheme.muted) }
        case .items:
            if let art = info.picture("itemSmallImg") {
                KakaNativeImage(asset: "line-bookmark.png", remote: art).scaledToFit()
                    .frame(height: 112).frame(maxWidth: .infinity)
            }
            Text(info.string("itemName")).font(.title3.bold())
            if !info.string("itemDesc").isEmpty { Text(info.string("itemDesc")).foregroundStyle(KakaTheme.muted) }
        default: EmptyView()
        }
        ForEach(children.filter { section == .items || !store.blockedMemberIDs.contains($0.data.number("userId") ?? 0) }) { child in
            let row = child.data
            HStack {
                if section == .items {
                    shopOption(row)
                } else {
                    if section == .stars, let rank = row.number("rank"), rank > 0 {
                        Text("#\(rank)").font(.footnote.monospacedDigit())
                    }
                    KakaPortrait(url: row.picture("avatar"), size: 36)
                    if section == .clubs, let club = item.number("clubId"), let user = row.number("userId") {
                        KakaStudioButton(title: row.string("nickname")) {
                            Task {
                                do { clubMember = try await store.request(.clubMemberCard(userId: user, clubId: club)) as? KakaMemberFields }
                                catch { self.error = store.message(error) }
                            }
                        }
                    } else { Text(KakaRoomFields.text(row, "nickname", "taskName")) }
                    Spacer()
                    Text(section == .stars ? row.string("statValue") : KakaRoomFields.text(row, "clubRole", "taskDesc"))
                        .font(.subheadline).foregroundStyle(KakaTheme.muted)
                    if let id = row.number("userId") {
                        VavaSafetyButton(userID: id, name: row.string("nickname"), context: section?.rawValue, portrait: row.picture("avatar")) {
                            if section == .connections { dismiss() }
                            if section == .clubs { clubMember = nil }
                        }
                    }
                }
            }
        }
        if section == .clubs && more {
            KakaStudioButton(title: "More members") { Task { await update(next: true) } }
        }
    }

    private var profile: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let owner = profileOwner {
                KakaProfileIdentity(portrait: owner.portrait, name: owner.name, style: "", bio: "",
                                    narrow: narrowProfile || textSize >= .xxLarge, expandedPortrait: true,
                                    metadata: info.string("userLevelName"), profileID: owner.id) {
                    VavaProfileMetrics(following: info.number("followCount"), followers: info.number("fansCount"))
                }
                .background {
                    GeometryReader { frame in
                        Color.clear
                            .onAppear { narrowProfile = frame.size.width < 282 }
                            .onChange(of: frame.size.width < 282) { narrowProfile = $0 }
                    }
                }
            } else {
                communityIdentity
            }
            let tags = (info["languageTags"] as? [String] ?? []) + (info["regionTags"] as? [String] ?? [])
            if !tags.isEmpty {
                Text(tags.joined(separator: " · ")).font(.subheadline).foregroundStyle(KakaTheme.muted)
            }
            if section == .hosts, item.flag("hasCoverVideo"), chatHost == nil,
               let id = info.number("uid"), id == item.number("userId"), !store.blockedMemberIDs.contains(id),
               let url = KakaChatAttachment.remoteURL(item.string("coverVideoUrl")) {
                VavaProfileCoverVideo(url: url).id(url)
            }
            if let id = info.number("uid"), id > 0, id == item.number("userId"), id != store.session?.userID,
               !store.blockedMemberIDs.contains(id), let host = profileOwner ?? KakaNativeHost.parse(item, expectedID: id) {
                VavaProfileContacts(following: store.followedIDs.contains(id), canFollow: followReady,
                                    narrow: narrowProfile) {
                    Task {
                        guard !busy else { return }
                        busy = true
                        defer { busy = false }
                        do {
                            try await store.toggleFollow(host)
                            let updated = try await readProfile(id)
                            info = updated
                            children = KakaRoomFields.rows(updated, keys: ["giftWallSent"]).map { MemberRow(data: $0) }
                        } catch { self.error = store.message(error) }
                    }
                } message: {
                    guard chatHost == nil, !store.blockedMemberIDs.contains(id) else { return }
                    let name = info.string("nickname")
                    chatHost = KakaNativeHost(id: id, name: name.isEmpty ? host.name : name, bio: host.bio,
                                              portrait: info.picture("avatarUrl") ?? host.portrait, style: host.style)
                }
            }
            if let onViewPosts, let owner = profileOwner, !store.blockedMemberIDs.contains(owner.id) {
                KakaStudioRow(title: "View posts", icon: "line-photo.png") {
                    onViewPosts()
                    dismiss()
                }
            }
            publicConnections
            if !children.isEmpty {
                Text("Gift wall").font(.headline).accessibilityAddTraits(.isHeader)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
                    ForEach(children) { gift in
                        VStack(spacing: 6) {
                            KakaNativeImage(asset: "line-gift.png", remote: gift.data.picture("icon"))
                                .scaledToFit().frame(width: 62, height: 62).accessibilityHidden(true)
                            Text(gift.data.string("name")).font(.subheadline.weight(.medium))
                            Text("× \(gift.data.string("count"))").font(.caption).foregroundStyle(KakaTheme.accent)
                        }
                        .multilineTextAlignment(.center).padding(10).frame(maxWidth: .infinity)
                        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
        }
    }

    @ViewBuilder private var publicConnections: some View {
        let guardians = KakaRoomFields.rows(info, keys: ["guardianList"]).filter {
            guard let id = $0.number("anchorId"), id > 0, !store.blockedMemberIDs.contains(id) else { return false }
            return $0.flag("displayFlag") && !$0.string("anchorNickname").isEmpty
        }
        if !guardians.isEmpty {
            KakaSectionHeading("Guardians")
            ForEach(guardians.indices, id: \.self) { i in
                let person = guardians[i]
                connection(person, userKey: "anchorId", title: person.string("anchorNickname"),
                           portrait: person.picture("anchorIcon"), detail: person.number("remainDays").map { "\($0) days left" })
            }
        }
        if let space = info["cpSpace"] as? KakaMemberFields, space.flag("visible"),
           let id = info.number("uid"), space.number("subjectUserId") == id {
            let pairs = KakaRoomFields.rows(space, keys: ["list"]).filter {
                guard let target = $0.number("targetUserId"), target > 0 else { return false }
                return !store.blockedMemberIDs.contains(target) && !$0.string("targetNickname").isEmpty
            }
            if !pairs.isEmpty {
                KakaSectionHeading("CP Space")
                ForEach(pairs.indices, id: \.self) { i in
                    let person = pairs[i]
                    connection(person, userKey: "targetUserId", title: person.string("targetNickname"),
                               portrait: person.picture("targetAvatar"), detail: person.number("cpDays").map { "\($0) days together" })
                }
            }
        }
    }

    private func connection(_ person: KakaMemberFields, userKey: String, title: String, portrait: URL?, detail: String?) -> some View {
        HStack(spacing: 12) {
            KakaPortrait(url: portrait, size: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: title).font(.headline)
                if let detail { Text(detail).font(.subheadline).foregroundStyle(KakaTheme.muted) }
            }.frame(maxWidth: .infinity, alignment: .leading)
            VavaSafetyButton(userID: person.number(userKey), name: title, context: "Profile connection", portrait: portrait)
        }
    }

    private func readProfile(_ id: Int64) async throws -> KakaMemberFields {
        guard let data = try await store.request(.userProfile(userId: id)) as? KakaMemberFields else {
            throw KakaAccountStore.Failure.rejected
        }
        if data.flag("isRestricted") {
            // A restricted response may omit the uid. Never pass the rest of it to the profile UI.
            return ["isRestricted": true, "restrictedReason": data.number("uid") == id ? data.string("restrictedReason") : ""]
        }
        guard data.number("uid") == id else { throw KakaAccountStore.Failure.rejected }
        return data
    }

    private var communityIdentity: some View {
        VStack(alignment: .leading, spacing: 10) {
            let portrait = info.picture("avatarUrl") ?? item.picture("icon")
            HStack(spacing: 10) {
                KakaPortrait(url: portrait, size: 56)
                VStack(alignment: .leading, spacing: 5) {
                    Text(info.string("nickname")).font(.title2.bold())
                    if !info.string("userLevelName").isEmpty {
                        Text(info.string("userLevelName")).font(.subheadline).foregroundStyle(KakaTheme.accent)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
                if let id = info.number("uid"), id == item.number("userId") {
                    VavaSafetyButton(userID: id, name: info.string("nickname"), context: "Community profile",
                                     portrait: portrait)
                }
            }
            VavaProfileMetrics(following: info.number("followCount"), followers: info.number("fansCount"))
        }
        .padding(14).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func destructive(_ label: String, request: @escaping () throws -> KakaV2Request) -> some View {
        VStack {
            KakaStudioButton(title: confirming ? "Confirm · \(label)" : label) {
                if confirming { Task { await update(request, close: true) } }
                else { confirming = true }
            }
            if confirming { KakaStudioButton(title: "Keep it") { confirming = false } }
        }
    }

    @ViewBuilder private func shopOption(_ row: KakaMemberFields) -> some View {
        if !purchaseUncertain, let sku = row.number("id"), sku > 0,
           let shop = item.number("shopConfigId"), shop > 0, let price = KakaLiveGifts.number(row["price"]) {
            let days = row.string("validDays")
            let duration = days.isEmpty ? "" : "\(days) days · "
            let label = "\(duration)\(KakaLiveGifts.display(price)) diamonds"
            VStack(spacing: 6) {
                KakaStudioButton(title: purchaseID == sku ? "Buy · \(label)" : label, emphasis: purchaseID == sku) {
                    if purchaseID == sku {
                        Task { await purchase(shop: shop, sku: sku, price: price, days: days) }
                    } else { purchaseID = sku }
                }
                if purchaseID == sku { KakaStudioButton(title: "Cancel") { purchaseID = nil } }
            }
            .disabled(busy)
        }
    }

    private func purchase(shop: Int64, sku: Int64, price: Decimal, days: String) async {
        guard !busy, !purchaseUncertain, purchaseID == sku, let token = store.session?.token else { return }
        busy = true
        purchaseID = nil
        defer { busy = false }
        do {
            let current = try await store.request(.itemShopGetItem(shopConfigId: shop))
            let products = KakaRoomFields.rows(current, keys: ["rows"]).filter { $0.number("id") == sku }
            guard products.count == 1, let product = products.first,
                  KakaLiveGifts.number(product["price"]) == price, product.string("validDays") == days else {
                error = "This offer changed. Reopen the item for current prices."
                return
            }
            guard store.session?.token == token, !Task.isCancelled else { return }
            purchaseUncertain = true
            let receipt = try await store.request(.itemShopPurchase(shopConfigId: shop, skuId: sku, quantity: 1)) as? KakaMemberFields
            guard receipt?.string("message") == "suc", (receipt?.number("id") ?? 0) > 0 else {
                error = "Delivery wasn’t confirmed. Check your inventory and diamond history before buying again."
                return
            }
            dismiss()
        } catch {
            self.error = purchaseUncertain ? "Purchase not confirmed. Check your inventory and diamond history." : store.message(error)
        }
    }

    private func update(_ mutation: (() throws -> KakaV2Request)? = nil, close: Bool = false, next: Bool = false) async {
        guard !busy, let token = store.session?.token else { return }
        busy = true
        error = ""
        defer { busy = false }
        do {
            if let mutation {
                let answer = try await store.request(mutation())
                guard answer as? Bool != false, (answer as? KakaMemberFields)?["success"] as? Bool != false else {
                    throw KakaAccountStore.Failure.rejected
                }
                confirming = false
                if close {
                    dismiss()
                    return
                }
            }
            let detail: Any
            var list: [KakaMemberFields]
            var profileID: Int64?
            switch section {
            case .stars:
                guard let id = item.number("subActivityId"), id > 0 else { throw KakaAccountStore.Failure.rejected }
                let ranks = try await store.request(.leaderboardGetRealTimeRanking(subActivityId: id))
                let mine = try await store.request(.leaderboardGetUserRanking(subActivityId: id))
                var personal = mine as? KakaMemberFields ?? [:]
                guard personal.string("subActivityId").isEmpty || personal.number("subActivityId") == id,
                      personal.number("userId") == nil || personal.number("userId") == store.session?.userID else { throw KakaAccountStore.Failure.rejected }
                if personal.isEmpty { personal["subActivityId"] = id }
                detail = personal
                list = KakaRoomFields.rows(ranks, keys: ["rows"]).filter {
                    $0.string("subActivityId").isEmpty || $0.number("subActivityId") == id
                }
            case .connections:
                guard let id = item.number("relationId") else { throw KakaAccountStore.Failure.rejected }
                detail = try await store.request(.cpDetail(relationId: id))
                list = ["left", "right"].compactMap { (detail as? KakaMemberFields)?[$0] as? KakaMemberFields }
            case .clubs:
                guard let id = item.number("clubId") else { throw KakaAccountStore.Failure.rejected }
                let target = next ? page + 1 : 1
                if next { detail = info }
                else {
                    detail = try await store.request(.clubCard(clubId: id))
                    if let tasks = try? await store.request(.clubTaskPanel(clubId: id)) {
                        clubTasks = KakaRoomFields.rows(tasks, keys: ["tasks"]).map { MemberRow(data: $0) }
                    }
                }
                let members = try await store.request(.clubMembers(clubId: id, page: target, size: 20))
                list = KakaRoomFields.rows(members, keys: ["list"])
                let total = (members as? KakaMemberFields)?.number("total")
                page = target
                more = list.count == 20 && (total.map { Int64(target * 20) < $0 } ?? true)
            case .items:
                guard let id = item.number("shopConfigId") else { throw KakaAccountStore.Failure.rejected }
                let product = try await store.request(.itemShopDetail(shopConfigId: id)) as? KakaMemberFields
                guard let product, product.number("itemId") == item.number("itemId"),
                      product.number("itemId") != nil else { throw KakaAccountStore.Failure.rejected }
                detail = product
                let options = try await store.request(.itemShopGetItem(shopConfigId: id))
                list = KakaRoomFields.rows(options, keys: ["rows"])
            case .events:
                guard let id = item.number("eventId") else { throw KakaAccountStore.Failure.rejected }
                detail = try await store.request(.partyEventDetail(eventId: id))
                list = KakaRoomFields.rows(detail, keys: ["subscribers"])
            case .medals:
                detail = try await store.request(.userMedalSummary())
                let series = item.string("seriesId")
                list = []
                if !series.isEmpty {
                    let levels = try await store.request(.userMedalDetail(seriesId: series))
                    let values = try await store.request(.userMedalProgress(seriesId: series))
                    let progress = KakaRoomFields.rows(values, keys: ["rows"])
                    list = KakaRoomFields.rows(levels, keys: ["rows"]).map { level in
                        var row = level
                        row["levelProgress"] = progress.first { $0.number("medalId") == level.number("medalId") }
                        return row
                    }
                }
            default:
                guard let id = item.number("userId"), id > 0 else { throw KakaAccountStore.Failure.rejected }
                if section == nil, store.blockedMemberIDs.contains(id) { dismiss(); return }
                let profile = try await readProfile(id)
                detail = profile
                list = KakaRoomFields.rows(detail, keys: ["giftWallSent"])
                profileID = profile.number("uid")
            }
            guard store.session?.token == token, let fields = detail as? KakaMemberFields, !fields.isEmpty else {
                throw KakaAccountStore.Failure.rejected
            }
            info = fields
            children = (next ? children : []) + list.map { MemberRow(data: $0) }
            if let profileID, profileID != store.session?.userID {
                // The profile is usable while the paged follow list is still loading.
                followReady = false
                try await store.loadFollowing()
                guard store.session?.token == token else { return }
                followReady = true
            }
        } catch { self.error = store.message(error) }
    }
}

@MainActor
private struct VavaProfileCoverVideo: View {
    let url: URL
    @Environment(\.scenePhase) private var phase
    @State private var player: AVPlayer?
    @State private var failed = false
    @State private var loading: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let player, let item = player.currentItem {
                KakaRoomGiftEffect.VideoSurface(player: player)
                    .aspectRatio(16.0 / 9.0, contentMode: .fit)
                    .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 18))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .onReceive(item.publisher(for: \.status)) { status in
                        if status == .failed { failed = true; stop() }
                    }
                    .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime, object: item)) { _ in
                        stop()
                    }
                KakaStudioButton(title: "Close video") { stop() }
            } else {
                if failed { Text("Video unavailable.").font(.footnote).foregroundStyle(KakaTheme.muted) }
                KakaStudioButton(title: failed ? "Retry profile video" : "Play profile video") {
                    failed = false
                    loading = Task { @MainActor in
                        defer { if !Task.isCancelled { loading = nil } }
                        do {
                            let link = try await KakaAccountStore.shared.playbackURL(url)
                            guard !Task.isCancelled, phase == .active else { return }
                            let next = AVPlayer(url: link)
                            next.isMuted = true
                            player = next
                            next.play()
                        } catch {
                            if !Task.isCancelled { failed = true }
                        }
                    }
                }
                .disabled(loading != nil)
            }
        }
        .onDisappear { stop() }
        .onChange(of: url) { _ in stop(); failed = false }
        .onChange(of: phase) { if $0 != .active { stop() } }
    }

    private func stop() {
        loading?.cancel()
        loading = nil
        player?.pause()
        player = nil
    }
}

@MainActor
private struct PartyEventEditor: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dismiss) private var dismiss
    var event: KakaMemberFields = [:]
    @State private var rooms: [MemberRow] = []
    @State private var target: Int64?
    @State private var title = ""
    @State private var details = ""
    @State private var start = Date().addingTimeInterval(3600)
    @State private var end = Date().addingTimeInterval(7200)
    @State private var maximum: Int64?
    @State private var message = ""
    @State private var busy = false
    @State private var ready = false

    @StateObject private var presenter = KakaStudioPresenter()
    @State private var pickedCover: String?

    private var timeOnly: Bool { !event.isEmpty && event.number("reviewStatus") == 1 }

    private var cover: String {
        if let pickedCover { return pickedCover }
        if !event.isEmpty { return event.string("coverUrl") }
        return rooms.first { $0.data.number("roomId") == target }?.data.string("roomAvatar") ?? ""
    }

    private func chooseCover() async {
        guard !timeOnly, !busy, let controller = presenter.controller, let session = store.session?.token else { return }
        busy = true
        message = ""
        defer { busy = false }
        do {
            let uploader = KakaAvatarUpload.shared
            guard let data = try await uploader.pickRoomCover(from: controller), store.session?.token == session else { return }
            let url = try await uploader.uploadRoomCover(data, session: session)
            guard store.session?.token == session else { return }
            pickedCover = url
        } catch { message = store.message(error) }
    }

    @ViewBuilder private var contentEditor: some View {
        if let image = KakaRoomFields.url(cover) {
            Color.clear.aspectRatio(2.5, contentMode: .fit)
                .overlay { KakaNativeImage(asset: "line-voice.png", remote: image).scaledToFill() }
                .clipShape(RoundedRectangle(cornerRadius: 16)).accessibilityLabel("Event cover")
        }
        if timeOnly {
            Text(title).font(.title2.bold())
            Text("This event is approved. Subscribers will be notified if the time changes.")
                .font(.subheadline).foregroundStyle(KakaTheme.muted)
        } else {
            KakaStudioButton(title: cover.isEmpty ? "Add cover" : "Change cover", icon: "line-photo.png") {
                Task { await chooseCover() }
            }
            TextField("Event title", text: $title)
                .padding(12).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            TextField("Description", text: $details)
                .padding(12).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            Text("Title \(title.utf16.count)/50 · Description \(details.utf16.count)/300")
                .font(.caption).foregroundStyle(KakaTheme.muted)
        }
    }

    private var valid: Bool {
        guard ready, target != nil, !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              title.utf16.count <= 50, details.utf16.count <= 300, start > Date(), end > start,
              let maximum, end.timeIntervalSince(start) <= Double(maximum) * 3600 else { return false }
        if timeOnly {
            return Int64(start.timeIntervalSince1970 * 1000) != event.number("startTimeMs")
                || Int64(end.timeIntervalSince1970 * 1000) != event.number("endTimeMs")
        }
        return !event.isEmpty || KakaRoomFields.url(cover) != nil
    }

    var body: some View {
        KakaRoomSheet(title: event.isEmpty ? "Schedule an event" : "Edit event", locked: busy) {
            if ready {
                if event.isEmpty {
                    ForEach(rooms) { room in
                        KakaStudioButton(title: room.data.string("roomName"), emphasis: target == room.data.number("roomId")) {
                            target = room.data.number("roomId")
                        }
                    }
                    if rooms.isEmpty { Text("You need an eligible Party room to schedule an event.") }
                }
                if let maximum, target != nil {
                    contentEditor
                    DatePicker("Starts", selection: $start)
                    DatePicker("Ends", selection: $end)
                    Text("Up to \(maximum) hours · Your local time").font(.footnote)
                    KakaStudioButton(title: event.isEmpty ? "Create event" : "Save changes", emphasis: true) {
                        Task { await save() }
                    }.disabled(!valid)
                }
            }
            if !message.isEmpty { Text(message).foregroundStyle(KakaTheme.liveAccent) }
            if busy { KakaRhythmProgress(title: "Updating…") }
        }
        .background(KakaStudioPresenterAnchor(presenter: presenter).allowsHitTesting(false).accessibilityHidden(true))
        .tint(KakaTheme.accent)
        .disabled(busy)
        .interactiveDismissDisabled(busy)
        .task {
            guard !ready else { return }
            do {
                let config = try await store.withAPI { try await $0.partyEventCreateConfig() }
                guard let maxHours = config.maxDurationHours, maxHours > 0 else {
                    throw KakaAccountStore.Failure.rejected
                }
                maximum = maxHours
                rooms = (config.rooms ?? []).compactMap { $0.raw as? KakaMemberFields }.map { MemberRow(data: $0) }
                target = event.isEmpty ? rooms.first?.data.number("roomId") : event.number("partyRoomId")
                title = event.string("title")
                details = event.string("description")
                if let ms = event.number("startTimeMs") { start = Date(timeIntervalSince1970: Double(ms) / 1000) }
                if let ms = event.number("endTimeMs") { end = Date(timeIntervalSince1970: Double(ms) / 1000) }
                ready = true
            } catch { message = store.message(error) }
        }
    }

    private func save() async {
        guard valid, let target, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            let begin = Int64(start.timeIntervalSince1970 * 1000)
            let finish = Int64(end.timeIntervalSince1970 * 1000)
            if event.isEmpty {
                let answer = try await store.request(.partyEventCreate(partyRoomId: target, title: title, description: details,
                                                                       coverUrl: cover, startTimeMs: begin, endTimeMs: finish))
                guard let id = (answer as? KakaMemberFields)?.number("eventId"), id > 0 else { throw KakaAccountStore.Failure.rejected }
            } else {
                guard let eventID = event.number("eventId") else { throw KakaAccountStore.Failure.rejected }
                _ = try await store.request(.partyEventEdit(eventId: eventID, title: timeOnly ? nil : title,
                                                            description: timeOnly ? nil : details,
                                                            coverUrl: timeOnly ? nil : pickedCover,
                                                            startTimeMs: begin, endTimeMs: finish))
            }
            dismiss()
        } catch { message = store.message(error) }
    }
}

@MainActor
private struct PartyEventInvites: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dismiss) private var dismiss
    let eventID: Int64
    @State private var friends: [MemberRow] = []
    @State private var recipients = Set<String>()
    @State private var message = ""
    @State private var working = false
    @State private var page = 0
    @State private var more = true

    var body: some View {
        KakaRoomSheet(title: "Invite friends", locked: working) {
            if !message.isEmpty { Text(message).foregroundStyle(KakaTheme.muted) }
            if !recipients.isEmpty {
                KakaStudioButton(title: "Send \(recipients.count) invitations", emphasis: true) {
                    Task { await perform(send: true) }
                }
            }
            ForEach(friends) { person in
                let account = person.data.string("yxAccid")
                if !store.blockedMemberIDs.contains(person.data.number("userId") ?? 0) {
                    HStack(spacing: 8) {
                        KakaStudioButton(title: person.data.string("nickname"), emphasis: recipients.contains(account)) {
                            if recipients.contains(account) { recipients.remove(account) }
                            else if recipients.count < 100 { recipients.insert(account) }
                        }.accessibilityAddTraits(recipients.contains(account) ? .isSelected : [])
                        if let id = person.data.number("userId") {
                            VavaSafetyButton(userID: id, name: person.data.string("nickname"), account: account,
                                             context: "Party event #\(eventID)")
                        }
                    }
                }
            }
            if more { KakaStudioButton(title: "More friends") { Task { await perform(send: false) } } }
        }
        .disabled(working)
        .interactiveDismissDisabled(working)
        .task { if page == 0 { await perform(send: false) } }
        .onChange(of: store.blockedMemberIDs) { ids in
            removeBlockedRecipients(ids)
        }
    }

    private func removeBlockedRecipients(_ ids: Set<Int64>) {
        recipients.subtract(friends.compactMap { person in
            ids.contains(person.data.number("userId") ?? 0) ? person.data.string("yxAccid") : nil
        })
    }

    private func perform(send: Bool) async {
        guard !working else { return }
        working = true
        defer { working = false }
        do {
            if send {
                removeBlockedRecipients(store.blockedMemberIDs)
                guard (1...100).contains(recipients.count) else { return }
                _ = try await store.request(.partyEventShare(eventId: eventID, inviteYxAccIds: recipients.sorted()))
                dismiss()
            } else {
                let value = try await store.request(.userRelations(currentPage: page + 1, pageSize: 20, type: 1))
                let rows = KakaRoomFields.rows(value, keys: ["rows"])
                page += 1
                more = rows.count == 20
                friends += rows.filter { !$0.string("yxAccid").isEmpty }.map { MemberRow(data: $0) }
                message = friends.isEmpty ? "No friends available to invite." : ""
            }
        } catch { message = store.message(error) }
    }
}

@MainActor
enum KakaGameLaunch {
    static func canLaunch(_ row: KakaMemberFields) -> Bool {
        switch row.string("gameType").lowercased() {
        case "vvvapis": return !row.string("gameId").isEmpty
        case "yomi": return yomiTemplate(row) != nil
        default: return false
        }
    }

    // The API describes two Yomi query conventions. Only fill a convention declared in
    // the catalog link itself, never choose one based on screen size or a client-supplied URL.
    static func yomiTemplate(_ row: KakaMemberFields) -> URLComponents? {
        guard row.string("gameType").lowercased() == "yomi",
              let link = row.picture("gameLink"),
              let components = URLComponents(url: link, resolvingAgainstBaseURL: false),
              let items = components.queryItems else { return nil }
        let names = Set(items.map { $0.name })
        let classic = names.contains("platUserId") && names.contains("platAuthCode")
        let modern = names.contains("userId") && names.contains("code")
        guard classic != modern else { return nil }
        return components
    }

    static func gameURL(_ row: KakaMemberFields, owner: Int64, store: KakaNativeStore) async throws -> URL {
        if var template = yomiTemplate(row), let items = template.queryItems {
            let auth = try await store.withAPI { try await $0.gameYomiCode() }
            guard auth.userId == owner, let code = auth.code, !code.isEmpty else {
                throw KakaAccountStore.Failure.rejected
            }
            var replacements = ["userId": String(owner), "platUserId": String(owner), "code": code, "platAuthCode": code]
            if let merchant = auth.merchant { replacements["merchant"] = String(merchant) }
            if let platform = auth.platform { replacements["platform"] = String(platform) }
            template.queryItems = items.map { URLQueryItem(name: $0.name, value: replacements[$0.name] ?? $0.value) }
            guard let result = template.url else { throw KakaAccountStore.Failure.invalidInput }
            return result
        }
        guard row.string("gameType").lowercased() == "vvvapis" else { throw KakaAccountStore.Failure.unavailable }
        let launch = try await store.withAPI { try await $0.gameVvvapisEnter(gameId: row.string("gameId")) }
        guard let signed = launch.url ?? (launch.raw as? String), let url = KakaRoomFields.url(signed) else {
            throw KakaAccountStore.Failure.rejected
        }
        return url
    }

}

private extension MemberList {
    func chooseGame(_ selection: KakaMemberFields?) {
        Task {
            guard !changing, !loading, let owner = store.session?.userID else { return }
            changing = true
            defer { changing = false }
            do {
                var chosen = selection
                if chosen == nil {
                    let random = try await store.withAPI { try await $0.gameRetentionGo(gameSize: tab == 3 ? "half" : "full") }
                    chosen = rows.first {
                        $0.data.string("gameId") == random.gameId && $0.data.string("gameType") == random.gameType
                    }?.data
                }
                guard let chosen else { feedback = "No game available."; return }
                guard KakaGameLaunch.canLaunch(chosen) else {
                    feedback = "\(chosen.string("gameName")) isn’t available in this app yet."
                    return
                }
                let url = try await KakaGameLaunch.gameURL(chosen, owner: owner, store: store)
                guard owner == store.session?.userID else { return }
                feedback = ""
                game = GameSession(title: chosen.string("gameName"), url: url, owner: owner)
            } catch { feedback = store.message(error) }
        }
    }
}

struct GameSession: Identifiable {
    let id = UUID()
    let title: String
    let url: URL
    let owner: Int64
    var origins: [String]? = nil

    @MainActor static func accepts(_ url: URL, origins: [String]) -> Bool {
        guard KakaNativeImage.canDisplay(url), let host = url.host?.lowercased() else { return false }
        return origins.contains { value in
            guard let allowed = KakaRoomFields.url(value) else { return false }
            return allowed.host?.lowercased() == host && (allowed.port ?? 443) == (url.port ?? 443)
        }
    }
}

@MainActor
struct GamePlayer: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.scenePhase) private var phase
    @State private var loaded = false
    @State private var failed = false
    let session: GameSession

    var body: some View {
        KakaRoomSheet(title: session.title, locked: false, scrolls: false) {
            if failed || session.owner != store.session?.userID {
                Text("This game couldn’t open. Close it and try again.")
            } else {
                if !loaded { KakaRhythmProgress(title: "Opening game…") }
                GameBrowser(url: session.url, origins: session.origins, ready: $loaded, failed: $failed)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task(id: phase == .active && loaded && !failed) {
            guard loaded && !failed && phase == .active else { return }
            // Never credit suspended time, loading time or a failed navigation.
            while !Task.isCancelled {
                do {
                    try await Task.sleep(nanoseconds: 30_000_000_000)
                    guard !Task.isCancelled, phase == .active, loaded, !failed,
                          session.owner == store.session?.userID else { return }
                    _ = try await store.withAPI { try await $0.gameRetentionHeartbeat(seconds: 30) }
                } catch { return }
            }
        }
    }
}

@MainActor
private struct GameBrowser: UIViewRepresentable {
    let url: URL
    let origins: [String]?
    @Binding var ready: Bool
    @Binding var failed: Bool

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        let page = WKWebView(frame: .zero, configuration: configuration)
        page.uiDelegate = KakaWebCapturePolicy.shared
        page.navigationDelegate = context.coordinator
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        page.load(request)
        return page
    }

    func updateUIView(_ view: WKWebView, context: Context) {}

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.navigationDelegate = nil
        view.stopLoading()
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        var page: GameBrowser
        init(_ page: GameBrowser) { self.page = page }
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            let allowed: Bool
            if let url = action.request.url, KakaNativeImage.canDisplay(url) {
                if let origins = page.origins {
                    allowed = GameSession.accepts(url, origins: origins)
                } else {
                    allowed = action.targetFrame?.isMainFrame == false ||
                        (url.host == page.url.host && (url.port ?? 443) == (page.url.port ?? 443))
                }
            } else { allowed = false }
            decisionHandler(allowed ? .allow : .cancel)
            if !allowed && !page.ready && action.targetFrame?.isMainFrame == true { page.failed = true }
        }
        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { page.ready = false }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { page.ready = true }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { page.failed = true }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            if (error as NSError).code != NSURLErrorCancelled { page.failed = true }
        }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { page.failed = true }
    }
}

// Only reached after the user selects a published task. No automatic store redirects,
// forced reviews, photo uploads or simulated impressions.
@MainActor
private struct StoreReviewStatus: View {
    @EnvironmentObject private var store: KakaNativeStore
    @StateObject private var presenter = KakaStudioPresenter()
    @State private var working = false
    @State private var eligible = false
    @State private var notice = ""
    @State private var impression = ""
    @State private var details = ""
    @State private var feedback = ""
    @State private var selection: Data?
    @State private var selectedAccount: UUID?

    var body: some View {
        KakaRoomSheet(title: "Review status", locked: working) {
            if !details.isEmpty { Text(details).font(.headline) }
            if !notice.isEmpty {
                Text(notice == "RATING" ? "Have you already reviewed Vava?" : "Check your review task")
                    .font(.subheadline)
                    .task(id: notice) {
                        guard impression != notice, !notice.isEmpty else { return }
                        impression = notice
                        _ = try? await store.withAPI { try await $0.ratingPopupReport(popupType: notice) }
                    }
            }
            if eligible && KakaServiceBridge.supports(.taskSubmitReview) {
                Text("You can submit a screenshot of your existing review. Remove any personal information first.")
                    .font(.subheadline).foregroundStyle(KakaTheme.muted)
                if let selection, let image = UIImage(data: selection) {
                    Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 220)
                    KakaStudioButton(title: "Upload and submit", emphasis: true) { Task { await submit(selection) } }
                    KakaStudioButton(title: "Remove screenshot") { self.selection = nil }
                } else {
                    KakaStudioButton(title: "Choose screenshot") { Task { await choose() } }
                }
            }
            if working { KakaRhythmProgress(title: "Updating…") }
            if !feedback.isEmpty { Text(feedback).font(.footnote).foregroundStyle(KakaTheme.muted) }
            if !working { KakaStudioButton(title: "Refresh status") { Task { await load() } } }
        }
        .disabled(working)
        .interactiveDismissDisabled(working)
        .background(KakaStudioPresenterAnchor(presenter: presenter).allowsHitTesting(false).accessibilityHidden(true))
        .task(id: store.session?.token) { await load() }
    }

    private func load() async {
        guard !working, let token = store.session?.token else { return }
        working = true
        defer { working = false }
        notice = ""
        selection = nil
        eligible = false
        feedback = ""
        details = ""
        do {
            let api = KakaV2API(session: token)
            let status = try await api.ratingPopupEvaluationStatus()
            let summary = try await api.appstoreEvaluationRecordQueryForceEvaluationV2()
            guard store.session?.token == token else { return }
            let state = summary.appStoreEvaluationRecord?.recordState
            if status.approved == true || state == 2 { details = "Approved"; return }
            if state == 1 { details = "Under review"; return }
            eligible = summary.can == 1 && summary.force == 0
            details = state == 3 ? "Not approved" : "No pending review"
            if eligible, impression.isEmpty {
                let choice = try? await api.ratingPopupDecide()
                if let kind = choice?.popupType, ["RATING", "TASK_GUIDE"].contains(kind) { notice = kind }
            }
        } catch { feedback = store.message(error) }
    }

    private func choose() async {
        guard !working, let controller = presenter.controller, let token = store.session?.token else { return }
        working = true
        defer { working = false }
        do {
            let image = try await KakaAvatarUpload.shared.pickRoomCover(from: controller)
            guard token == store.session?.token else { return }
            selectedAccount = token
            selection = image
        } catch { feedback = store.message(error) }
    }

    private func submit(_ data: Data) async {
        guard !working, eligible, let token = selectedAccount, token == store.session?.token else { return }
        working = true
        defer { working = false }
        do {
            let api = KakaV2API(session: token)
            let status = try await api.appstoreEvaluationRecordQueryForceEvaluationV2()
            guard status.can == 1, status.force == 0, status.appStoreEvaluationRecord?.recordState != 1,
                  status.appStoreEvaluationRecord?.recordState != 2 else { throw KakaAccountStore.Failure.rejected }
            let url = try await KakaAvatarUpload.shared.uploadRoomCover(data, session: token)
            let result = try await api.taskSubmitReview(imgUrl: url)
            guard (result.raw as? Bool) != false else { throw KakaAccountStore.Failure.rejected }
            eligible = false
            notice = ""
            selection = nil
            feedback = ""
            details = "Submitted for review"
        } catch { feedback = store.message(error) }
    }
}

#if DEBUG
/// The four sample APIs are opt-in and never run on launch, on page load, or in Release.
@MainActor
private struct KakaDeveloperChecks: View {
    @EnvironmentObject private var store: KakaNativeStore
    @State private var product = ""
    @State private var address = ""
    @State private var quantity = "1"
    @State private var confirming = false
    @State private var busy = false
    @State private var outcome = ""

    var body: some View {
        KakaRoomSheet(title: "Developer checks", locked: busy) {
            Text("Use a test account on the configured gateway.").font(.subheadline).foregroundStyle(KakaTheme.muted)
            KakaStudioRow(title: "Echo", icon: "line-signal.png") {
                send { api in
                    let result = try await api.testEcho(msg: "Vava", times: 1)
                    return result.echo == "Vava" ? "Echo received." : "Unexpected echo."
                }
            }
            KakaStudioRow(title: "My test profile", icon: "line-profile.png") {
                guard let id = store.session?.userID else { return }
                send { api in
                    let profile = try await api.testUserProfile(userId: id)
                    return profile.userId == id ? (profile.nickName ?? "Profile received.") : "Profile ID mismatch."
                }
            }
            KakaStudioRow(title: "Sample feed", icon: "line-photo.png") {
                send { api in
                    let page = try await api.testFeedList(pageNum: 1, pageSize: 10)
                    guard let items = page.items else { throw KakaAccountStore.Failure.rejected }
                    return "Feed · " + String(items.count) + " entries"
                }
            }
            Text("Test order").font(.headline)
            if confirming, let sku = Int64(product), let destination = Int64(address), let count = Int(quantity) {
                Text("Create \(count) × #\(sku) for address #\(destination)? This writes an order. No payment will be opened.")
                KakaStudioButton(title: "Create test order", emphasis: true) {
                    confirming = false
                    send { api in
                        let order = try await api.testOrderCreate(productId: sku, quantity: count, addressId: destination)
                        guard let id = order.orderId else { throw KakaAccountStore.Failure.rejected }
                        return "Test order #" + String(id)
                    }
                }
                KakaStudioButton(title: "Cancel") { confirming = false }
            } else {
                field("Product ID", value: $product)
                field("Address ID", value: $address)
                field("Quantity", value: $quantity)
                KakaStudioButton(title: "Review test order") { confirming = true }
                    .disabled((Int64(product) ?? 0) <= 0 || (Int64(address) ?? 0) <= 0 || (Int32(quantity) ?? 0) <= 0)
            }
            if busy { KakaRhythmProgress(title: "Checking…") }
            if !outcome.isEmpty { Text(outcome).accessibilityAddTraits(.updatesFrequently) }
        }
        .disabled(busy)
        .interactiveDismissDisabled(busy)
    }

    private func field(_ title: String, value: Binding<String>) -> some View {
        TextField(title, text: value).keyboardType(.numberPad).accessibilityLabel(title)
            .padding(14).modifier(KakaControlSurface())
    }

    private func send(_ work: @escaping (KakaV2API) async throws -> String) {
        guard !busy else { return }
        busy = true
        outcome = ""
        Task {
            defer { busy = false }
            do { outcome = try await store.withAPI(work) }
            catch { outcome = store.message(error) }
        }
    }
}
#endif

struct VavaSafetyCenter: View {
    @State private var selected: MemberSection?
    @State private var support = false

    var body: some View {
        KakaStudioSheet(title: "Safety & reports", art: .account) {
            VStack(spacing: 0) {
                KakaStudioRow(title: "Blocked accounts", detail: "Review or unblock people",
                              icon: "line-stop.png", grouped: true) { selected = .blocked }
                KakaTheme.line.frame(height: 0.5).padding(.leading, 35)
                KakaStudioRow(title: "My reports", detail: "Check replies from support",
                              icon: "line-mail.png", grouped: true) { selected = .reports }
            }
            .padding(.horizontal, 14).padding(.vertical, 5)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
            KakaStudioButton(title: "Contact support", icon: "line-chat.png", emphasis: true) { support = true }
        }
        .modifier(VavaSheetPresentation(height: 372))
        .fullScreenCover(isPresented: $support) {
            KakaStudioSheet(title: "Contact support", art: .voice) { KakaNativeChatView() }
        }
        .fullScreenCover(item: $selected) { section in MemberList(section: section) }
    }
}
