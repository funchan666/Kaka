import SwiftUI

private typealias Fields = KakaMemberFields

private struct VavaRocketLevels: View {
    let fields: Fields
    @State private var expanded = false

    var body: some View {
        let levels = KakaRoomFields.rows(fields, keys: ["levels"])
        if !levels.isEmpty {
            KakaStudioButton(title: expanded ? "Hide level rewards" : "Level rewards", icon: "line-gift.png") {
                expanded.toggle()
            }
            if expanded {
                ForEach(levels.indices, id: \.self) { index in
                    let level = levels[index]
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            if let url = level.picture("widgetIconUrl") ?? level.picture("rocketImageUrl") {
                                KakaNativeImage(asset: "line-gift.png", remote: url)
                                    .scaledToFit().frame(width: 42, height: 42).accessibilityHidden(true)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                let name = level.string("lvName")
                                Text(name.isEmpty ? "Level \(level.string("lvNo"))" : name).font(.headline)
                                if let threshold = level.number("fvThreshold") {
                                    Text("\(threshold) energy").font(.footnote).foregroundStyle(KakaTheme.muted)
                                }
                            }
                        }
                        rewards(level, "roomUsersRewards", "Room rewards")
                        rewards(level, "top1Rewards", "Top contributor")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12).modifier(KakaControlSurface(fill: KakaTheme.surface))
                }
            }
        }
    }

    @ViewBuilder private func rewards(_ level: Fields, _ key: String, _ title: String) -> some View {
        let items = KakaRoomFields.rows(level, keys: [key])
        if !items.isEmpty {
            Text(title).font(.subheadline.bold()).foregroundStyle(KakaTheme.accent)
            ForEach(items.indices, id: \.self) { i in
                let item = items[i]
                HStack(spacing: 8) {
                    if let art = item.picture("iconUrl") {
                        KakaNativeImage(asset: "line-gift.png", remote: art)
                            .scaledToFit().frame(width: 30, height: 30).accessibilityHidden(true)
                    }
                    Text(item.string("itemNameEn"))
                    if let count = item.number("itemQuantity") { Text("× \(count)") }
                    if let hours = item.number("durationHours"), hours > 0 {
                        Text("\(hours)h").foregroundStyle(KakaTheme.muted)
                    }
                }.font(.footnote).accessibilityElement(children: .combine)
            }
        }
    }
}

@MainActor
struct KakaRoomActivity: View {
    @EnvironmentObject private var store: KakaNativeStore
    let room: KakaNativeRoom
    let visit: UUID
    let voice: KakaVoiceManagementContext?
    @State private var manager = false
    @State private var options: [MemberRow] = []
    @State private var review: Review?
    @State private var ticketBox: Int64?
    @State private var detail = ""
    @State private var dropWinners: [MemberRow] = []
    @State private var fees: [Int] = []
    @State private var wager = ""
    @State private var basket: [Int] = []
    @State private var recipient = ""
    @State private var bullet = ""
    @State private var currentOrder: Int64?
    @State private var exitFailed = false
    @State private var round = 1
    @State private var sponsorID = ""
    @State private var showRules = false

    private struct Review {
        let id = UUID()
        let title: String
        let request: KakaV2Request
    }


    private enum Tab: String, Identifiable {
        case play = "Live games"
        case contributions = "Supporters", gifts = "Recent gifts", wishes = "Wishes", received = "Weekly stars"
        case guardians = "Guardians", duel = "PK", activities = "Events", museum = "Museum", tips = "Featured gifts"
        case programs = "Programs", lucky = "Lucky number", battle = "Battle", games = "Games", wheel = "Wheel"
        case broadcast = "Shoutout", jackpot = "Jackpot", partyGifts = "Quick gifts", roomTasks = "Room tasks"
        case rocket = "Rocket", rewards = "Watch rewards", leaderboard = "Winners", history = "My wins"
        case boxes = "Reward boxes", packets = "Diamond drops", sendDrop = "Send a drop", plans = "Guardian plans"
        case bag = "Gift bag", surprise = "Mystery gifts", profile = "Host", catalog = "Gift catalog"
        var id: String { rawValue }
    }

    @State private var selection: Tab?
    @State private var state: Fields = [:]
    @State private var list: [MemberRow] = []
    @State private var page = 1
    @State private var more = false
    @State private var busy = false
    @State private var note = ""
    @State private var feedback = ""
    @State private var programName = ""
    @State private var performer: Int64?
    @State private var editor: MemberRow?
    @State private var performers: [MemberRow] = []
    @State private var requestID = UUID()
    @State private var deleting: Int64?
    @State private var luckyNumber = ""
    @State private var range = 1

    private struct Grouping {
        let title: String
        let tabs: [Tab]
        init(_ title: String, _ tabs: [Tab]) {
            self.title = title
            self.tabs = tabs
        }
    }

    private var groups: [Grouping] {
        if room.kind == .voice {
            var party: [Tab] = [.battle, .roomTasks, .broadcast, .profile]
            var games: [Tab] = [.lucky, .wheel, .jackpot]
            if KakaServiceBridge.supports(.partyProgramList) { party.insert(.programs, at: 0) }
            if KakaServiceBridge.supports(.partyRoomGameList) && KakaServiceBridge.supports(.partyRoomGameStatus) {
                games.insert(.games, at: 0)
            }
            return [
                Grouping("Party", party),
                Grouping("Gifts", [.partyGifts, .bag, .surprise, .rocket]),
                Grouping("Games", games)
            ]
        }
        return [
            Grouping("Live", [.contributions, .duel, .wishes, .received, .activities]),
            Grouping("Gifts", [.gifts, .tips, .bag, .catalog, .surprise, .museum]),
            Grouping("Guardians", [.guardians, .plans]),
            Grouping("Rewards", [.rewards, .rocket, .boxes, .packets, .sendDrop]),
            Grouping("Games", [.play, .history, .leaderboard])
        ]
    }

    private var tab: Tab { selection ?? groups[0].tabs[0] }
    private var groupIndex: Int { groups.firstIndex(where: { $0.tabs.contains(tab) }) ?? 0 }
    private var id: Int64 { room.serverID }
    @State private var game: GameSession?
    private struct GiftChoice: Identifiable { let id: Int64 }
    @State private var giftChoice: GiftChoice?
    @State private var museumGroupID: Int64?
    @State private var museumFilter = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private func select(_ option: Tab) {
        guard tab != option, !busy, review == nil, currentOrder == nil else { return }
        leaveBox()
        selection = option
        state = [:]
        list = []
        options = []
        note = ""
        detail = ""
        feedback = ""
        more = false
        showRules = false
        clearEditor()
    }

    private var navigation: some View {
        let index = groupIndex
        let choices = groups[index].tabs
        return VStack(alignment: .leading, spacing: 6) {
            KakaSectionPicker(titles: groups.map(\.title), selected: index) { group in
                if let first = groups[group].tabs.first { select(first) }
            }
            KakaSectionPicker(titles: choices.map(\.rawValue), selected: choices.firstIndex(of: tab) ?? 0, compact: true) {
                select(choices[$0])
            }.id(index)
        }.disabled(busy || review != nil || currentOrder != nil)
    }

    var body: some View {
        ScrollViewReader { proxy in
            panel.onChange(of: review?.id) { key in
                guard let key else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                    proxy.scrollTo(key, anchor: .center)
                }
            }
        }
        .sheet(item: $game, onDismiss: { Task { await load() } }) { session in
            GamePlayer(session: session).task { await observeGame(session) }
        }
        .sheet(item: $giftChoice, onDismiss: { Task { await load() } }) { gift in
            if room.kind == .voice {
                KakaVoiceGiftSheet(room: room, visit: visit, requestedUser: nil, initialGiftID: gift.id)
            } else {
                KakaRoomGiftSheet(room: room, visit: visit, initialGiftID: gift.id)
            }
        }
    }

    private func participantID(_ row: Fields) -> Int64? {
        switch tab {
        case .programs: return row.number("performerId")
        case .battle: return row.number("uid") ?? row.number("senderUid")
        case .jackpot: return row.number("userId")
        case .packets: return row.number("senderId")
        case .rocket: return row["claimStatus"] == nil ? row.number("userId") : nil
        case .contributions, .gifts, .received, .duel, .guardians, .wishes, .wheel, .lucky, .leaderboard:
            return row.number("userId")
        default: return nil
        }
    }

    private var panel: some View {
        let visible = list.filter { item in
            guard !store.blockedMemberIDs.contains(participantID(item.data) ?? 0) else { return false }
            guard tab == .museum else { return true }
            if let museumGroupID, item.data.number("displayGroup") != museumGroupID { return false }
            if museumGroupID == nil, item.data.flag("duplicateGift") { return false }
            return museumFilter == 0 || item.data.flag("lit") == (museumFilter == 1)
        }
        return KakaRoomSheet(title: room.title, locked: busy || currentOrder != nil,
                      art: room.kind == .voice ? .voice : .live, portrait: room.cover) {
            navigation
            if busy { KakaRhythmProgress(title: "Updating…") }
            if !note.isEmpty { Text(note).foregroundStyle(KakaTheme.accent) }
            if !feedback.isEmpty { Text(feedback).foregroundStyle(KakaTheme.muted) }
            if let review {
                VStack(alignment: .leading, spacing: 14) {
                    Text(review.title).font(.headline)
                    KakaRoomActionGroup {
                        KakaStudioButton(title: "Cancel") { self.review = nil }
                        submit("Confirm", emphasis: true) { review.request }
                    }.disabled(busy)
                }
                .padding(14).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                .id(review.id)
            }
            if !detail.isEmpty {
                Text(detail).font(.subheadline.weight(.medium)).fixedSize(horizontal: false, vertical: true)
                if tab == .packets { dropWinnerList }
            }
            VStack(alignment: .leading, spacing: 12) {
                controls
                batchControl
                if tab == .programs { sponsorLookup }
                if tab == .programs && state.flag("canManage") { programEditor }
                if tab == .rewards, !state.string("rules").isEmpty {
                    KakaStudioButton(title: showRules ? "Hide rules" : "How to play") { showRules.toggle() }
                    if showRules { Text(state.string("rules")).font(.subheadline) }
                }
                if tab == .lucky && !state.isEmpty { luckyControls }
                if tab == .wishes && !list.isEmpty {
                    HStack {
                        submit("Helpful") { try .discoverLiveWishRate(roomId: id, rating: 1) }
                        submit("Not helpful") { try .discoverLiveWishRate(roomId: id, rating: 2) }
                    }
                }
                LazyVStack(spacing: 12) {
                    ForEach(visible) { item in
                        VStack(alignment: .leading, spacing: 10) {
                            display(item.data)
                            rewardAction(item.data)
                            if tab == .programs { programActions(item) }
                            if tab == .games && manager { gameAction(item.data) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 14))
                    }
                }
            if !busy && visible.isEmpty && options.isEmpty && (note.isEmpty || tab == .museum) && feedback.isEmpty && detail.isEmpty && fees.isEmpty &&
                (state.isEmpty || state["rows"] != nil || tab == .packets || tab == .museum || tab == .rocket) {
                    VStack(spacing: 12) {
                        KakaNativeImage(asset: emptyIcon).scaledToFit().frame(width: 34, height: 34)
                            .foregroundStyle(KakaTheme.accent).accessibilityHidden(true)
                        Text(emptyMessage).font(.subheadline).foregroundStyle(KakaTheme.muted).multilineTextAlignment(.center)
                    }.padding(24).frame(maxWidth: .infinity)
                }
                if more { KakaStudioButton(title: "Load more") { Task { await load(next: true) } } }
                KakaStudioButton(title: "Refresh") { Task { await load() } }
            }.disabled(busy || review != nil)
        }
        .onDisappear { leaveBox() }
        .interactiveDismissDisabled(busy || review != nil || currentOrder != nil)
        .task(id: tab) { await load() }
    }

    private var dropWinnerList: some View {
        LazyVStack(spacing: 6) {
            ForEach(dropWinners) { winner in
                let row = winner.data
                if let user = row.number("userId"), !store.blockedMemberIDs.contains(user) {
                    HStack(spacing: 10) {
                        KakaPortrait(url: row.picture("userAvatar"), size: 40)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(row.string("userName")).font(.subheadline.bold())
                            Text("\(row.string("diamonds")) diamonds\(row.flag("topShare") ? " · Top share" : "")").font(.caption.monospacedDigit())
                                .foregroundStyle(KakaTheme.accent)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        VavaSafetyButton(userID: user, name: row.string("userName"),
                                         context: "Diamond drop", roomID: id, portrait: row.picture("userAvatar"))
                    }
                    .padding(10).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }

    private var emptyIcon: String {
        switch tab {
        case .contributions, .guardians, .received, .leaderboard: return "line-ranks.png"
        case .bag, .tips, .catalog, .gifts, .partyGifts, .museum, .surprise: return "line-gift.png"
        case .programs, .roomTasks, .broadcast: return "line-mic.png"
        default: return "line-info.png"
        }
    }

    private var emptyMessage: String {
        switch tab {
        case .contributions: return "Supporters will appear here when they send a gift."
        case .gifts: return "No gifts sent during this live yet."
        case .bag: return "Your gift bag is empty."
        case .programs: return "There are no programs on the schedule."
        case .games: return "No games running in this room."
        case .packets: return "No active diamond drops."
        case .history: return "Your wins will appear here."
        case .guardians: return "This host has no guardians yet."
        case .museum: return "No gifts match this selection."
        default: return "No \(tab.rawValue.lowercased()) available right now."
        }
    }

    private func display(_ row: Fields) -> some View {
        let art = KakaRoomFields.text(row, "avatar", "icon", "performerAvatar", "giftImg", "giftSmallImg", "coverUrl", "liveIcon")
        let primaryTitle = KakaRoomFields.text(row, "programName", "nickname", "giftName", "name", "gameName", "liveName", "guideText", "prizeName", "activityType")
        let secondaryTitle = KakaRoomFields.text(row, "itemNameEn", "tierName", "levelName", "boxName", "senderName", "prizeType", "targetMinutes")
        let title = !primaryTitle.isEmpty ? primaryTitle : (!secondaryTitle.isEmpty ? secondaryTitle : tab.rawValue)
        let subtitle: String
        switch tab {
        case .programs: subtitle = "\(row.string("performerName")) · \(row.string("wantCount")) interested"
        case .gifts: subtitle = "\(row.string("formattedTime")) × \(row.string("giftCount"))"
        case .wishes: subtitle = "\(row.string("totalDia")) diamonds"
        case .guardians: subtitle = "\(row.string("remainDays")) days remaining"
        case .contributions: subtitle = "\(row.string("totalDiamond")) diamonds"
        case .received: subtitle = "\(row.string("costNum")) diamonds"
        case .duel: subtitle = KakaRoomFields.text(row, "contribution", "diamonds")
        case .battle:
            let score = row.number("personalScore").map { "\($0) points" } ?? row.number("diamonds").map { "\($0) diamonds" }
            subtitle = [row.string("displayRole"), row.flag("isCrownHolder") ? "Crown" : "", score ?? ""]
                .filter { !$0.isEmpty }.joined(separator: " · ")
        case .lucky: subtitle = row.string("luckyNumber")
        case .wheel: subtitle = "\(row.string("totalBet")) diamonds"
        case .jackpot:
            subtitle = [row.string("prizeName") == title ? "" : row.string("prizeName"),
                        KakaRoomFields.text(row, "rewardAmount", "rewardQuantity", "estimateAmount")]
                .filter { !$0.isEmpty }.joined(separator: " · ")
        case .games: subtitle = row.flag("running") ? "Playing" : ""
        case .museum:
            let progress = row.flag("lit") ? "Lit · Sent × \(row.number("sendCount") ?? 0)" : "Not lit"
            subtitle = [progress, row.number("giftPrice").map { "\($0) diamonds" }].compactMap { $0 }.joined(separator: " · ")
        case .partyGifts, .tips: subtitle = "\(row.string("giftPrice")) diamonds"
        case .bag:
            subtitle = ["In your bag · \(row.string("quantity"))", row.string("remainingTimeDesc")]
                .filter { !$0.isEmpty }.joined(separator: " · ")
        case .profile: subtitle = row.flag("isObtained") ? "Collected" : ""
        case .rocket:
            if let energy = row.number("energy") {
                subtitle = "\(energy) energy"
            } else {
                let amount = row.number("diamondAmount").flatMap { $0 > 0 ? "\($0) diamonds" : nil }
                let number = row.number("itemQuantity").flatMap { $0 > 0 ? "× \($0)" : nil }
                let hours = row.number("validHours").flatMap { $0 > 0 ? "\($0)h" : nil }
                subtitle = [amount, number, hours].compactMap { $0 }.joined(separator: " · ")
            }
        case .history, .leaderboard: subtitle = "\(row.string("prizeType")) × \(row.string("prizeQuantity"))"
        case .rewards: subtitle = "\(row.string("targetMinutes")) min · \(row.string("remainDraws")) draws left"
        case .boxes: subtitle = "\(row.string("needPoint")) points"
        case .packets: subtitle = "\(row.string("claimedCount")) of \(row.string("giftCount")) claimed"
        case .sendDrop: subtitle = "\(row.string("totalDiamonds")) diamonds"
        case .surprise: subtitle = "\(row.string("boxPrice")) diamonds"
        case .catalog: subtitle = "\(row.string("price")) diamonds"
        case .activities:
            if let days = row.number("remainDays"), days > 0 { subtitle = "\(days) days left" }
            else if let end = row.number("endTime"), end > 0 { subtitle = "Ends \(row.dateLabel("endTime"))" }
            else { subtitle = "" }
        case .play, .roomTasks, .broadcast, .plans: subtitle = ""
        }
        return HStack(spacing: 12) {
            if let rank = row.number("rank"), rank > 0 {
                Text(String(rank)).font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(rank <= 3 ? KakaTheme.accent : KakaTheme.muted)
                    .frame(minWidth: 22)
                    .accessibilityLabel("Rank \(rank)")
            }
            if let url = KakaRoomFields.url(art.isEmpty ? KakaRoomFields.text(row, "itemIconUrl", "tierIcon", "giftIcon", "senderAvatar", "prizeIcon", "img", "unlockBoxIcon") : art) {
                if [Tab.contributions, .received, .guardians, .duel, .wishes, .battle, .lucky, .wheel].contains(tab) {
                    KakaPortrait(url: url, size: 46)
                } else {
                    KakaNativeImage(asset: emptyIcon, remote: url)
                        .scaledToFit().frame(width: 54, height: 54).clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                if !subtitle.isEmpty { Text(subtitle).font(.subheadline).foregroundStyle(KakaTheme.muted) }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            if let user = participantID(row) {
                let name = KakaRoomFields.text(row, "performerName", "nickname", "senderName")
                let reference = tab == .programs ? "Party program #\(row.string("programId"))" : tab.rawValue
                VavaSafetyButton(userID: user, name: name.isEmpty ? "Member \(user)" : name,
                                 context: reference, roomID: id, subject: tab == .programs ? "program" : "account")
            }
        }
    }

    private func load(next: Bool = false) async {
        guard !busy, KakaNativeRoomRuntime.shared.owns(visit) else { return }
        busy = true
        defer { busy = false }
        if !next { state = [:]; list = []; more = false; note = ""; performers = [] }
        feedback = ""
        detail = ""
        dropWinners = []
        options = []
        manager = false
        fees = []
        basket = []
        if !next { recipient = "" }
        wager = ""
        let targetPage = next ? page + 1 : 1
        do {
            if (tab == .battle || tab == .games), let voice, let user = store.session?.userID {
                let role = try? await voice.roomRole(for: user, in: store)
                manager = role?.canManage == true && voice.state(in: store) != nil
            }
            let snapshot = try await store.withAPI { api in try await fetch(api, page: targetPage) }
            guard KakaNativeRoomRuntime.shared.owns(visit), !Task.isCancelled else { return }
            state = snapshot.0
            let rows = snapshot.1
            list.append(contentsOf: rows.map { MemberRow(data: $0) })
            page = targetPage
            more = [Tab.guardians, .gifts, .lucky, .bag, .history].contains(tab) && rows.count == 20
            if tab == .guardians, let hasMore = state["hasMore"] as? Bool { more = hasMore && !rows.isEmpty }
        } catch {
            if !Task.isCancelled { feedback = store.message(error) }
        }
    }

    private func fetch(_ api: KakaV2API, page: Int) async throws -> (Fields, [Fields]) {
        let host = room.host?.id
        let payload: Any
        var keys = ["rows"]
        switch tab {
        case .contributions:
            guard let host else { throw KakaAccountStore.Failure.unavailable }
            payload = try await api.discoverLiveContributionRank(anchorId: host, roomId: id).raw
        case .gifts: payload = try await api.discoverLiveGiftRecord(roomId: id, currentPage: page, pageSize: 20).raw
        case .wishes:
            guard let host else { throw KakaAccountStore.Failure.unavailable }
            payload = try await api.discoverLiveWishTop6(roomId: id, anchorId: host).raw
        case .received:
            guard let host else { throw KakaAccountStore.Failure.unavailable }
            payload = try await api.discoverLiveReceiveRank(rankType: "week", anchorUserId: host).raw
            keys = ["anchorReceiveRankList"]
        case .duel:
            guard let host else { throw KakaAccountStore.Failure.unavailable }
            let round = try await api.discoverLivePkDetail(roomId: id)
            guard let match = round.pkId, !match.isEmpty, (round.pkStatus ?? 0) > 0 else {
                note = "No PK in progress."
                return ([:], [])
            }
            payload = try await api.discoverLivePkRank(pkId: match, anchorId: host).raw
        case .guardians:
            guard let host else { throw KakaAccountStore.Failure.unavailable }
            let status = try await api.guardianMyStatus(anchorId: host)
            let active = [("Bronze", status.bronzeRemainDays), ("Silver", status.silverRemainDays), ("Gold", status.goldRemainDays)]
            note = active.compactMap { title, days -> String? in
                guard let days, days > 0 else { return nil }
                return "\(title) · \(days) days left"
            }.joined(separator: "\n")
            payload = try await api.guardianList(anchorId: host, pageNum: page, pageSize: 20).raw
        case .museum:
            guard let host else { throw KakaAccountStore.Failure.unavailable }
            let value = try await api.giftMuseum(anchorId: host)
            let fields = value.raw as? Fields ?? [:]
            let groups = KakaRoomFields.rows(fields, keys: ["groups"])
            var cards = KakaRoomFields.rows(fields, keys: ["list"])
            var seen = Set(cards.compactMap { $0.number("giftId") })
            for group in groups {
                for var card in KakaRoomFields.rows(group, keys: ["cards"]) {
                    if let gift = card.number("giftId") { card["duplicateGift"] = !seen.insert(gift).inserted }
                    card["displayGroup"] = group["groupId"]
                    cards.append(card)
                }
            }
            if let selected = museumGroupID, !groups.contains(where: { $0.number("groupId") == selected }) {
                museumGroupID = nil
            }
            note = fields.string("wallName")
            return (fields, cards)
        case .activities:
            let panel = try await api.discoverLiveActivityPanel().raw as? Fields
            let promoted = panel?["launchList"] as? [Fields] ?? []
            let featured = panel?["exposureList"] as? [Fields] ?? []
            let all = try await api.discoverLiveActivityConfig().raw
            var seen = Set<Int64>()
            let entries = (promoted + featured).filter { row in
                guard let key = row.number("id") else { return true }
                return seen.insert(key).inserted
            }
            return ([:], entries + KakaRoomFields.rows(all, keys: ["rows"]))
        case .tips:
            var gifts: [Fields] = []
            if let tip = try await api.discoverLiveGiftTip(roomId: id).raw as? Fields, tip.flag("isOpen"),
               let gift = tip["gift"] as? Fields { gifts.append(gift) }
            if let whisper = try await api.discoverLiveLuckyWhisper(roomId: id).raw as? Fields,
               let gift = whisper["defaultGift"] as? Fields { gifts.append(gift) }
            if let tip = try? await api.giftGiftDelivery(), let key = tip.id, key > 0,
               let item = tip.raw as? Fields, !gifts.contains(where: { $0.number("id") == key }) {
                gifts.append(item)
            }
            return ([:], gifts)
        case .programs:
            var value = try await api.partyProgramList(roomId: id)
            guard value.featureAvailable == true else { note = "Programs are unavailable in this room."; return ([:], []) }
            if value.canManage == true {
                value = try await api.partyProgramList(roomId: id, mode: "manage")
                let people = try await api.partyProgramPerformers(roomId: id)
                performers = KakaRoomFields.rows(people.raw, keys: ["rows"]).map { MemberRow(data: $0) }
            }
            if value.enabled != true { note = "The program is paused." }
            if value.hasUnread == true, let version = value.creationVersion.flatMap(Int64.init) {
                _ = try? await api.partyProgramRead(roomId: id, seenCreationVersion: version)
            }
            payload = value.raw
            keys = ["programs"]
        case .partyGifts: payload = try await api.partyGiftQuickGiftList(roomId: id).raw
        case .roomTasks:
            payload = try await api.partyRoomGetUserTaskPopInfo(roomId: id).raw
            if let info = payload as? Fields, info.flag("top3Room") {
                let target = info.number("seatTime").map { "Mic time required · \($0)" }
                let reward = info.number("rewardDiamonds").map { "Reward · \($0) diamonds" }
                note = [target, reward].compactMap { $0 }.joined(separator: "\n")
            } else { note = "There’s no mic task in this room today." }
        case .lucky:
            let config = try await api.partyLuckyNumberGetConfig(roomId: id).raw as? Fields ?? [:]
            if page == 1 {
                luckyNumber = config.string("luckyNumber")
                range = Int(config.number("numberRangeCode") ?? 1)
            }
            let history = try await api.partyLuckyNumberHistory(roomId: id, pageNo: Int64(page), pageSize: 20)
            return (config, KakaRoomFields.rows(history.raw, keys: ["records"]))
        case .battle:
            let value = try await api.partyBattleState(roomId: id)
            guard value.roomId == nil || value.roomId == id else { throw OfferError.changed }
            let snapshot = value.raw as? Fields ?? [:]
            let match = snapshot.string("pkId")
            guard !match.isEmpty else {
                note = "No battle in progress."
                if manager {
                    let templates = try await api.partyBattleTemplates()
                    options = KakaRoomFields.rows(templates.raw, keys: ["rows"]).map { MemberRow(data: $0) }
                }
                return ([:], [])
            }
            func members(_ fields: Fields, _ key: String, _ role: String) -> [Fields] {
                KakaRoomFields.rows(fields[key] ?? [], keys: ["members"]).map { person in
                    var row = person
                    row["displayRole"] = role
                    return row
                }
            }
            note = battleScore(snapshot)
            if (snapshot.number("status") ?? 0) >= 3 {
                let result = try await api.partyBattleSettlement(pkId: match).raw as? Fields ?? [:]
                guard result.string("pkId") == match else { throw OfferError.changed }
                note = battleScore(result)
                note += result.flag("endedEarly") ? "\nEnded early" : "\nFinal score"
                var awards = members(result, "redTop3", "Red") + members(result, "blueTop3", "Blue")
                for (key, role) in [("giftSendMvp", "Top sender"), ("giftReceiveMvp", "Top receiver")] {
                    if var person = result[key] as? Fields, (person.number("uid") ?? 0) > 0 {
                        person["displayRole"] = role
                        awards.append(person)
                    }
                }
                return (snapshot, awards)
            }
            if let seconds = value.leftSec, seconds >= 0 { note += "\n\(seconds)s remaining at last refresh" }
            if manager {
                let queue = try await api.partyBattleApplications(roomId: id)
                if queue.pkId == match, queue.roomId == nil || queue.roomId == id {
                    options = KakaRoomFields.rows(queue.raw, keys: ["applications"]).map { MemberRow(data: $0) }
                }
            }
            var teams = members(snapshot, "redTeam", "Red") + members(snapshot, "blueTeam", "Blue")
            teams += members(snapshot, "neutral", "Unassigned")
            teams += members(snapshot, "redTop", "Red supporters") + members(snapshot, "blueTop", "Blue supporters")
            return (snapshot, teams)
        case .broadcast:
            guard let voice, voice.state(in: store)?.hasRoomIdentity == true, host != nil else { return ([:], []) }
            let config = try await api.partyBulletConfig()
            guard config.enabled == true else { return ([:], []) }
            note = "Choose who can see your message."
            return (config.raw as? Fields ?? [:], [])
        case .wheel:
            let config = try await api.partySuperWheelConfig()
            guard config.enabled == true else { return ([:], []) }
            fees = (config.entryFees ?? []).compactMap { KakaRemoteClient.userID($0).flatMap { Int(exactly: $0) } }
            payload = try await api.partySuperWheelState(roomId: id).raw
            if let value = payload as? Fields, !value.isEmpty {
                if let roomID = value.number("roomId"), roomID != id { throw OfferError.changed }
                note = "Prize pool · \(value.string("totalPool"))"
                if let round = value.number("currentRoundNo"), round > 0 { note += "\nRound \(round)" }
                if let winner = value.number("winnerId"), winner > 0, let amount = value.number("winnerAmount") {
                    let people = KakaRoomFields.rows(value, keys: ["participants"])
                    if winner == store.session?.userID { note += "\nYou won \(amount) diamonds" }
                    else if !store.blockedMemberIDs.contains(winner),
                            let name = people.first(where: { $0.number("userId") == winner })?.string("nickname"), !name.isEmpty {
                        note += "\n\(name) won \(amount) diamonds"
                    }
                }
            }
            keys = ["participants"]
        case .jackpot:
            let status = try await api.partyMegaJackpotRoomState(roomId: id)
            guard status.featureEnabled != false, let box = status.runningBoxId ?? ticketBox, box > 0 else { return ([:], []) }
            ticketBox = box
            let boxInfo = try await api.partyMegaJackpotDetail(boxId: box).raw as? Fields ?? [:]
            guard boxInfo.number("boxId") == box else { throw OfferError.changed }
            note = "Prize pool · \(boxInfo.string("currentPool"))"
            if boxInfo.number("boxState") == 4 {
                let result = try await api.partyMegaJackpotResult(boxId: box)
                guard result.boxId == box else { throw OfferError.changed }
                if result.settled == true {
                    if let amount = result.finalPool { note = "Final pool · \(amount) diamonds" }
                    if result.iWon == true { note += "\nYou won a prize." }
                } else { note += "\nResults pending" }
                return (boxInfo, KakaRoomFields.rows(result.raw, keys: ["winners"]))
            }
            return (boxInfo, boxInfo["prizePreview"] as? [Fields] ?? [])
        case .games:
            let details = try await api.partyRoomGameStatus(roomId: id)
            if let name = details.gameName, !name.isEmpty { note = name }
            else { note = "No game running in this room." }
            guard manager else { return (details.raw as? Fields ?? [:], []) }
            let games = try await api.partyRoomGameList(roomId: id)
            return (details.raw as? Fields ?? [:], KakaRoomFields.rows(games.raw, keys: ["rows"]))
        default: return try await rewards(api, page: page)
        }
        return (payload as? Fields ?? [:], KakaRoomFields.rows(payload, keys: keys))
    }

    private func battleScore(_ snapshot: Fields) -> String {
        let title = snapshot.string("templateName")
        let score = "Red \(snapshot.string("redScore"))  —  \(snapshot.string("blueScore")) Blue"
        return title.isEmpty ? score : "\(title)\n\(score)"
    }

    private func submit(_ label: String, emphasis: Bool = false, _ request: @escaping () throws -> KakaV2Request) -> some View {
        KakaStudioButton(title: label, emphasis: emphasis) {
            Task {
                guard !busy, KakaNativeRoomRuntime.shared.owns(visit) else { return }
                busy = true
                do {
                    let operation = try request()
                    try await validatePrice(operation)
                    guard KakaNativeRoomRuntime.shared.owns(visit) else { throw CancellationError() }
                    let result = try await store.request(operation)
                    // Batch receipts use a numeric success count, including zero on partial processing.
                    guard KakaNativeRoomRuntime.shared.owns(visit), result as? Bool != false,
                          operation.path == .giftBackpackSendBatch || (result as? Fields)?["success"] as? Bool != false
                    else { throw KakaAccountStore.Failure.rejected }
                    review = nil
                    if updateGame(operation.path, result as? Fields ?? [:]) {
                        busy = false
                        return
                    }
                    if operation.path == .partyBulletSend { bullet = "" }
                    clearEditor()
                    busy = false
                    await load()
                    if operation.path == .partyMegaJackpotRewardConfirm, let result = result as? Fields {
                        guard let box = try KakaRemoteClient.object(operation.body).number("boxId"),
                              result.number("boxId") == box, result.flag("settled") else {
                            detail = "Results pending. Check again shortly."
                            return
                        }
                        detail = (result["myPrizes"] as? [Fields] ?? []).map { prize in
                            let count = KakaRoomFields.text(prize, "rewardAmount", "rewardQuantity")
                            return [prize.string("prizeName"), count].filter { !$0.isEmpty }.joined(separator: " × ")
                        }.joined(separator: "\n")
                        if detail.isEmpty { detail = result.flag("iWon") ? "Prize details pending." : "No prizes this round." }
                    } else if operation.path == .partyLuckyNumberGenerate, let generated = result as? Fields {
                        note = "Your number · \(generated.string("generatedNumber"))"
                    } else if feedback.isEmpty { feedback = receipt(operation.path, result as? Fields ?? [:]) }
                } catch {
                    if review?.request.path == .gameLiveExit { exitFailed = true }
                    review = nil
                    feedback = error is OfferError ? "This offer changed. Refresh and review it again." : store.message(error)
                    busy = false
                }
            }
        }
    }

    @ViewBuilder private var luckyControls: some View {
        submit("Draw a number") { try .partyLuckyNumberGenerate(roomId: id) }
        if state.flag("canConfigure") {
            HStack {
                ForEach(1...3, id: \.self) { digits in
                    KakaStudioButton(title: ["0–9", "0–99", "0–999"][digits - 1], emphasis: range == digits) { range = digits }
                }
            }
            TextField("Lucky number", text: $luckyNumber).keyboardType(.numberPad)
                .padding(12).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            submit("Save number") { try .partyLuckyNumberSaveConfig(roomId: id, numberRangeCode: range, luckyNumber: luckyNumber) }
                .disabled(luckyNumber.isEmpty || luckyNumber.count > range || !luckyNumber.utf8.allSatisfy { (48...57).contains($0) })
        }
    }

    private func clearEditor() {
        requestID = UUID()
        programName = ""
        performer = nil
        editor = nil
        deleting = nil
    }

    @ViewBuilder private var programEditor: some View {
        if let revision = state.number("revision") {
            submit(state.flag("enabled") ? "Pause programs" : "Enable programs") {
                try .partyProgramSetEnabled(roomId: id, enabled: !state.flag("enabled"), expectedRoomRevision: revision, mode: "manage")
            }
        }
        if !performers.isEmpty {
            TextField("Program name", text: $programName)
                .padding(12).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                .onChange(of: programName) { _ in requestID = UUID() }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(performers.filter { !store.blockedMemberIDs.contains($0.data.number("userId") ?? 0) }) { person in
                        KakaStudioButton(title: person.data.string("nickname"), emphasis: performer == person.data.number("userId")) {
                            performer = person.data.number("userId")
                            requestID = UUID()
                        }.fixedSize()
                    }
                }
            }
            let name = programName.trimmingCharacters(in: .whitespacesAndNewlines)
            if let performer, !store.blockedMemberIDs.contains(performer), (1...30).contains(name.unicodeScalars.count) {
                if let editor, let program = editor.data.number("programId"), let version = editor.data.number("editVersion") {
                    submit("Save changes") {
                        try .partyProgramUpdate(roomId: id, programId: program, programName: name, performerId: performer,
                                                expectedEditVersion: version, mode: "manage")
                    }
                } else if editor == nil {
                    submit("Add program") {
                        try .partyProgramCreate(roomId: id, programName: name, performerId: performer,
                                                requestId: requestID.uuidString, mode: "manage")
                    }
                }
            }
            if editor != nil { KakaStudioButton(title: "Cancel edit") { clearEditor() } }
        }
    }

    @ViewBuilder private func programActions(_ item: MemberRow) -> some View {
        if let program = item.data.number("programId") {
            if item.data.flag("canWant") && !item.data.flag("hasWanted") {
                submit("I’m interested") { try .partyProgramWant(roomId: id, programId: program) }
            }
            if state.flag("canManage"), let version = item.data.number("editVersion") {
                HStack {
                    if !performers.isEmpty {
                        KakaStudioButton(title: "Edit") {
                            editor = item
                            performer = item.data.number("performerId")
                            programName = item.data.string("programName")
                        }
                    }
                    if deleting == program {
                        submit("Confirm removal") {
                            try .partyProgramDelete(roomId: id, programId: program, expectedEditVersion: version, mode: "manage")
                        }
                        KakaStudioButton(title: "Keep") { deleting = nil }
                    } else { KakaStudioButton(title: "Remove") { deleting = program } }
                }
            }
        }
    }
}

private extension KakaRoomActivity {
    func propose(_ title: String, buttonTitle: String? = nil, _ build: @escaping () throws -> KakaV2Request) -> some View {
        KakaStudioButton(title: buttonTitle ?? title) {
            do {
                feedback = ""
                review = Review(title: title, request: try build())
            } catch { feedback = store.message(error) }
        }
        .accessibilityLabel(title)
    }

    @ViewBuilder var controls: some View {
        switch tab {
        case .museum: museumControls
        case .rocket:
            if state.flag("active") { VavaRocketLevels(fields: state) }
        case .play: liveGameControls
        case .battle:
            if manager { battleControls }
        case .roomTasks:
            if state.flag("top3Room"), let poster = state.picture("img") {
                KakaNativeImage(asset: "line-mic.png", remote: poster)
                    .scaledToFit().clipShape(RoundedRectangle(cornerRadius: 14))
            }
        case .games:
            if state.string("status") == "RUNNING", state.flag("viewerGameEligible") {
                if KakaGameLaunch.canLaunch(state), let origins = state["allowedOrigins"] as? [String], !origins.isEmpty {
                    KakaStudioButton(title: "Open game", icon: "line-play.png", emphasis: true) {
                        Task { await enterGame() }
                    }
                } else { Text("This game isn’t available on this device.").foregroundStyle(KakaTheme.muted) }
            }
            if manager, state.string("status") == "RUNNING", let version = state.number("version") {
                propose("Close the current game") {
                    try .partyRoomGameClose(roomId: id, expectedVersion: version, operationId: UUID().uuidString)
                }
            }
        case .wheel: wheelControls
        case .jackpot: boxControls
        case .broadcast:
            if let voice, let target = voice.state(in: store), let host = room.host?.id, state.flag("enabled") {
                TextField("Write a shoutout", text: $bullet)
                    .padding(12).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                ForEach(1...3, id: \.self) { scope in
                    let key = ["room", "country", "global"][scope - 1]
                    let price = state.string(key + "Price")
                    let content = bullet.trimmingCharacters(in: .whitespacesAndNewlines)
                    if state.flag(key + "Enabled"), !price.isEmpty, let max = state.number(key + "MaxTextLength"), max > 0 {
                        let seconds = state.number(key + "ShowDurationSeconds") ?? state.number("showDurationSeconds")
                        let duration = seconds.map { " · \($0)s" } ?? ""
                        propose("\(key.capitalized) · \(price) diamonds\(duration) · \(content.utf16.count)/\(max)") {
                            guard voice.state(in: store)?.sameRoom(as: target) == true else {
                                throw KakaVoiceManagementContext.Failure.layoutChanged
                            }
                            return try .partyBulletSend(roomId: id, content: content, bulletScope: scope,
                                                        yxRoomId: target.messagingRoom, hostUserId: host)
                        }.disabled(content.isEmpty || content.utf16.count > max)
                    }
                }
            }
        default: EmptyView()
        }
    }

    @ViewBuilder private var museumControls: some View {
        let groups = KakaRoomFields.rows(state, keys: ["groups"]).filter { $0.number("groupId") != nil }
        let active = groups.firstIndex { $0.number("groupId") == museumGroupID }
        if !groups.isEmpty {
            let names = groups.enumerated().map { index, group in
                group.string("groupName").isEmpty ? "Group \(index + 1)" : group.string("groupName")
            }
            KakaSectionPicker(titles: ["All gifts"] + names, selected: active.map { $0 + 1 } ?? 0, compact: true) { selection in
                museumGroupID = groups.indices.contains(selection - 1) ? groups[selection - 1].number("groupId") : nil
            }
        }
        let counts = active.map { groups[$0] } ?? state
        if let lit = counts.number("litCount"), let total = counts.number("totalCount") {
            Text("\(lit) of \(total) lit").font(.headline.monospacedDigit())
        }
        KakaSectionPicker(titles: ["All", "Lit", "Not lit"], selected: museumFilter, compact: true) { museumFilter = $0 }
    }

    @ViewBuilder var battleControls: some View {
        let match = state.string("pkId")
        if match.isEmpty {
            ForEach(options) { option in
                let item = option.data
                if let template = item.number("id"), let duration = item.number("defaultDuration"),
                   (60...3600).contains(duration) {
                    propose("Start \(item.string("name")) · \(duration)s") {
                        try .partyBattleStart(roomId: id, templateId: template, durationSec: Int(duration))
                    }
                }
            }
        } else if state.number("status") == 1 || state.number("status") == 2 {
            if state.number("status") == 1 {
                propose("Finish team selection and start now") { try .partyBattleStartNow(pkId: match) }
            }
            ForEach(options) { row in
                if let application = row.data.number("applyId"), !store.blockedMemberIDs.contains(row.data.number("uid") ?? 0) {
                    let name = row.data.string("nickname")
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 8) {
                            Text(name.isEmpty ? "Battle request" : name).font(.headline)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            if let user = row.data.number("uid") {
                                VavaSafetyButton(userID: user, name: name, context: "Party battle request", roomID: id)
                            }
                        }
                        KakaRoomActionGroup {
                            propose("Accept \(name)", buttonTitle: "Accept") {
                                try .partyBattleApproveApply(pkId: match, applyId: application, approve: true)
                            }
                            propose("Decline \(name)", buttonTitle: "Decline") {
                                try .partyBattleApproveApply(pkId: match, applyId: application, approve: false)
                            }
                        }
                    }
                }
            }
            propose("End battle early") { try .partyBattleForceEnd(pkId: match) }
        }
    }

    func activeGame() async throws -> Fields {
        let snapshot = try await store.withAPI { try await $0.partyRoomGameStatus(roomId: id) }
        guard KakaNativeRoomRuntime.shared.owns(visit), snapshot.roomId == id,
              snapshot.status == "RUNNING", snapshot.viewerGameEligible == true,
              let fields = snapshot.raw as? Fields, !fields.string("sessionId").isEmpty,
              fields.string("sessionId") == state.string("sessionId"),
              fields.string("gameId") == state.string("gameId") else { throw OfferError.changed }
        return fields
    }

    func enterGame() async {
        guard !busy, tab == .games, let owner = store.session?.userID else { return }
        busy = true
        defer { busy = false }
        do {
            let row = try await activeGame()
            guard let origins = row["allowedOrigins"] as? [String], KakaGameLaunch.canLaunch(row) else {
                throw KakaAccountStore.Failure.unavailable
            }
            let url = try await KakaGameLaunch.gameURL(row, owner: owner, store: store)
            guard store.session?.userID == owner, KakaNativeRoomRuntime.shared.owns(visit),
                  GameSession.accepts(url, origins: origins) else { throw KakaAccountStore.Failure.unavailable }
            game = GameSession(title: row.string("gameName"), url: url, owner: owner, origins: origins)
        } catch {
            feedback = error is OfferError ? "The game changed. Refresh to see what’s playing." : store.message(error)
        }
    }

    func observeGame(_ session: GameSession) async {
        while !Task.isCancelled, game?.id == session.id {
            do {
                try await Task.sleep(nanoseconds: 15_000_000_000)
                let snapshot = try await activeGame()
                guard let origins = snapshot["allowedOrigins"] as? [String],
                      let current = session.origins, Set(current) == Set(origins) else { throw OfferError.changed }
            } catch {
                if !Task.isCancelled && game?.id == session.id { game = nil }
                return
            }
        }
    }

    @ViewBuilder func gameAction(_ game: Fields) -> some View {
        let identifier = game.string("gameId")
        if !identifier.isEmpty, !game.flag("running"), let version = state.number("version") {
            if state.string("status") == "OFF" {
                propose("Start \(game.string("gameName"))") {
                    try .partyRoomGameStart(roomId: id, expectedVersion: version, operationId: UUID().uuidString, gameId: identifier)
                }
            } else if state.string("status") == "RUNNING" {
                propose("Switch to \(game.string("gameName"))") {
                    try .partyRoomGameChange(roomId: id, expectedVersion: version, operationId: UUID().uuidString, gameId: identifier)
                }
            }
        }
    }

    @ViewBuilder var wheelControls: some View {
        let round = state.string("roundId")
        let phase = state.number("state") ?? 0
        let me = list.first { $0.data.number("userId") == store.session?.userID }
        if round.isEmpty || phase == 9 {
            ForEach(fees.filter { $0 > 0 }, id: \.self) { price in
                propose("Open round · \(price) diamonds entry") { try .partySuperWheelOpen(roomId: id, entryFee: price) }
            }
        } else if (1...3).contains(phase), me == nil, let price = state.number("entryFee"), price > 0 {
            propose("Join for \(price) diamonds") { try .partySuperWheelJoin(roundId: round) }
        } else if phase == 5, me?.data.number("status") == 1 {
            TextField("Diamonds", text: $wager).keyboardType(.numberPad)
                .padding(12).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            if let count = Int(wager), count > 0, count <= Int32.max {
                propose("Add \(count) diamonds") { try .partySuperWheelBet(roundId: round, amount: count) }
            }
        }
    }

    @ViewBuilder var boxControls: some View {
        if let box = ticketBox, state.number("boxId") == box {
            if let participants = state.number("participantCount") {
                Text("\(participants) participants").font(.headline)
            }
            if let tickets = state.number("myTickets") {
                let limit = state.number("maxTicketPerUser").map { " / \($0)" } ?? ""
                Text("My tickets · \(tickets)\(limit)").font(.subheadline.monospacedDigit())
            }
            if state.number("boxState") == 4 {
                submit("Check my rewards") { try .partyMegaJackpotRewardConfirm(boxId: box) }
            } else if state.number("boxState") == 1, let cost = state.number("ticketPrice"), cost > 0 {
                let values = state["ticketOptions"] as? [Any] ?? []
                let counts = values.compactMap { KakaRemoteClient.userID($0) }.filter {
                    $0 > 0 && $0 <= Int64.max / cost && allowsTickets($0, in: state)
                }
                ForEach(counts, id: \.self) { count in
                    propose("Tickets × \(count) · \(cost * count) diamonds") {
                        try .partyMegaJackpotBuyTicket(boxId: box, ticketCount: Int(count), requestId: requestID.uuidString)
                    }
                }
            }
        }
    }

    func allowsTickets(_ count: Int64, in fields: Fields) -> Bool {
        guard let limit = fields.number("maxTicketPerUser"), limit > 0 else { return true }
        let used = fields.number("myTickets") ?? 0
        return used >= 0 && used < limit && count <= limit - used
    }

    func leaveBox() {
        guard let box = ticketBox, let session = store.session?.token else { return }
        ticketBox = nil
        Task { _ = try? await KakaV2API(session: session).partyMegaJackpotLeave(boxId: box) }
    }
}

private extension KakaRoomActivity {
    func rewards(_ api: KakaV2API, page: Int) async throws -> (Fields, [Fields]) {
        let scene = room.kind == .voice ? "party" : "live"
        let payload: Any
        var keys = ["rows"]
        switch tab {
        case .play:
            guard let host = room.host?.id, host > 0 else { return ([:], []) }
            var data: Fields = [:]
            if let wheel = try? await api.gameWheelConfig(anchorId: host), wheel.enabled == 1,
               let price = wheel.price, price >= 0, let slots = wheel.rows, !slots.isEmpty {
                data["wheel"] = NSDecimalNumber(decimal: price)
                data["slots"] = slots.compactMap { $0.text }.joined(separator: " · ")
            }
            let games = try await api.gameLiveConfig()
            if let price = games.rows?.first(where: { $0.gameType == "ROCK_PAPER_SCISSORS" })?.price, price >= 0 {
                data["game"] = price
            }
            return (data, [])
        case .rocket:
            let panel = try await api.rocketState(roomId: id, roomType: scene)
            guard panel.roomId == nil || panel.roomId == id else { throw OfferError.changed }
            if let data = panel.raw as? Fields, data.flag("active") {
                note = "Level \(data.string("level")) · \(data.string("totalEnergy")) energy"
                if let mine = panel.selfFv { note += "\nMy energy · \(mine)" }
                if panel.maxedOut == true { note += "\nHighest level reached" }
                let boost = try? await api.rocketGiftPanel(roomType: scene, roomId: id)
                if let ratio = boost?.diamondToFvRatio ?? panel.diamondToFvRatio, ratio > 0 {
                    note += "\nEnergy per diamond · \(ratio)"
                }
            }
            let claims = try await api.rocketClaimList(roomId: id, roomType: scene)
            let items = KakaRoomFields.rows(claims.raw, keys: keys).filter {
                ($0.number("roomId") == nil || $0.number("roomId") == id) &&
                ($0.number("userId") == nil || $0.number("userId") == store.session?.userID)
            }
            let eligible = try? await api.rocketClaimEligibility(roomId: id, roomType: scene)
            if eligible?.eligible == true { note += "\nEligible for rewards" }
            let leaders = KakaRoomFields.rows(panel.raw, keys: ["top"])
            let ranking = leaders.isEmpty ? (eligible?.top3 ?? []).compactMap { $0.raw as? Fields } : leaders
            return (panel.raw as? Fields ?? [:], items + ranking)
        case .rewards:
            let info = try await api.luckySlotsActivityDetail(liveRoomId: id)
            guard info.actStatus == 1 else { return ([:], []) }
            let widget = try? await api.luckySlotsWidgetInfo(liveRoomId: id)
            note = info.actName ?? "Watch rewards"
            let current = widget?.activityId == info.activityId ? widget : nil
            if let draws = current?.remainDraws ?? info.userProgress?.totalRemainDraws { note += " · \(draws) draws left" }
            if let watched = current?.durationSeconds ?? info.userProgress?.durationSeconds, watched >= 0 {
                note += "\nWatched \(watched / 60)m \(watched % 60)s"
                if current?.hasMaxLadder == true { note += " · All stages unlocked" }
                else if let goal = current?.nextLadderTargetSeconds, goal > watched {
                    note += " · \(goal - watched)s to the next stage"
                }
            }
            let page = try? await api.configRuleConfig(belongAct: 7)
            var rules = page?.rows?.compactMap { $0.ruleContent }.joined(separator: "\n") ?? ""
            if rules.isEmpty {
                let localized = try? await api.partyRoomGetRulePageConfigByAct(belongAct: 7)
                rules = localized?.ruleContent ?? ""
            }
            return (["rules": rules], KakaRoomFields.rows(info.raw, keys: ["ladderList"]))
        case .history: payload = try await api.luckySlotsMyWinRecords(page: page, size: 20).raw
        case .leaderboard: payload = try await api.luckySlotsMarqueeRecords().raw
        case .boxes:
            payload = try await api.luckyBoxList().raw
            if let points = (payload as? Fields)?.number("currentPoints") { note = "\(points) points" }
            keys = ["boxList"]
        case .packets:
            payload = try await api.diamondGiftRoomCurrent(roomId: id).raw
            keys = ["activeList"]
        case .sendDrop:
            payload = try await api.diamondGiftTierConfig().raw
            keys = ["tiers"]
            if let fields = payload as? Fields, let minutes = fields.number("refundMinutes"), minutes > 0 {
                note = "Unclaimed diamonds return after \(minutes) min."
            }
        case .catalog: payload = try await api.discoverLiveGiftList().raw
        case .plans:
            guard let host = room.host?.id else { return ([:], []) }
            payload = try await api.guardianPanel(anchorId: host, source: "live_room").raw
            let levels = KakaRoomFields.rows(payload, keys: ["levels"])
            let counts = (payload as? Fields)?.number("guardianCount") ?? 0
            note = "\(counts) guardians"
            let chat = try? await api.guardianChatBubble(scene: scene, targetUserId: host)
            if let level = chat?.guardianLevel, level > 0 { note += " · Chat level \(level)" }
            let profile = try? await api.guardianAnchorData(anchorId: host)
            if profile?.hasExpiringGuardian == true { note += "\nYour membership expires soon." }
            return (payload as? Fields ?? [:], levels.map { level in
                var item = level
                item["levelName"] = (level["levelPrivilege"] as? Fields)?.string("levelName")
                return item
            })
        case .profile:
            guard let host = room.host?.id else { return ([:], []) }
            let profile = try await api.partyUserGet(userId: host)
            note = [profile.nickname, profile.levelName].compactMap { $0 }.joined(separator: " · ")
            let vehicle = try? await api.partyUserVehicleCard(targetUserId: host)
            if vehicle?.hasVehicle == true, let name = vehicle?.name { note += "\n\(name)" }
            var items: [Fields] = []
            for type in 1...3 {
                try Task.checkCancellation()
                let privileges = try await api.partyUserPrivilegeList(targetUserId: host, type: type)
                items += KakaRoomFields.rows(privileges.raw, keys: ["list"]).filter { $0.flag("isObtained") }
            }
            return ([:], items)
        case .bag:
            guard let host = room.host?.id, host != store.session?.userID else { return ([:], []) }
            if page == 1 {
                guard try await api.giftBackpackHasItems().hasItems == true else { return ([:], []) }
                let card = try await api.userPersonalCard(userId: host)
                guard card.userId == host, let account = card.yxAccid, !account.isEmpty else {
                    throw KakaAccountStore.Failure.unavailable
                }
                recipient = account
            }
            note = "To \(room.host?.name ?? room.title)"
            payload = try await api.giftBackpackList(scene: room.kind == .voice ? "PARTY_GIFT" : "LIVE_ROOM",
                                                    page: page, pageSize: 20).raw
        case .surprise:
            guard let host = room.host?.id else { return ([:], []) }
            let products: [Fields]
            if room.kind == .voice {
                let result = try await api.partyGiftGetPartyRoomGift(apiVersion: 2, roomId: id, showMysteryBox: true)
                let tabs = KakaRoomFields.rows(result.raw, keys: ["tabs"])
                let categories = tabs.isEmpty ? KakaRoomFields.rows(result.raw, keys: ["giftInfoDtoList"]) : tabs
                products = categories.flatMap { KakaRoomFields.rows($0, keys: ["gifts", "giftVoList"]) }
            } else {
                let result = try await api.giftListByWeight(anchorUserId: host)
                products = KakaRoomFields.rows(result.raw, keys: ["giftList", "rows"])
            }
            var known = Set<Int64>()
            let ids = products.filter { $0.number("vaild") != 0 }.compactMap { $0.number("mysteryBoxConfigId") }
                .filter { $0 > 0 && known.insert($0).inserted }
            var entries: [Fields] = []
            for config in ids {
                try Task.checkCancellation()
                let intro = try await api.mysteryBoxIntro(configId: config)
                if intro.configId == config, let item = intro.raw as? Fields { entries.append(item) }
            }
            return ([:], entries)
        default: return ([:], [])
        }
        return (payload as? Fields ?? [:], KakaRoomFields.rows(payload, keys: keys))
    }

    @ViewBuilder var batchControl: some View {
        if tab == .bag, !basket.isEmpty, !recipient.isEmpty, room.kind == .live {
            let gifts = basket.map { KakaV2Request.GiftItem(giftId: $0, num: 1) }
            propose("Send \(gifts.count) gifts to \(room.host?.name ?? room.title)") {
                try .giftBackpackSendBatch(items: gifts, yxAccidList: [recipient], scene: "LIVE", liveRoomId: id)
            }
        }
        if tab == .plans, let host = room.host?.id,
           let current = state["myGuardianStatus"] as? Fields, (current.number("currentActiveLevel") ?? 0) > 0 {
            HStack {
                submit("Show badge") { try .guardianDisplay(anchorId: host, displayFlag: 1) }
                submit("Hide badge") { try .guardianDisplay(anchorId: host, displayFlag: 0) }
            }
        }
    }

    @ViewBuilder func rewardAction(_ row: Fields) -> some View {
        switch tab {
        case .museum, .partyGifts, .catalog, .tips:
            let gift = tab == .museum ? row.number("giftId") : (row.number("giftId") ?? row.number("id"))
            if let gift, gift > 0, row.number("vaild") != 0, (row.number("mysteryBoxConfigId") ?? 0) == 0 {
                KakaStudioButton(title: "View in gifts", icon: "line-gift.png") {
                    giftChoice = GiftChoice(id: gift)
                }
            }
        case .rocket:
            if let claim = row.number("id"), row.number("claimStatus") == 0 {
                submit("Claim reward") { try .rocketClaim(claimId: claim) }
            }
        case .boxes:
            if row.number("status") == 1, let box = row.number("boxId") {
                submit("Open box") { try .luckyBoxClaim(boxId: box) }
            }
        case .rewards:
            let prizes = KakaRoomFields.rows(row, keys: ["prizeList"])
            if !prizes.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(prizes.indices, id: \.self) { index in
                            let prize = prizes[index]
                            VStack(spacing: 4) {
                                KakaNativeImage(asset: "line-gift.png", remote: prize.picture("prizeIcon"))
                                    .scaledToFit().frame(width: 40, height: 40)
                                Text("× \(prize.string("prizeQuantity"))").font(.footnote.bold())
                                if let hours = prize.number("prizeValidityHours"), hours > 0 { Text("\(hours)h").font(.caption) }
                            }.accessibilityElement(children: .combine)
                        }
                    }
                }
            }
            if row.flag("unlocked"), let seq = row.number("sortOrder"), (row.number("remainDraws") ?? 0) > 0 {
                submit("Use one draw") { try .luckySlotsDraw(ladderSeq: Int(seq), drawCount: 1, liveRoomId: id) }
            }
        case .packets:
            if let gift = row.number("id") {
                if row.number("state") == 2 && !row.flag("userClaimed") {
                    submit("Claim") { try .diamondGiftClaim(giftId: gift) }
                }
                KakaStudioButton(title: "View recipients") { Task { await showDetails(gift) } }
            }
        case .sendDrop:
            if let tier = row.number("id"), let price = row.number("totalDiamonds"), price > 0 {
                let counts = (row["giftCountOptions"] as? [Any] ?? []).compactMap { KakaRemoteClient.userID($0) }
                ForEach(counts.filter { $0 > 0 }, id: \.self) { count in
                    propose("Share \(price) diamonds · \(count) people") {
                        try .diamondGiftSend(roomId: id, tierId: tier, giftCount: Int(count))
                    }
                }
            }
        case .plans:
            if let host = room.host?.id, let code = row.number("levelCode") {
                KakaStudioButton(title: "View benefits") { Task { await showDetails(code) } }
                let prices = row["prices"] as? [Fields] ?? []
                ForEach(prices.indices, id: \.self) { i in
                    if let days = prices[i].number("durationDays"), let price = prices[i].number("diamondPrice") {
                        propose("\(row.string("levelName")) · \(days) days for \(price) diamonds") {
                            try .guardianPurchase(anchorId: host, levelCode: Int(code), durationDays: Int(days))
                        }
                    }
                }
            }
        case .surprise:
            if let config = row.number("configId"), let price = row.number("boxPrice"), price >= 0 {
                let prizes = KakaRoomFields.rows(row, keys: ["poolItems"]).map { $0.string("giftName") }
                Text(prizes.joined(separator: " · ")).font(.footnote)
                if let jackpot = row["jackpotReward"] as? Fields, !jackpot.string("giftName").isEmpty {
                    Text("Jackpot · \(jackpot.string("giftName"))").font(.subheadline.bold())
                }
                if let draws = row.number("drawCount") { Text("My draws · \(draws)").font(.subheadline) }
                propose("Open \(row.string("boxName")) · \(price) diamonds") {
                    let batch = requestID.uuidString
                    if room.kind == .voice {
                        return try .mysteryBoxPartyDraw(configId: config, count: 1, batchId: batch, roomId: id)
                    }
                    return try .mysteryBoxDraw(configId: config, count: 1, batchId: batch, roomId: id)
                }
            }
        case .bag:
            if let gift = row.number("giftId"), row.flag("sendable"), !recipient.isEmpty,
               (row.number("quantity") ?? 0) > 0 {
                propose("Send \(row.string("giftName")) to \(room.host?.name ?? room.title)") {
                    if room.kind == .voice {
                        return try .partyGiftSendGiftFromBackpack(giftId: Int(gift), num: 1, yxAccidList: [recipient], roomId: id)
                    }
                    return try .giftBackpackSend(yxAccidList: [recipient], giftId: Int(gift), num: 1, scene: "LIVE", liveRoomId: id)
                }
                if room.kind == .live {
                    let picked = basket.contains(Int(gift))
                    KakaStudioButton(title: picked ? "Remove from selection" : "Select", emphasis: picked) {
                        if picked { basket.removeAll { $0 == Int(gift) } }
                        else if basket.count < 20 { basket.append(Int(gift)) }
                    }.disabled(!picked && basket.count >= 20)
                }
            }
        default: EmptyView()
        }
    }

    func showDetails(_ item: Int64) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            dropWinners = []
            detail = try await store.withAPI { api in
                if tab == .plans {
                    let benefits = try await api.guardianLevelPrivilege(levelCode: Int(item))
                    let labels = KakaRoomFields.rows(benefits.raw, keys: ["rewards"]).map { $0.string("name") }
                    return ([benefits.levelName ?? "Benefits"] + labels).joined(separator: " · ")
                }
                let drop = try await api.diamondGiftDetail(giftId: item)
                guard drop.id == item, drop.roomId == id else { throw OfferError.changed }
                let winners = try await api.diamondGiftWinners(giftId: item)
                dropWinners = KakaRoomFields.rows(winners.raw, keys: ["rows"]).map { MemberRow(data: $0) }
            var status = "\(drop.claimedCount ?? 0) of \(drop.giftCount ?? 0) claimed"
            if let diamonds = drop.claimedDiamonds { status += " · \(diamonds) diamonds" }
            if drop.userClaimed == true, let amount = drop.userDiamonds { status += "\nYou received \(amount) diamonds." }
            return status
            }
        } catch { feedback = store.message(error) }
    }
}

private extension KakaRoomActivity {
    enum OfferError: Error { case changed }

    func validatePrice(_ request: KakaV2Request) async throws {
        let body = try KakaRemoteClient.object(request.body)
        let valid: Bool = try await store.withAPI { api in
            switch request.path {
            case .gameWheelRotate:
                guard let host = room.host?.id, let shown = state["wheel"] as? NSDecimalNumber else { return false }
                let wheel = try await api.gameWheelConfig(anchorId: host)
                return wheel.enabled == 1 && wheel.price == shown.decimalValue && !(wheel.rows ?? []).isEmpty
            case .gameLiveOrderCreate:
                guard currentOrder == nil, let price = state.number("game") else { return false }
                let latest = try await api.gameLiveConfig()
                return latest.rows?.first(where: { $0.gameType == "ROCK_PAPER_SCISSORS" })?.price == price
            case .partyBulletSend:
                guard let scope = body.number("bulletScope"), (1...3).contains(scope), let voice,
                      voice.state(in: store)?.messagingRoom == body.string("yxRoomId") else { return false }
                let key = ["room", "country", "global"][Int(scope - 1)]
                let latest = try await api.partyBulletConfig().raw as? Fields ?? [:]
                let content = body.string("content")
                guard !content.isEmpty, let maxLength = latest.number(key + "MaxTextLength"),
                      content.utf16.count <= maxLength, room.host?.id == body.number("hostUserId") else { return false }
                return latest.flag("enabled") && latest.flag(key + "Enabled") &&
                    latest.string(key + "Price") == state.string(key + "Price")
            case .partyMegaJackpotBuyTicket:
                guard let box = body.number("boxId"), box == ticketBox, let count = body.number("ticketCount"), count > 0 else { return false }
                let current = try await api.partyMegaJackpotRoomState(roomId: id)
                guard current.featureEnabled != false, current.runningBoxId == box else { return false }
                let latest = try await api.partyMegaJackpotDetail(boxId: box).raw as? Fields ?? [:]
                let counts = (latest["ticketOptions"] as? [Any] ?? []).compactMap { KakaRemoteClient.userID($0) }
                return latest.number("boxId") == box && latest.number("boxState") == 1 &&
                    latest.number("ticketPrice") == state.number("ticketPrice") && counts.contains(count) && allowsTickets(count, in: latest)
            case .diamondGiftSend:
                let latest = try await api.diamondGiftTierConfig()
                let tier = body.number("tierId")
                let updated = KakaRoomFields.rows(latest.raw, keys: ["tiers"]).first { $0.number("id") == tier }
                let old = list.first { $0.data.number("id") == tier }?.data
                guard let updated, let old, let count = body.number("giftCount") else { return false }
                let counts = (updated["giftCountOptions"] as? [Any] ?? []).compactMap { KakaRemoteClient.userID($0) }
                return updated.number("totalDiamonds") == old.number("totalDiamonds") && counts.contains(count)
            case .guardianPurchase:
                guard let host = room.host?.id, host == body.number("anchorId") else { return false }
                let fresh = try await api.guardianPanel(anchorId: host, source: "live_room")
                func price(_ contents: Fields) -> Int64? {
                    let levels = contents["levels"] as? [Fields] ?? []
                    let tier = levels.first { $0.number("levelCode") == body.number("levelCode") }
                    let slots = tier?["prices"] as? [Fields] ?? []
                    return slots.first { $0.number("durationDays") == body.number("durationDays") }?.number("diamondPrice")
                }
                guard let current = fresh.raw as? Fields, let shown = price(state) else { return false }
                return price(current) == shown
            case .mysteryBoxDraw, .mysteryBoxPartyDraw:
                guard let config = body.number("configId"), let shown = list.first(where: {
                    $0.data.number("configId") == config
                })?.data.number("boxPrice") else { return false }
                let latest = try await api.mysteryBoxIntro(configId: config)
                return latest.configId == config && latest.boxPrice == shown
            case .partySuperWheelOpen:
                let config = try await api.partySuperWheelConfig()
                guard config.enabled == true, let fee = body.number("entryFee"), fee > 0,
                      (config.entryFees ?? []).contains(where: { KakaRemoteClient.userID($0) == fee }) else { return false }
                let round = try await api.partySuperWheelState(roomId: id)
                return (round.roomId == nil || round.roomId == id) && (round.roundId?.isEmpty != false || round.state == 9)
            case .partySuperWheelJoin, .partySuperWheelBet:
                let round = try await api.partySuperWheelState(roomId: id)
                guard round.roundId == body.string("roundId"), round.roomId == nil || round.roomId == id,
                      let viewer = store.session?.userID, let people = round.participants else { return false }
                let me = people.first { $0.userId == viewer }
                if request.path == .partySuperWheelJoin {
                    return me == nil && (1...3).contains(round.state ?? 0) && round.entryFee == state.number("entryFee")
                }
                return round.state == 5 && me?.status == 1 && round.currentRoundNo == state.number("currentRoundNo")
            case .giftBackpackSend, .giftBackpackSendBatch, .partyGiftSendGiftFromBackpack:
                guard let host = room.host?.id, !recipient.isEmpty else { return false }
                let active = try await api.userPersonalCard(userId: host)
                return active.userId == host && active.yxAccid == recipient
            default: return true
            }
        }
        if !valid { throw OfferError.changed }
    }

    func receipt(_ action: KakaV2Path, _ result: Fields) -> String {
        switch action {
        case .diamondGiftClaim: return "Diamonds received · \(result.string("diamonds"))"
        case .giftBackpackSend, .partyGiftSendGiftFromBackpack:
            if action == .giftBackpackSend && !result.flag("success") { return "Gift wasn’t sent." }
            guard let remaining = result.number("remainingQuantity") else { return "Check your gift bag for the latest balance." }
            return "Gift sent · \(remaining) left in your bag"
        case .giftBackpackSendBatch:
            let failures = KakaRoomFields.rows(result, keys: ["items"]).filter { !$0.flag("success") }
            let reasons = failures.map { $0.string("message") }.filter { !$0.isEmpty }
            let title = "Sent \(result.string("success")) of \(result.string("total")) gifts"
            return ([title] + reasons).joined(separator: "\n")
        case .partyMegaJackpotBuyTicket:
            if let total = result.number("totalDiamonds"), let count = result.number("myTickets") {
                return "\(total) diamonds · \(count) tickets held"
            }
            return "Check your tickets in the jackpot."
        case .rocketClaim:
            var rewards: [String] = []
            if let amount = result.number("diamond"), amount > 0 { rewards.append("\(amount) diamonds") }
            let name = result.string("itemNameEn")
            if !name.isEmpty { rewards.append(name + (result.number("itemQuantity").map { " × \($0)" } ?? "")) }
            return rewards.isEmpty ? "Check the reward list for your claim." : rewards.joined(separator: " · ")
        case .mysteryBoxDraw, .mysteryBoxPartyDraw, .luckySlotsDraw:
            let rows = KakaRoomFields.rows(result, keys: ["rewards", "prizeResults"])
            return rows.map { item in
                if let quantity = item.number("prizeQuantity") { return "Reward × \(quantity)" }
                return item.flag("isJackpot") ? "Jackpot · \(item.string("giftName"))" : item.string("giftName")
            }.joined(separator: " · ")
        default: return "Saved"
        }
    }
}

private extension KakaRoomActivity {
    @ViewBuilder var liveGameControls: some View {
        if let order = currentOrder {
            Text("Round \(round) · Best of three").font(.headline)
            ForEach(["ROCK", "PAPER", "SCISSORS"], id: \.self) { move in
                submit(move.capitalized) {
                    try .gameLivePlay(orderId: order, smallRoundNo: round, userMove: move)
                }
            }
            propose("End game and settle completed rounds") { try .gameLiveExit(orderId: order) }
            if exitFailed {
                Text("Settlement couldn’t be confirmed. You can retry or leave this game.").font(.footnote)
                KakaStudioButton(title: "Leave without confirmation") {
                    currentOrder = nil
                    exitFailed = false
                }
            }
        } else if let host = room.host?.id {
            if let price = state.number("game") {
                Text("Rock, paper, scissors").font(.headline)
                Text("Best of three. Draws replay the same round.").font(.subheadline)
                propose("Play for \(price) diamonds") {
                    try .gameLiveOrderCreate(gameType: "ROCK_PAPER_SCISSORS", anchorId: host, roomId: id)
                }
            }
            if let price = state["wheel"] as? NSDecimalNumber {
                Text("Spin the wheel").font(.headline)
                Text(state.string("slots")).font(.subheadline)
                propose("Spin for \(price.stringValue) diamonds") { try .gameWheelRotate(anchorId: host) }
            }
        }
    }

    func updateGame(_ action: KakaV2Path, _ result: Fields) -> Bool {
        switch action {
        case .gameLiveOrderCreate:
            guard let order = result.number("orderId"), order > 0 else {
                feedback = "Order not confirmed. Check your balance before trying again."
                return true
            }
            currentOrder = order
            round = 1
            feedback = ""
            exitFailed = false
        case .gameLivePlay:
            guard result.number("smallRoundNo") == Int64(round),
                  let finished = result["orderFinished"] as? Bool,
                  ["DRAW", "ANCHOR_WIN", "USER_WIN"].contains(result.string("playResult")) else {
                feedback = "Round not confirmed. End the game to settle."
                return true
            }
            let outcome = finished ? result.string("finalResult") : result.string("playResult")
            let label = outcome == "USER_WIN" ? "You won" : outcome == "ANCHOR_WIN" ? "Host won" : outcome.capitalized
            feedback = "Host played \(result.string("anchorMove").lowercased()) · \(label)"
            if finished { currentOrder = nil }
            else if result.string("playResult") != "DRAW" { round += 1 }
        case .gameLiveExit:
            exitFailed = !result.flag("exited")
            if !exitFailed { currentOrder = nil }
            feedback = exitFailed ? "" : "Game ended"
        case .gameWheelRotate:
            feedback = result.string("text")
            if feedback.isEmpty { feedback = "Spin complete" }
        default: return false
        }
        return true
    }

    var sponsorLookup: some View {
        let key = sponsorID.trimmingCharacters(in: .whitespacesAndNewlines)
        let valid = (1...64).contains(key.utf8.count) && key.utf8.allSatisfy {
            (65...90).contains($0) || (97...122).contains($0) || (48...57).contains($0) || $0 == 45 || $0 == 95
        }
        return VStack(alignment: .leading) {
            TextField("Sponsorship reference", text: $sponsorID)
                .textInputAutocapitalization(.never).disableAutocorrection(true)
                .padding(12).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            KakaStudioButton(title: "Check sponsorship") {
                Task {
                    guard !busy, KakaNativeRoomRuntime.shared.owns(visit) else { return }
                    busy = true
                    defer { busy = false }
                    do {
                        let info = try await store.withAPI {
                            try await $0.partyProgramSponsorStatus(roomId: id, requestId: key)
                        }
                        let cost = info.chargedDiamonds.map { "\($0) diamonds" }
                        feedback = [info.status, info.sendGiftNo, cost].compactMap { $0 }.joined(separator: " · ")
                        if feedback.isEmpty { feedback = "No sponsorship found." }
                    } catch { feedback = store.message(error) }
                }
            }.disabled(!valid)
        }
    }
}
