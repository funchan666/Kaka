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
    @State private var detail = ""
    @State private var dropWinners: [MemberRow] = []
    @State private var basket: [Int] = []
    @State private var recipient = ""
    @State private var bullet = ""
    @State private var sponsorID = ""

    private struct Review {
        let id = UUID()
        let title: String
        let request: KakaV2Request
    }


    private enum Tab: String, Identifiable {
        case contributions = "Supporters", gifts = "Recent gifts", wishes = "Wishes", received = "Weekly stars"
        case guardians = "Guardians", duel = "PK", activities = "Events", museum = "Museum", tips = "Featured gifts"
        case programs = "Programs", battle = "Battle"
        case broadcast = "Shoutout", partyGifts = "Quick gifts", roomTasks = "Room tasks"
        case rocket = "Rocket"
        case boxes = "Reward boxes", packets = "Diamond drops", sendDrop = "Send a drop", plans = "Guardian plans"
        case bag = "Gift bag", profile = "Host", catalog = "Gift catalog"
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
            if KakaServiceBridge.supports(.partyProgramList) { party.insert(.programs, at: 0) }
            return [
                Grouping("Party", party),
                Grouping("Gifts", [.partyGifts, .bag, .rocket]),
            ]
        }
        return [
            Grouping("Live", [.contributions, .duel, .wishes, .received, .activities]),
            Grouping("Gifts", [.gifts, .tips, .bag, .catalog, .museum]),
            Grouping("Guardians", [.guardians, .plans]),
            Grouping("Rewards", [.rocket, .boxes, .packets, .sendDrop]),
        ]
    }

    private var tab: Tab { selection ?? groups[0].tabs[0] }
    private var groupIndex: Int { groups.firstIndex(where: { $0.tabs.contains(tab) }) ?? 0 }
    private var id: Int64 { room.serverID }
    private struct GiftChoice: Identifiable { let id: Int64 }
    @State private var giftChoice: GiftChoice?
    @State private var museumGroupID: Int64?
    @State private var museumFilter = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private func select(_ option: Tab) {
        guard tab != option, !busy, review == nil else { return }
        selection = option
        state = [:]
        list = []
        options = []
        note = ""
        detail = ""
        feedback = ""
        more = false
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
        }.disabled(busy || review != nil)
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
        case .packets: return row.number("senderId")
        case .rocket: return row["claimStatus"] == nil ? row.number("userId") : nil
        case .contributions, .gifts, .received, .duel, .guardians, .wishes:
            return row.number("userId")
        default: return nil
        }
    }

    private var panel: some View {
        let visible = list.filter { item in
            guard !store.blockedMemberIDs.contains(participantID(item.data) ?? 0) else { return false }
            if [Tab.museum, .partyGifts, .catalog, .tips, .bag].contains(tab),
               KakaLiveGifts.isRandomReward(item.data) { return false }
            guard tab == .museum else { return true }
            if let museumGroupID, item.data.number("displayGroup") != museumGroupID { return false }
            if museumGroupID == nil, item.data.flag("duplicateGift") { return false }
            return museumFilter == 0 || item.data.flag("lit") == (museumFilter == 1)
        }
        return KakaRoomSheet(title: room.title, locked: busy,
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
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 14))
                    }
                }
                if !busy && visible.isEmpty && options.isEmpty && (note.isEmpty || tab == .museum) &&
                    feedback.isEmpty && detail.isEmpty &&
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
        .interactiveDismissDisabled(busy || review != nil)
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
        case .contributions, .guardians, .received: return "line-ranks.png"
        case .bag, .tips, .catalog, .gifts, .partyGifts, .museum: return "line-gift.png"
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
        case .packets: return "No active diamond drops."
        case .guardians: return "This host has no guardians yet."
        case .museum: return "No gifts match this selection."
        default: return "No \(tab.rawValue.lowercased()) available right now."
        }
    }

    private func display(_ row: Fields) -> some View {
        let art = KakaRoomFields.text(row, "avatar", "icon", "performerAvatar", "giftImg", "giftSmallImg", "coverUrl", "liveIcon")
        let primaryTitle = KakaRoomFields.text(row, "programName", "nickname", "giftName", "name", "liveName", "guideText", "activityType")
        let secondaryTitle = KakaRoomFields.text(row, "itemNameEn", "tierName", "levelName", "boxName", "senderName")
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
        case .boxes: subtitle = "\(row.string("needPoint")) points"
        case .packets: subtitle = "\(row.string("claimedCount")) of \(row.string("giftCount")) claimed"
        case .sendDrop: subtitle = "\(row.string("totalDiamonds")) diamonds"
        case .catalog: subtitle = "\(row.string("price")) diamonds"
        case .activities:
            if let days = row.number("remainDays"), days > 0 { subtitle = "\(days) days left" }
            else if let end = row.number("endTime"), end > 0 { subtitle = "Ends \(row.dateLabel("endTime"))" }
            else { subtitle = "" }
        case .roomTasks, .broadcast, .plans: subtitle = ""
        }
        return HStack(spacing: 12) {
            if let rank = row.number("rank"), rank > 0 {
                Text(String(rank)).font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(rank <= 3 ? KakaTheme.accent : KakaTheme.muted)
                    .frame(minWidth: 22)
                    .accessibilityLabel("Rank \(rank)")
            }
            if let url = KakaRoomFields.url(art.isEmpty ? KakaRoomFields.text(row, "itemIconUrl", "tierIcon", "giftIcon", "senderAvatar", "prizeIcon", "img", "unlockBoxIcon") : art) {
                if [Tab.contributions, .received, .guardians, .duel, .wishes, .battle].contains(tab) {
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
        basket = []
        if !next { recipient = "" }
        let targetPage = next ? page + 1 : 1
        do {
            if tab == .battle, let voice, let user = store.session?.userID {
                let role = try? await voice.roomRole(for: user, in: store)
                manager = role?.canManage == true && voice.state(in: store) != nil
            }
            let snapshot = try await store.withAPI { api in try await fetch(api, page: targetPage) }
            guard KakaNativeRoomRuntime.shared.owns(visit), !Task.isCancelled else { return }
            state = snapshot.0
            let rows = snapshot.1
            list.append(contentsOf: rows.map { MemberRow(data: $0) })
            page = targetPage
            more = [Tab.guardians, .gifts, .bag].contains(tab) && rows.count == 20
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
                    guard KakaNativeRoomRuntime.shared.owns(visit), result as? Bool != false,
                          operation.path == .giftBackpackSendBatch || (result as? Fields)?["success"] as? Bool != false
                    else { throw KakaAccountStore.Failure.rejected }
                    review = nil
                    if operation.path == .partyBulletSend { bullet = "" }
                    clearEditor()
                    busy = false
                    await load()
                    if feedback.isEmpty { feedback = receipt(operation.path, result as? Fields ?? [:]) }
                } catch {
                    review = nil
                    feedback = error is OfferError ? "This offer changed. Refresh and review it again." : store.message(error)
                    busy = false
                }
            }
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
        case .battle:
            if manager { battleControls }
        case .roomTasks:
            if state.flag("top3Room"), let poster = state.picture("img") {
                KakaNativeImage(asset: "line-mic.png", remote: poster)
                    .scaledToFit().clipShape(RoundedRectangle(cornerRadius: 14))
            }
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
}

private extension KakaRoomActivity {
    func rewards(_ api: KakaV2API, page: Int) async throws -> (Fields, [Fields]) {
        let scene = room.kind == .voice ? "party" : "live"
        let payload: Any
        var keys = ["rows"]
        switch tab {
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
            if let gift, gift > 0, row.number("vaild") != 0, !KakaLiveGifts.isRandomReward(row) {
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
        case .bag:
            if let gift = row.number("giftId"), row.flag("sendable"), !KakaLiveGifts.isRandomReward(row), !recipient.isEmpty,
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
        case .rocketClaim:
            var rewards: [String] = []
            if let amount = result.number("diamond"), amount > 0 { rewards.append("\(amount) diamonds") }
            let name = result.string("itemNameEn")
            if !name.isEmpty { rewards.append(name + (result.number("itemQuantity").map { " × \($0)" } ?? "")) }
            return rewards.isEmpty ? "Check the reward list for your claim." : rewards.joined(separator: " · ")
        default: return "Saved"
        }
    }
}

private extension KakaRoomActivity {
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
