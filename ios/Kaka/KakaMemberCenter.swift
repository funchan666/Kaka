import SwiftUI
import WebKit

// Each section owns its request and presentation. No server-provided route is executable.
private enum MemberSection: String, Identifiable {
    case moments = "Moments", events = "Party events", online = "Online now", friends = "Friends", fans = "Followers"
    case connections = "CP Space", hosts = "Discover hosts", matches = "Matches", support = "Support ratings"
    case stars = "Weekly stars", games = "Game rewards", leaderboards = "Leaderboards", packs = "Welcome pack"
    case invite = "Invitations", clubs = "Club applications", blocked = "Blocked accounts", reports = "My reports"
    case gifts = "Gift wall", medals = "Medals", items = "Inventory", vehicles = "Vehicles"
    case tasks = "Tasks", levels = "Level benefits", vip = "VIP benefits", cards = "Chat cards"
    case balance = "Diamond history", exchanges = "Gem history", bonuses = "Recharge rewards", rebates = "Daily rebates"
    var id: String { rawValue }

    var tabs: [String] {
        switch self {
        case .moments: return ["Feed", "Official", "My posts"]
        case .hosts: return ["Online", "Live", "Following", "Featured", "Topics"]
        case .online: return ["Following", "Connections", "In a room"]
        case .friends: return ["Friends", "Party following", "Party followers"]
        case .matches: return ["Suggested", "History"]
        case .connections: return ["Relations", "Levels"]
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
        case .events, .friends, .fans, .blocked, .reports, .items, .balance, .exchanges, .rebates, .moments, .hosts, .matches, .connections: return true
        default: return false
        }
    }
}

struct KakaMemberCenter: View {
    @State private var selected: MemberSection?

    var body: some View {
        KakaRoomSheet(title: "Community & collections", locked: false) {
            group("Discover", [.moments, .events, .hosts, .matches, .stars, .leaderboards])
            group("My circle", [.online, .friends, .fans, .connections, .invite, .clubs])
            group("My collection", [.gifts, .medals, .items, .vehicles])
            group("Rewards", [.tasks, .cards, .levels, .vip, .bonuses, .packs, .rebates, .games])
            group("History & privacy", [.balance, .exchanges, .blocked, .reports, .support])
        }
        .sheet(item: $selected) { section in
            MemberList(section: section)
        }
    }

    private func group(_ name: String, _ sections: [MemberSection]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name).font(.subheadline.weight(.semibold)).foregroundStyle(KakaTheme.accent)
                .accessibilityAddTraits(.isHeader)
            ForEach(sections) { section in
                KakaStudioRow(title: section.rawValue, icon: nil, grouped: true) { selected = section }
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
    let data: KakaMemberFields
}

@MainActor
private struct MemberList: View {
    @EnvironmentObject private var store: KakaNativeStore
    let section: MemberSection
    @State private var tab = 0
    @State private var page = 1
    @State private var cursor: Int64?
    @State private var more = false
    @State private var rows: [MemberRow] = []
    @State private var header: KakaMemberFields = [:]
    @State private var loading = false
    @State private var changing = false
    @State private var feedback = ""
    @State private var entry = ""
    @State private var exchange: Int64?
    @State private var score = 0
    @State private var selected: MemberRow?
    @State private var creatingEvent = false
    @State private var game: GameSession?
    @State private var campaign: MemberRow?
    @State private var reviewStatus = false
    @StateObject private var presenter = KakaStudioPresenter()
    @State private var photo: String?
    @State private var currentRequest = UUID()
    private let size = 20

    var body: some View {
        KakaRoomSheet(title: section.rawValue, locked: changing) {
            if !section.tabs.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(section.tabs.indices, id: \.self) { index in
                            KakaStudioButton(title: section.tabs[index], emphasis: tab == index) {
                                if index != tab { tab = index }
                            }.fixedSize().accessibilityAddTraits(tab == index ? .isSelected : [])
                        }
                    }
                }
            }
            if section == .events && tab == 2 {
                KakaStudioButton(title: "Schedule an event", emphasis: true) { creatingEvent = true }
            }
            if !header.isEmpty { summary }
            if !feedback.isEmpty {
                Text(feedback).font(.subheadline).foregroundStyle(KakaTheme.muted)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            if rows.isEmpty && header.isEmpty && !loading && feedback.isEmpty {
                Text("Nothing here yet.").foregroundStyle(KakaTheme.muted)
            }
            LazyVStack(spacing: 10) {
                ForEach(rows) { item in
                    itemView(item)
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
        .background(KakaStudioPresenterAnchor(presenter: presenter).allowsHitTesting(false).accessibilityHidden(true))
        .disabled(changing)
        .interactiveDismissDisabled(changing)
        .task(id: tab) { await load() }
        .sheet(isPresented: $reviewStatus, onDismiss: { Task { await load() } }) { StoreReviewStatus() }
        .sheet(item: $game) { launch in GamePlayer(session: launch) }
        .sheet(item: $campaign) { item in
            KakaRoomSheet(title: item.data.string("activityName"), locked: false) {
                if let banner = item.data.picture("banner") {
                    KakaNativeImage(asset: "line-profile.png", remote: banner).scaledToFit()
                }
                Text(item.data.string("activityRule"))
            }
        }
        .sheet(isPresented: $creatingEvent, onDismiss: { Task { await load() } }) { PartyEventEditor() }
        .sheet(item: $selected, onDismiss: { Task { await load() } }) { item in
            MemberDetail(section: section, item: item.data)
        }
    }

    private func request(_ api: KakaV2API, user: Int64, page: Int) async throws -> Any {
        switch section {
        case .hosts:
            if tab == 3 { return try await api.luckySlotsRecommendAnchors(limit: 10).raw }
            if tab == 4 { return try await api.homeTags().raw }
            if tab == 1 { return try await api.discoverAnchorLive(currentPage: page, pageSize: size).raw }
            if tab == 2 { return try await api.discoverAnchorFollow(currentPage: page, pageSize: size).raw }
            return try await api.discoverAnchorOnline(currentPage: page, pageSize: size).raw
        case .connections:
            if tab == 1 { return try await api.cpConfig().raw }
            return try await api.cpList(targetUserId: user, pageNum: page, pageSize: size).raw
        case .leaderboards: return try await api.discoverUserRank(boardType: ["charm", "wealth", "couple"][tab], period: "week").raw
        case .matches:
            if tab == 1 { return try await api.matchRecord(pageNum: page, pageSize: size).raw }
            return try await api.matchPoolList(pageNum: page, pageSize: size).raw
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
        case .moments:
            if tab != 0 {
                return try await api.momentsQueryList(officalType: tab == 1 ? 1 : 3, keyword: tab == 2 ? user : nil,
                                                      currentPage: page, pageSize: size).raw
            }
            return try await api.momentsFeed(cursorId: page == 1 ? nil : cursor, size: size).raw
        case .events:
            if tab == 1 { return try await api.partyEventMySubscribed(page: page, size: size).raw }
            if tab == 2 { return try await api.partyEventMyCreated(page: page, size: size).raw }
            return try await api.partyEventList(page: page, size: size).raw
        case .online:
            if tab == 1 { return try await api.imConnectionList().raw }
            if tab == 2 { return try await api.imLiveList().raw }
            return try await api.userFollowAnchorsOnline().raw
        case .friends where tab > 0:
            return try await api.partyRoomGetFollowInfoList(followType: tab - 1, pageIndex: page, pageSize: size).raw
        case .friends, .fans: return try await api.userRelations(currentPage: page, pageSize: size, type: section == .friends ? 1 : 2).raw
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
        if !next { rows = []; header = [:]; more = false; cursor = nil }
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
                if selectedTab == 3 { listKeys = ["allGames"] }
            case .stars: listKeys = ["items"]
            case .matches where selectedTab == 1: listKeys = ["history"]
            case .packs where selectedTab == 1: listKeys = ["activityList"]
            case .packs:
                listKeys = ["available"]
                let tiers = KakaRoomFields.rows(fields, keys: ["tiers", "rows"])
                let purchased = tiers.first { $0.number("packConfigId") == fields.number("boughtPackConfigId") }
                if let purchased, fields.flag("bought") {
                    fields["available"] = KakaRoomFields.rows(purchased, keys: ["awards", "rows"])
                }
            case .support:
                if let ticket = fields.number("ticketId"), ticket > 0 {
                    let result = try await store.request(.customerServiceTicketsRating(ticketId: ticket))
                    fields = result as? KakaMemberFields ?? [:]
                }
                fields["support"] = try? await store.request(.customerServiceChannel())
            case .bonuses where selectedTab == 0:
                let status = try? await store.request(.checkinDetail())
                fields["bonus"] = (status as? KakaMemberFields)?["rechargeBonus"]
            case .moments where selectedTab == 0:
                listKeys = ["list", "rows"]
                if !next { fields["publishing"] = try? await store.request(.momentsPublishConfig()) }
            case .cards:
                fields["newbie"] = try await store.request(.chatcardNewbieStatus())
                fields["sign"] = try await store.request(.chatcardSigninInfo())
                fields["tasks"] = try await store.request(.chatcardTaskStatus())
                listKeys = ["tasks"]
            case .invite where selectedTab == 0:
                fields["binding"] = try await store.request(.inviteFissionBindInfo())
                fields["display"] = try? await store.request(.inviteFissionDisplayConfig())
            case .invite where selectedTab == 1: listKeys = ["last7Days"]
            case .vip:
                listKeys = selectedTab == 0 ? ["privileges"] : ["skuList"]
                if selectedTab == 1 { fields["offer"] = try? await store.request(.vipFirstPurchasePopup()) }
            case .levels: listKeys = ["benefits"]
            case .medals where selectedTab == 1: listKeys = ["slots"]
            case .medals where selectedTab == 2: listKeys = ["medals"]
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
            if !next { header = fields }
            rows += values.filter { row in
                if section == .games && tab >= 2 {
                    return row.number("vaild") != 0 && !row.string("gameName").isEmpty
                }
                if section == .medals && tab == 1 { return row.flag("worn") }
                if section == .cards { return row["visible"] == nil || row.flag("visible") }
                return true
            }.map { MemberRow(data: $0) }
            page = requestedPage
            more = section.paged && values.count == size && (section != .rebates || tab == 1)
            if section == .connections && selectedTab == 1 { more = false }
            if section == .hosts && selectedTab >= 3 { more = false }
            if section == .moments && selectedTab == 0 {
                let nextCursor = fields.number("nextCursor")
                more = values.count == size && (nextCursor ?? 0) > 0 && cursor != nextCursor
                cursor = nextCursor
            }
        } catch {
            if !Task.isCancelled && stamp == currentRequest { feedback = store.message(error) }
        }
    }

    private func selectPhoto() async {
        guard !changing, let token = store.session?.token, let controller = presenter.controller else { return }
        changing = true
        defer { changing = false }
        do {
            let uploader = KakaAvatarUpload.shared
            guard let data = try await uploader.pickRoomCover(from: controller), store.session?.token == token else { return }
            let url = try await uploader.uploadRoomCover(data, session: token)
            guard store.session?.token == token else { return }
            let check = try await store.withAPI { try await $0.momentsImgCheck(imgUrls: [url]) }
            guard check.success == true else { throw KakaAccountStore.Failure.rejected }
            photo = url
            feedback = "Photo submitted for review. You can publish once it’s approved."
        } catch { feedback = store.message(error) }
    }

    private func apply(_ request: () throws -> KakaV2Request) async {
        guard !changing, !loading else { return }
        changing = true
        defer { changing = false }
        do {
            let response = try await store.request(request())
            let answer = response as? KakaMemberFields
            guard (response as? Bool) != false, answer?["success"] as? Bool != false,
                  answer?["claimed"] as? Bool != false, answer?["published"] as? Bool != false else {
                throw KakaAccountStore.Failure.rejected
            }
            entry = ""
            exchange = nil
            photo = nil
            await load()
        } catch { feedback = store.message(error) }
    }

    private func action(_ title: String, _ request: @escaping () throws -> KakaV2Request) -> some View {
        KakaStudioButton(title: title, emphasis: true) {
            Task { await apply(request) }
        }.disabled(loading || changing)
    }

    @ViewBuilder private var summary: some View {
        switch section {
        case .moments:
            if (header["publishing"] as? KakaMemberFields)?.flag("publishEnabled") == true {
                TextField("Share a moment", text: $entry)
                    .padding(14).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                if (header["publishing"] as? KakaMemberFields)?.flag("imageUploadEnabled") == true {
                    if let photo {
                        KakaNativeImage(asset: "line-profile.png", remote: KakaRoomFields.url(photo))
                            .scaledToFit().frame(maxHeight: 160)
                        KakaStudioButton(title: "Remove photo") { self.photo = nil }
                    } else {
                        KakaStudioButton(title: "Upload photo for review") { Task { await selectPhoto() } }
                    }
                }
                action("Publish") {
                    try .momentsCreate(textContent: entry.trimmingCharacters(in: .whitespacesAndNewlines), imgUrls: photo.map { [$0] })
                }
                    .disabled(entry.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        case .cards:
            Text("\(header.string("totalCount")) chat cards").font(.title2.bold())
            if let newbie = header["newbie"] as? KakaMemberFields, newbie.flag("eligible"), !newbie.flag("claimed") {
                action("Claim welcome cards") { try .chatcardNewbieClaim() }
            }
            if let sign = header["sign"] as? KakaMemberFields {
                if !sign.flag("signedToday") { action("Daily check-in") { try .chatcardSigninPerform() } }
                if sign.flag("isVip") && !sign.flag("vipSignedToday") {
                    action("VIP check-in") { try .chatcardSigninVip() }
                }
            }
            if let tasks = header["tasks"] as? KakaMemberFields, tasks.flag("allCompleted"), !tasks.flag("claimed") {
                action("Claim task cards") { try .chatcardTaskClaim() }
            }
        case .invite where tab == 0:
            Text(header.string("inviteCode")).font(.title.bold()).textSelection(.enabled)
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
            if (header.number("todayClaimable") ?? 0) > 0 { action("Claim today’s rebate") { try .rebateClaim() } }
        case .support: supportRating
        case .connections where tab == 0:
            if let space = header["space"] as? KakaMemberFields, let visible = space["visible"] as? Bool {
                action(visible ? "Hide my CP Space" : "Show my CP Space to everyone") { try .cpSpaceSwitch(visible: !visible) }
            }
        case .games where tab >= 2:
            KakaStudioButton(title: "Pick a game for me") { chooseGame(nil) }.disabled(loading)
        case .games where tab == 0:
            if rows.contains(where: { $0.data.number("status") == 1 }) {
                action("Collect all rewards") { try .gameRetentionClaimAll() }
            }
        case .bonuses:
            if let bonus = header["bonus"] as? KakaMemberFields, bonus.flag("thresholdMet") && !bonus.flag("bonusClaimed") {
                action("Collect check-in bonus") { try .checkinBonusPerform() }
            }
        case .vip where tab == 1:
            if let offer = header["offer"] as? KakaMemberFields, offer.flag("show"), offer.flag("enabled") {
                Text("First purchase · \(offer.string("discountPercent"))% off").font(.subheadline)
            }
        case .vip:
            Text(header.flag("isVip") ? "\(header.string("remainingDays")) days left" : "VIP privileges").font(.headline)
        case .items:
            if let guardian = header["guardian"] as? KakaMemberFields, let levels = guardian["levels"] as? [Int], !levels.isEmpty {
                let labels = levels.compactMap { [1: "Bronze", 2: "Silver", 3: "Gold"][$0] }
                Text("Guardian · \(labels.joined(separator: ", "))")
            }
            if (header["dots"] as? KakaMemberFields)?.flag("hasNew") == true { action("Mark as seen") { try .itemMarkRead() } }
        case .vehicles:
            if let mounts = header["mounts"] as? KakaMemberFields, let owned = mounts["ownedMounts"] as? [Any] {
                Text("\(owned.count) vehicles in your collection")
            }
            if (header["dots"] as? KakaMemberFields)?.flag("hasUnread") == true { action("Mark as seen") { try .vehicleMarkRead() } }
        default: EmptyView()
        }
        if rows.isEmpty && !loading && section != .support && section != .cards && !(section == .invite && tab == 0) {
            Text("Nothing here yet.").foregroundStyle(KakaTheme.muted)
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
        case .hosts, .matches: return (name, row.string("anchorLevelName"), icon)
        case .leaderboards: return (name, "Rank \(row.string("rank"))", icon)
        case .games:
            if tab >= 2 { return (row.string("gameName"), "", row.picture("listPageIcon")) }
            if tab == 1 { return (name, "Rank \(row.string("rank"))", row.picture("avatarUrl")) }
            return (row.string("taskName"), "\(row.string("currentValue")) / \(row.string("targetValue"))", row.picture("rewardImage"))
        case .stars:
            let winner = row["topUser"] as? KakaMemberFields
            return (winner?.string("nickname") ?? "Weekly star", "\(row.string("topGiftCount")) gifts", winner?.picture("avatar"))
        case .packs where tab == 1:
            return (row.string("activityName"), row.dateLabel("startTime"), row.picture("banner"))
        case .packs: return (row.string("awardName"), "Day \(row.string("rewardDay"))", icon)
        case .tasks where tab == 1: return (name, row.string("reward"), icon)
        case .vip where tab == 1: return ("VIP · \(row.string("vipDays")) days", row.string("displayPrice"), nil)
        case .moments: return (name, row.string("textContent"), icon)
        case .events: return (row.string("title"), [row.string("status"), row.dateLabel("startTimeMs"), name].joined(separator: " · "), row.picture("coverUrl"))
        case .friends, .fans, .online:
            let label = name.isEmpty ? "Member " + row.string("userId") : name
            return (label, KakaRoomFields.text(row, "levelName", "level", "anchorLevelName"), icon ?? row.picture("avatar"))
        case .blocked: return (name, row.dateLabel("blockTime"), icon)
        case .reports: return (row.string("typeName"), [row.string("suggestion"), row.string("lastReply")].joined(separator: "\n"), nil)
        case .clubs: return (row.string("clubName"), row.string("status"), row.picture("clubAvatar"))
        case .gifts: return (row.string("name"), row.flag("lit") ? "Sent × \(row.string("count"))" : "Not sent yet", icon)
        case .medals: return (row.string("medalName"), row.flag("worn") ? "Wearing" : row.string("conditionText"), row.picture("medalImageUrl"))
        case .items, .vehicles: return (row.string("itemName"), row.dateLabel("expireTime"), row.picture("itemSmallImg"))
        case .tasks:
            let title = KakaRoomFields.text(row, "taskName", "promptText", "description")
            let progress = row.number("status") == 3 ? "Claimed" : "\(row.string("progress")) / \(row.string("allProgress"))"
            return (title, progress, row.picture("iconUrl"))
        case .levels: return (row.string("name"), row.string("durationText"), icon)
        case .vip: return (row.string("name"), row.string("content"), icon)
        case .cards: return (row.string("taskCode").replacingOccurrences(of: "_", with: " ").capitalized,
                             "\(row.string("currentProgress")) / \(row.string("targetProgress"))", nil)
        case .balance, .exchanges: return (row.string("remark"), "\(row.string("costNum")) · \(row.dateLabel("createTime"))", nil)
        case .bonuses where tab == 1: return (row.string("nickname"), row.string("supportLanguages"), row.picture("avatar"))
        case .bonuses: return ("\(row.string("rewardDiamondNum")) diamonds", row.dateLabel("rechargeTime"), nil)
        case .rebates:
            if tab >= 2 { return (row.string("name"), "\(row.string("dailyAmount")) per day", nil) }
            return (row.string(tab == 0 ? "date" : "claimDate"), "\(row.string("amount")) diamonds", nil)
        case .invite: return (name, tab >= 2 ? row.string("diamond") : row.dateLabel("boundTime"), icon)
        }
    }

    @ViewBuilder private func itemView(_ item: MemberRow) -> some View {
        let row = item.data
        let (title, description, image) = labels(row)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                if let image {
                    KakaNativeImage(asset: "line-profile.png", remote: image)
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
            }
            rowActions(item)
        }
        .padding(14)
        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder private func rowActions(_ item: MemberRow) -> some View {
        let row = item.data
        switch section {
        case .moments:
            if let post = row.number("id"), post > 0 {
                HStack {
                    action(row.flag("likeFlag") ? "Unlike" : "Like") { try .momentsLike(id: post, optionType: row.flag("likeFlag") ? 0 : 1) }
                    KakaStudioButton(title: "Comments") { selected = item }
                }
            }
        case .games where tab >= 2 && canLaunch(row):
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
                            if let data = info.raw as? KakaMemberFields, info.id == campaignID {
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
        case .items:
            if row.flag("isFromBag"), let bag = row.number("id"), let worn = row.number("wearStatus") {
                action(worn == 1 ? "Remove" : "Wear") { try .itemOps(type: worn == 1 ? 0 : 1, id: bag) }
            }
            if let _ = row.number("shopConfigId") { KakaStudioButton(title: "Details") { selected = item } }
        case .connections where tab == 0:
            KakaStudioButton(title: "Details") { selected = item }
        case .hosts where tab == 4: EmptyView()
        case .medals where tab == 2:
            if let medal = row.number("id"), let wearing = row.number("wearStatus") {
                action(wearing == 1 ? "Remove badge" : "Wear badge") {
                    try .partyUserWearMedal(medalIds: [medal], wearStatus: wearing == 1 ? 0 : 1)
                }
            }
        case .events, .friends, .fans, .online, .hosts, .matches, .stars, .clubs:
            KakaStudioButton(title: "Details") { selected = item }
        case .medals where row.number("medalId") != nil:
            KakaStudioButton(title: "Details") { selected = item }
        case .tasks where tab == 0 && row.string("taskCode") == "T-L01" && row.number("status") == 1:
            KakaStudioButton(title: "Review status") { reviewStatus = true }
        case .tasks where row.number("status") == 2 && !row.string("taskCode").isEmpty:
            action("Claim reward") { try .taskClaim(taskCode: row.string("taskCode")) }
        case .levels where row.string("actionType") == "CLAIM":
            if let level = row.number("userLevel"), let prop = row.number("propId") {
                action("Claim benefit") { try .userLevelBenefitClaim(userLevel: Int(level), benefitType: row.string("benefitType"), propId: prop) }
            }
        case .bonuses where tab == 0 && row.number("rewardStatus") == 1:
            if let record = row.number("recordId") {
                action("Collect diamonds") { try .rechargeIncentiveClaim(recordId: record) }
            }
        case .blocked:
            if let user = row.number("userId"), user > 0 {
                KakaStudioButton(title: "Unblock") {
                    Task { await unblock(user) }
                }.disabled(loading)
            }
        default: EmptyView()
        }
    }

    private func unblock(_ user: Int64) async {
        guard let token = store.session?.token, !changing else { return }
        changing = true
        defer { changing = false }
        do {
            try await KakaRoomChat.setBlocked(userID: user, blocked: false, session: token)
            guard store.session?.token == token else { return }
            await load()
        } catch {
            store.expireIfNeeded(error)
            feedback = store.message(error)
        }
    }
}

@MainActor
private struct MemberDetail: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dismiss) private var dismiss
    let section: MemberSection
    let item: KakaMemberFields
    @State private var info: KakaMemberFields = [:]
    @State private var children: [MemberRow] = []
    @State private var text = ""
    @State private var error = ""
    @State private var page = 0
    @State private var more = false
    @State private var busy = false
    @State private var purchaseID: Int64?
    @State private var clubMember: KakaMemberFields?
    @State private var confirming = false
    @State private var editing = false
    @State private var inviting = false

    var body: some View {
        KakaRoomSheet(title: section.rawValue, locked: busy) {
            if !error.isEmpty { Text(error).foregroundStyle(KakaTheme.liveAccent) }
            if !info.isEmpty {
                switch section {
                case .events: event
                case .moments: moment
                case .medals: medals
                case .connections, .stars, .clubs, .items: collectionDetails
                default: profile
                }
            }
            if busy { KakaRhythmProgress(title: "Updating…") }
            if !error.isEmpty { KakaStudioButton(title: "Retry") { Task { await update() } } }
        }
        .disabled(busy)
        .interactiveDismissDisabled(busy)
        .task { await update() }
        .sheet(isPresented: $editing, onDismiss: { Task { await update() } }) { PartyEventEditor(event: info) }
        .sheet(isPresented: $inviting) {
            if let id = info.number("eventId") { PartyEventInvites(eventID: id) }
        }
    }

    @ViewBuilder private var event: some View {
        if let cover = info.picture("coverUrl") {
            KakaNativeImage(asset: "line-profile.png", remote: cover).scaledToFit().clipShape(RoundedRectangle(cornerRadius: 14))
        }
        Text(info.string("title")).font(.title2.bold())
        Text(info.dateLabel("startTimeMs")).foregroundStyle(KakaTheme.accent)
        Text(info.string("description"))
        if let id = info.number("eventId"), info.string("status") != "Ended" {
            KakaStudioButton(title: "Invite friends") { inviting = true }
            if info.flag("owner") {
                if info.string("status") == "Upcoming" {
                    KakaStudioButton(title: "Edit event") { editing = true }
                }
                destructive("Cancel event") { try .partyEventCancel(eventId: id) }
            } else {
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
            HStack {
                KakaPortrait(url: member.data.picture("avatar"), size: 34)
                Text(member.data.string("nickname"))
            }
        }
    }

    @ViewBuilder private var moment: some View {
        Text(info.string("nickname")).font(.headline)
        Text(info.string("textContent"))
        ForEach((info["imgUrls"] as? [String] ?? []).prefix(9), id: \.self) { address in
            if let url = KakaRoomFields.url(address) {
                KakaNativeImage(asset: "line-profile.png", remote: url).scaledToFit()
            }
        }
        if let post = info.number("id") {
            if info.number("userId") == store.session?.userID {
                destructive("Delete post") { try .momentsDelete(id: post) }
            }
            TextField("Add a comment", text: $text)
                .padding(12).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            KakaStudioButton(title: "Post comment", emphasis: true) {
                let content = text.trimmingCharacters(in: .whitespacesAndNewlines)
                Task { await update({ try .momentsComment(friendsCircleId: post, commentContent: content) }) }
            }.disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        ForEach(children) { comment in
            VStack(alignment: .leading, spacing: 4) {
                Text(comment.data.string("nickname")).font(.subheadline.bold()).foregroundStyle(KakaTheme.accent)
                Text(comment.data.string("commentContent"))
            }
        }
        if more { KakaStudioButton(title: "More comments") { Task { await update(next: true) } } }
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
        case .clubs:
            if let clubMember {
                Text("\(clubMember.string("nickname")) · \(clubMember.string("levelName"))")
                Text("\(clubMember.string("countryName")) · Following \(clubMember.string("followCount"))")
            }
            Text(info.string("name")).font(.title2.bold())
            Text(info.string("topic"))
            if let clubID = item.number("clubId"), info.string("viewerJoinStatus") == "none", !info.flag("full") {
                KakaStudioButton(title: "Apply to join") {
                    Task { await update({ try .clubApply(clubId: clubID) }) }
                }
            }
            if let clubID = item.number("clubId"), info.string("viewerJoinStatus") == "member" {
                destructive("Request to leave") { try .clubExitRequest(clubId: clubID) }
            }
        case .stars: Text("My rank · \(info.string("rank"))").font(.headline)
        case .items: Text(info.string("itemName")).font(.headline)
        default: EmptyView()
        }
        ForEach(children) { child in
            let row = child.data
            HStack {
                if section == .items {
                    if let sku = row.number("id"), let shop = item.number("shopConfigId"), let price = row.number("price"), price >= 0 {
                        let label = "\(row.string("validDays")) days · \(price) diamonds"
                        KakaStudioButton(title: purchaseID == sku ? "Buy · \(label)" : label, emphasis: purchaseID == sku) {
                            if purchaseID == sku {
                                Task { await purchase(shop: shop, sku: sku, price: price) }
                            } else { purchaseID = sku }
                        }
                        if purchaseID == sku { KakaStudioButton(title: "Cancel") { purchaseID = nil } }
                    }
                } else {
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
                    Text(KakaRoomFields.text(row, "statValue", "clubRole", "taskDesc"))
                        .font(.subheadline).foregroundStyle(KakaTheme.muted)
                }
            }
        }
    }

    private var profile: some View {
        VStack(alignment: .leading, spacing: 10) {
            KakaPortrait(url: info.picture("avatarUrl"), size: 72)
            Text(info.string("nickname")).font(.title2.bold())
            Text("\(info.string("followCount")) following · \(info.string("fansCount")) followers")
            ForEach(children) { gift in Text("\(gift.data.string("name")) × \(gift.data.string("count"))") }
        }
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

    private func purchase(shop: Int64, sku: Int64, price: Int64) async {
        guard !busy, purchaseID == sku else { return }
        busy = true
        purchaseID = nil
        defer { busy = false }
        do {
            let current = try await store.request(.itemShopGetItem(shopConfigId: shop))
            let products = KakaRoomFields.rows(current, keys: ["rows"])
            guard products.contains(where: { $0.number("id") == sku && $0.number("price") == price }) else {
                error = "This offer changed. Reopen the item for current prices."
                return
            }
            _ = try await store.request(.itemShopPurchase(shopConfigId: shop, skuId: sku, quantity: 1))
            dismiss()
        } catch { self.error = store.message(error) }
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
                text = ""
                confirming = false
                if close { dismiss(); return }
            }
            let detail: Any
            var list: [KakaMemberFields]
            switch section {
            case .stars:
                guard let id = item.number("subActivityId") else { throw KakaAccountStore.Failure.rejected }
                let ranks = try await store.request(.leaderboardGetRealTimeRanking(subActivityId: id))
                detail = try await store.request(.leaderboardGetUserRanking(subActivityId: id))
                list = KakaRoomFields.rows(ranks, keys: ["rows"])
            case .connections:
                guard let id = item.number("relationId") else { throw KakaAccountStore.Failure.rejected }
                detail = try await store.request(.cpDetail(relationId: id))
                list = ["left", "right"].compactMap { (detail as? KakaMemberFields)?[$0] as? KakaMemberFields }
            case .clubs:
                guard let id = item.number("clubId") else { throw KakaAccountStore.Failure.rejected }
                detail = try await store.request(.clubCard(clubId: id))
                let members = try await store.request(.clubMembers(clubId: id, page: 1, size: 20))
                list = KakaRoomFields.rows(members, keys: ["list"])
                if let tasks = try? await store.request(.clubTaskPanel(clubId: id)) {
                    list += KakaRoomFields.rows(tasks, keys: ["tasks"])
                }
            case .items:
                guard let id = item.number("shopConfigId") else { throw KakaAccountStore.Failure.rejected }
                detail = try await store.request(.itemShopDetail(shopConfigId: id))
                let options = try await store.request(.itemShopGetItem(shopConfigId: id))
                list = KakaRoomFields.rows(options, keys: ["rows"])
            case .events:
                guard let id = item.number("eventId") else { throw KakaAccountStore.Failure.rejected }
                detail = try await store.request(.partyEventDetail(eventId: id))
                list = KakaRoomFields.rows(detail, keys: ["subscribers"])
            case .moments:
                guard let id = item.number("id") else { throw KakaAccountStore.Failure.rejected }
                detail = try await store.request(.momentsDetail(id: id))
                let target = next ? page + 1 : 1
                let result = try await store.request(.momentsGetComments(friendsCircleId: id, currentPage: target, pageSize: 20))
                list = KakaRoomFields.rows(result, keys: ["rows"])
                page = target
                more = list.count == 20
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
                guard let id = item.number("userId") else { throw KakaAccountStore.Failure.rejected }
                detail = try await store.request(.userProfile(userId: id))
                list = KakaRoomFields.rows(detail, keys: ["giftWallSent"])
            }
            guard store.session?.token == token, let fields = detail as? KakaMemberFields, !fields.isEmpty else {
                throw KakaAccountStore.Failure.rejected
            }
            info = fields
            children = (next ? children : []) + list.map { MemberRow(data: $0) }
        } catch { self.error = store.message(error) }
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

    private var cover: String {
        if !event.isEmpty { return event.string("coverUrl") }
        return rooms.first { $0.data.number("roomId") == target }?.data.string("roomAvatar") ?? ""
    }

    private var valid: Bool {
        guard ready, target != nil, !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              title.utf16.count <= 50, details.utf16.count <= 300, start > Date(), end > start,
              let maximum, end.timeIntervalSince(start) <= Double(maximum) * 3600 else { return false }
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
                    else if KakaRoomFields.url(cover) == nil { Text("Add a cover to your Party room first.") }
                }
                if let maximum, target != nil {
                    TextField("Event title", text: $title)
                        .padding(12).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                    TextField("Description", text: $details)
                        .padding(12).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                    Text("\(title.utf16.count)/50 · \(details.utf16.count)/300").font(.caption)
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
                _ = try await store.request(.partyEventEdit(eventId: eventID, title: title, description: details,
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
                KakaStudioButton(title: person.data.string("nickname"), emphasis: recipients.contains(account)) {
                    if recipients.contains(account) { recipients.remove(account) }
                    else if recipients.count < 100 { recipients.insert(account) }
                }.accessibilityAddTraits(recipients.contains(account) ? .isSelected : [])
            }
            if more { KakaStudioButton(title: "More friends") { Task { await perform(send: false) } } }
        }
        .disabled(working)
        .interactiveDismissDisabled(working)
        .task { if page == 0 { await perform(send: false) } }
    }

    private func perform(send: Bool) async {
        guard !working else { return }
        working = true
        defer { working = false }
        do {
            if send {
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

private extension MemberList {
    func canLaunch(_ row: KakaMemberFields) -> Bool {
        switch row.string("gameType").lowercased() {
        case "vvvapis": return !row.string("gameId").isEmpty
        case "yomi": return yomiTemplate(row) != nil
        default: return false
        }
    }

    // The API describes two Yomi query conventions. Only fill a convention declared in
    // the catalog link itself, never choose one based on screen size or a client-supplied URL.
    func yomiTemplate(_ row: KakaMemberFields) -> URLComponents? {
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

    func gameURL(_ row: KakaMemberFields, owner: Int64) async throws -> URL {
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
                guard canLaunch(chosen) else {
                    feedback = "\(chosen.string("gameName")) isn’t available in this app yet."
                    return
                }
                let url = try await gameURL(chosen, owner: owner)
                guard owner == store.session?.userID else { return }
                feedback = ""
                game = GameSession(title: chosen.string("gameName"), url: url, owner: owner)
            } catch { feedback = store.message(error) }
        }
    }
}

private struct GameSession: Identifiable {
    let id = UUID()
    let title: String
    let url: URL
    let owner: Int64
}

@MainActor
private struct GamePlayer: View {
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
                GameBrowser(url: session.url, ready: $loaded, failed: $failed)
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
    @Binding var ready: Bool
    @Binding var failed: Bool

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        let page = WKWebView(frame: .zero, configuration: configuration)
        page.navigationDelegate = context.coordinator
        page.load(URLRequest(url: url))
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
            let allowed = action.request.url?.scheme?.lowercased() == "https" &&
                (action.targetFrame?.isMainFrame == false || action.request.url?.host == page.url.host)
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
