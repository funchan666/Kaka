import SwiftUI

struct KakaStudioWalletView: View {
    struct Recommendation {
        let id: String
        let diamonds: Int64
    }

    var recommendation: Recommendation? = nil

    private struct Pack: Identifiable {
        let id: String
        let diamonds: Int64
        let bonus: Int64
        let firstBonus: Int64
        let price: String
        let available: Bool
        let common: Bool
        let recommended: Bool

        init?(_ raw: [String: Any]) {
            guard let id = raw["id"] as? String, !id.isEmpty,
                  let quantity = raw["diamonds"] as? String, let amount = Int64(quantity), amount > 0,
                  let price = raw["price"] as? String else { return nil }
            self.id = id
            diamonds = amount
            bonus = Int64(raw["bonus"] as? String ?? "") ?? 0
            firstBonus = Int64(raw["firstBonus"] as? String ?? "") ?? 0
            self.price = price
            available = raw["available"] as? Bool == true && !price.isEmpty
            common = raw["common"] as? Bool == true
            recommended = raw["recommended"] as? Bool == true
        }

        var perks: [String] {
            var lines: [String] = []
            if bonus > 0 { lines.append("+\(bonus.formatted()) bonus") }
            if firstBonus > 0 { lines.append("+\(firstBonus.formatted()) first purchase") }
            return lines
        }

        func badge(for recommendation: Recommendation?) -> String? {
            guard available else { return nil }
            if recommendation?.id == id && recommendation?.diamonds == diamonds { return "Suggested for posting" }
            if common { return "Your usual pack" }
            return recommended ? "Recommended" : nil
        }
    }

    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismiss
    @State private var section = 0
    @State private var destination: MemberSection?
    @State private var rewardDeadline: Date?
    @State private var previewVIP = false
    @State private var balance: String?
    @State private var walletError = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var chosenID: String?
    @State private var packs: [Pack] = []
    @State private var packStatus = "Loading recharge packs…"
    @State private var level = ""
    @State private var offerUntil: Date?
    @State private var triggeredOffer = false
    @State private var reward = ""
    @State private var schedule: KakaMemberFields = [:]
    @State private var canClaim = false
    @State private var state = ""
    @State private var status = ""
    @State private var updating = false
    @State private var actionInProgress = false
    @State private var pollRevision = 0

    private static let displayStatus = [
        "apple": "Continue in the App Store purchase sheet.",
        "deferred": "Waiting for Apple approval.",
        "verifying": "Verifying your purchase…",
        "pending": "Your purchase is waiting for confirmation.",
        "complete": "Purchase confirmed.",
        "failed": "The App Store could not complete the request.",
        "cancelled": "Cancelled.",
        "restoring": "Checking for purchases with Apple…",
        "restored": "Restore check finished.",
        "wrongAccount": "Sign in to the account that started this purchase to finish it.",
    ]

    private var awaitingApple: Bool { ["apple", "verifying", "restoring"].contains(state) }
    private var awaitingUpdate: Bool { awaitingApple || state == "pending" }
    private var disabled: Bool { actionInProgress || updating }

    var body: some View {
        VavaSheetFrame(scrolls: false, maxWidth: 570, spacing: 0) {
            HStack(spacing: 12) {
                KakaBackButton { dismiss() }.disabled(actionInProgress)
                Text("Wallet").font(.system(.title2, design: .rounded).bold()).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Button { destination = .balance } label: {
                    Text("History").font(.subheadline.bold()).foregroundStyle(KakaTheme.accent)
                        .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(KakaPressStyle())
                .disabled(actionInProgress)
                .accessibilityLabel("Diamond history")
            }
            .padding(.horizontal, 18).padding(.vertical, 6)
            .frame(maxWidth: 570)
        } content: {
            GeometryReader { bounds in
                let pin = bounds.size.height > 390 && typeSize < .xxLarge
                VStack(spacing: 0) {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 14) {
                            walletBalance
                            if !walletError.isEmpty {
                                Text(walletError).font(.subheadline).foregroundStyle(KakaTheme.liveAccent)
                            }
                            KakaSectionPicker(titles: ["Diamonds", "Daily rewards"], selected: section) { section = $0 }
                            if section == 0 { catalog(width: bounds.size.width) } else { dailyRewards }
                            if !pin { purchaseFooter }
                        }
                        .padding(.vertical, 6)
                    }
                    if pin { purchaseFooter }
                }
            }
        }
        .interactiveDismissDisabled(actionInProgress)
        .fullScreenCover(item: $destination) { target in MemberList(section: target) }
        .task { await refresh() }
        .task(id: pollRevision) { await poll() }
        .task(id: rewardDeadline) {
            guard let deadline = rewardDeadline else { return }
            do { try await Task.sleep(nanoseconds: UInt64(max(1, deadline.timeIntervalSinceNow + 1) * 1e9)) }
            catch { return }
            if scenePhase == .active && !disabled { await reloadRewards() }
        }
        .task(id: canShowOffer) {
            if canShowOffer { await observeOffer() }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active, !disabled {
                if awaitingUpdate { pollRevision += 1 }
                else { Task {
                    await reloadBalance()
                    if let rewardDeadline, rewardDeadline <= Date() { await reloadRewards() }
                } }
            } else if phase != .active {
                pollRevision += 1
            }
        }
    }

    @ViewBuilder private func catalog(width: CGFloat) -> some View {
        if let offerUntil {
            TimelineView(.periodic(from: Date(), by: 1)) { tick in
                let left = Int(offerUntil.timeIntervalSince(tick.date).rounded(.up))
                if left > 0 {
                    Text("Limited offer · \(left / 60):\(String(format: "%02d", left % 60)) left")
                        .font(.subheadline.bold()).monospacedDigit().foregroundStyle(KakaTheme.accent)
                }
            }
        }
        if !packStatus.isEmpty || !walletError.isEmpty {
            HStack(spacing: 10) {
                if !packStatus.isEmpty {
                    Text(packStatus).font(.subheadline).foregroundStyle(KakaTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.updatesFrequently)
                }
                Spacer(minLength: 0)
                if !updating {
                    Button { Task { await refresh() } } label: {
                        Text("Refresh").font(.subheadline.bold()).foregroundStyle(KakaTheme.accent)
                            .frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(KakaPressStyle())
                    .disabled(disabled || awaitingUpdate)
                }
            }
        }
        if !packs.isEmpty {
            packGrid(width: width)
        }
        Button { Task { await perform("restore") } } label: {
            Text("Restore purchases").font(.subheadline.bold()).foregroundStyle(KakaTheme.accent)
                .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(KakaPressStyle())
        .disabled(disabled || awaitingApple)
        KakaStudioRow(title: "Recharge rewards", icon: "line-gift.png") { destination = .bonuses }
            .disabled(actionInProgress)
    }

    @ViewBuilder private var dailyRewards: some View {
        if !reward.isEmpty { Text(reward).font(.subheadline).foregroundStyle(KakaTheme.muted) }
        if let rewardDeadline {
            TimelineView(.periodic(from: Date(), by: 1)) { tick in
                let seconds = Int(ceil(rewardDeadline.timeIntervalSince(tick.date)))
                if seconds > 0 {
                    Text("Next check-in · \(String(format: "%02d:%02d:%02d", seconds/3600, seconds/60%60, seconds%60))")
                        .font(.subheadline.bold().monospacedDigit()).foregroundStyle(KakaTheme.accent)
                }
            }
        }
        if canClaim && !previewVIP {
            KakaStudioButton(title: "Claim reward", emphasis: true) { Task { await perform("claimReward") } }
                .disabled(disabled || awaitingApple)
        }
        if !schedule.flag("isVip"), !KakaRoomFields.rows(schedule, keys: ["vipDays"]).isEmpty {
            KakaSectionPicker(titles: ["Standard", "VIP preview"], selected: previewVIP ? 1 : 0, compact: true) {
                previewVIP = $0 == 1
            }
        }
        VavaCheckInSchedule(fields: schedule, previewVIP: previewVIP)
        if !KakaRoomFields.rows(schedule, keys: ["rechargeAwards"]).isEmpty {
            KakaStudioRow(title: "Recharge rewards", icon: "line-gift.png") { destination = .bonuses }
                .disabled(actionInProgress)
        }
        if schedule.isEmpty && !updating {
            KakaStudioButton(title: "Reload rewards") { Task { await refresh() } }.disabled(disabled)
        }
        KakaStudioRow(title: "Daily rebates", icon: "line-wallet.png") { destination = .rebates }
            .disabled(actionInProgress)
    }

    @ViewBuilder private var purchaseFooter: some View {
        if !status.isEmpty {
            Text(status).font(.subheadline).foregroundStyle(KakaTheme.muted)
                .padding(.top, 8).accessibilityAddTraits(.updatesFrequently)
        }
        if section == 0, let choice = packs.first(where: { $0.id == chosenID && $0.available }) {
            KakaStudioButton(title: "Buy \(choice.diamonds.formatted()) diamonds · \(choice.price)", emphasis: true) {
                Task {
                    guard !awaitingUpdate, chosenID == choice.id,
                          packs.contains(where: { $0.id == choice.id && $0.available && $0.price == choice.price }) else { return }
                    await perform("purchase", data: ["productID": choice.id])
                }
            }
            .padding(.top, 10)
            .disabled(disabled || awaitingUpdate)
        }
    }

    private func request(_ operation: String, _ payload: [String: Any] = [:]) async throws -> [String: Any] {
        guard let result = try await store.request("commerce." + operation, payload) as? [String: Any] else {
            throw KakaStudioIssue(text: "The wallet response could not be opened.")
        }
        return result
    }

    private var walletBalance: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Diamond balance").font(.subheadline.bold())
                if let balance {
                    Text(balance).font(.system(.largeTitle, design: .rounded).weight(.heavy))
                        .monospacedDigit().minimumScaleFactor(0.65)
                } else if walletError.isEmpty {
                    KakaRhythmProgress(title: "Loading wallet")
                } else {
                    Text("Unavailable").font(.headline)
                }
                if !level.isEmpty { Text(level).font(.footnote.weight(.medium)).fixedSize(horizontal: false, vertical: true) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !typeSize.isAccessibilitySize {
                Image("VavaGem").resizable().scaledToFit()
                    .frame(maxWidth: 94, maxHeight: 96)
                    .rotationEffect(.degrees(chosenID == nil || reduceMotion ? -9 : 5))
                    .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.68), value: chosenID)
                    .accessibilityHidden(true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 138)
        .background { KakaEditorialPhoto(asset: "VavaRipple") }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private static let packArt = ["VavaGem", "VavaGemPair", "VavaGemTrio", "VavaGemCluster", "VavaGemPile"]

    private func packGrid(width: CGFloat) -> some View {
        let items = Array(packs.enumerated())
        let columns = width >= 332 && typeSize < .xxLarge ? 2 : 1
        let usual = items.first { $0.element.common && $0.element.available }
        let others = items.filter { $0.element.id != usual?.element.id }
        let mixedPrices = packs.contains { !$0.price.isEmpty } && packs.contains { $0.price.isEmpty }

        return VStack(spacing: 10) {
            if let usual {
                packChoice(usual.element, rank: usual.offset, wide: width >= 320, mixedPrices: mixedPrices)
            }
            ForEach(Array(stride(from: 0, to: others.count, by: columns)), id: \.self) { start in
                let row = others[start...].prefix(columns)
                HStack(spacing: 10) {
                    ForEach(row, id: \.element.id) { item in
                        packChoice(item.element, rank: item.offset, wide: row.count == 1 && width >= 320,
                                   mixedPrices: mixedPrices)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder private func packChoice(_ pack: Pack, rank: Int, wide: Bool, mixedPrices: Bool) -> some View {
        let selected = pack.available && chosenID == pack.id
        let badge = pack.badge(for: recommendation)
        let artwork = Self.packArt[min(rank, Self.packArt.count - 1)]
        let tile = PackTile(pack: pack, artwork: artwork, badge: badge, selected: selected,
                            wide: wide, mixedPrices: mixedPrices)
        let price = pack.price.isEmpty ? "Price unavailable" : pack.price
        let details = [badge, price].compactMap { $0 }
        let label = (["\(pack.diamonds.formatted()) diamonds"] + pack.perks + details).joined(separator: ", ")
        if pack.available {
            Button { chosenID = pack.id } label: { tile }
                .buttonStyle(KakaPressStyle())
                .disabled(disabled || awaitingUpdate)
                .accessibilityLabel(label)
                .accessibilityAddTraits(selected ? .isSelected : [])
        } else {
            tile.accessibilityElement(children: .ignore).accessibilityLabel(label)
        }
    }

    private struct PackTile: View {
        let pack: Pack
        let artwork: String
        let badge: String?
        let selected: Bool
        let wide: Bool
        let mixedPrices: Bool
        @Environment(\.dynamicTypeSize) private var typeSize

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: 19, style: .continuous)
            VStack(spacing: 8) {
                if let badge {
                    Text(badge).font(.caption.bold()).foregroundStyle(KakaTheme.accent)
                }
                if wide && typeSize < .xxLarge {
                    HStack(spacing: 12) {
                        if !pack.price.isEmpty || mixedPrices { gem }
                        VStack(alignment: .leading, spacing: 3) {
                            quantity
                            bonuses
                        }
                        Spacer(minLength: 0)
                        if pack.price.isEmpty && !mixedPrices { gem } else { price }
                    }
                } else {
                    if typeSize.isAccessibilitySize {
                        quantity
                    } else if typeSize >= .xLarge || pack.diamonds >= 1_000_000 {
                        gem
                        quantity
                    } else {
                        HStack(spacing: 7) {
                            gem
                            quantity
                        }
                    }
                    bonuses
                    price
                }
            }
            .multilineTextAlignment(wide && typeSize < .xxLarge ? .leading : .center)
            .padding(.horizontal, wide ? 16 : 10)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, minHeight: 90, maxHeight: .infinity)
            .background(selected ? KakaTheme.control : KakaTheme.surface, in: shape)
            .overlay {
                if selected { shape.strokeBorder(KakaTheme.accent, lineWidth: 2) }
            }
            .contentShape(shape)
        }

        private var gem: some View {
            Image(artwork).resizable().scaledToFit()
                .frame(width: wide ? 68 : 46, height: wide ? 52 : 38)
                .accessibilityHidden(true)
        }

        private var quantity: some View {
            Text(pack.diamonds.formatted())
                .font(.system(.title3, design: .rounded).weight(.bold))
                .monospacedDigit().foregroundStyle(KakaTheme.ink)
                .minimumScaleFactor(0.8).layoutPriority(1)
        }

        private var bonuses: some View {
            ForEach(pack.perks, id: \.self) { perk in
                Text(perk).font(.caption.weight(.semibold)).foregroundStyle(KakaTheme.voiceAccent)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }

        @ViewBuilder private var price: some View {
            if !pack.price.isEmpty {
                HStack(spacing: 5) {
                    if selected { KakaGlyph("check", size: 16) }
                    Text(pack.price).font(.headline)
                }
                .foregroundStyle(pack.available ? KakaTheme.accent : KakaTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
            } else if mixedPrices {
                Text("Unavailable").font(.caption).foregroundStyle(KakaTheme.muted)
            }
        }
    }

    private var canShowOffer: Bool {
        section == 0 && destination == nil && scenePhase == .active && !disabled && !awaitingUpdate && packs.contains { $0.available }
    }

    // Resume an existing window without counting another impression. Only continuous foreground
    // time in the visible catalog counts towards a new one.
    private func observeOffer() async {
        guard let token = store.session?.token else { return }
        let api = KakaV2API(session: token)
        do {
            let initial = try await api.paySpecialOfferState()
            guard initial.enabled == true else { offerUntil = nil; return }
            if let seconds = initial.remainSeconds, seconds > 0 {
                offerUntil = Date().addingTimeInterval(TimeInterval(seconds))
                return
            }
            offerUntil = nil
            guard !triggeredOffer, let delay = initial.stayTriggerSeconds, (0...86400).contains(delay) else { return }
            try await Task.sleep(nanoseconds: UInt64(delay) * 1_000_000_000)
            let person = try await api.userInfo()
            let latest = try await api.paySpecialOfferState()
            guard !Task.isCancelled, canShowOffer, token == store.session?.token, latest.enabled == true,
                  latest.remainSeconds == 0, latest.stayTriggerSeconds == delay,
                  let balance = person.diamondNum, let maxBalance = latest.balanceThreshold, balance < maxBalance,
                  let level = person.realUserLevel, let maxLevel = latest.levelThreshold, level < maxLevel,
                  let limit = latest.dailyLimit, let seen = latest.todayPopupCount, seen < limit else { return }
            triggeredOffer = true
            let result = try await api.paySpecialOfferTrigger()
            if let seconds = result.remainSeconds, seconds > 0 {
                offerUntil = Date().addingTimeInterval(TimeInterval(seconds))
            }
        } catch { if !Task.isCancelled { store.expireIfNeeded(error) } }
    }

    private func updateState(_ result: [String: Any]) {
        state = result["purchaseState"] as? String ?? ""
        status = Self.displayStatus[state] ?? ""
    }

    private func reloadBalance() async {
        do {
            let value = try await request("wallet")
            guard !Task.isCancelled else { return }
            guard let amount = value["balance"] as? String else {
                throw KakaStudioIssue(text: "Wallet unavailable.")
            }
            balance = amount
            walletError = ""
            updateState(value)
        } catch {
            if !Task.isCancelled { walletError = store.message(error) }
        }
    }

    private func refresh() async {
        guard !disabled else { return }
        updating = true
        chosenID = nil
        packStatus = "Loading recharge packs…"
        defer { updating = false }
        walletError = ""
        await reloadBalance()
        guard !Task.isCancelled else { return }
        do {
            let catalog = try await request("catalog")
            guard !Task.isCancelled else { return }
            packs = (catalog["packs"] as? [[String: Any]] ?? []).compactMap(Pack.init)
                .sorted { $0.diamonds < $1.diamonds }
            let missing = (catalog["missingAppleProducts"] as? Int ?? 0) > 0
            if packs.isEmpty { packStatus = "There are no diamond packs right now." }
            else if catalog["paymentsAllowed"] as? Bool == false { packStatus = "Purchases are disabled on this device." }
            else if packs.allSatisfy({ !$0.available }) { packStatus = "App Store prices unavailable." }
            else { packStatus = missing ? "Some prices are unavailable." : "" }
        } catch {
            if !Task.isCancelled { packs = []; packStatus = "Recharge packs are unavailable." }
        }
        guard !Task.isCancelled else { return }
        await reloadRewards()
        guard !Task.isCancelled else { return }
        if let value = try? await request("level"), !Task.isCancelled {
            let name = value.string("levelName")
            let number = Int64(name) ?? value.number("level")
            if !name.isEmpty && Int64(name) == nil { level = name }
            else if let number { level = "Level \(number)" }
            else { level = "" }
            if value.flag("isMax") {
                level = "Highest level"
            } else if let next = value.number("nextLevel"), let distance = value.number("toNext"), distance > 0 {
                let target = next > (number ?? -1) ? "Level \(next)" : "the next level"
                level += (level.isEmpty ? "" : " · ") + "\(distance) points to \(target)"
            }
        } else if !Task.isCancelled {
            level = "Level unavailable."
        }
        if awaitingUpdate { pollRevision += 1 }
    }

    private func reloadRewards() async {
        do {
            let value = try await request("rewards")
            guard !Task.isCancelled else { return }
            schedule = value
            if value.flag("isVip") || KakaRoomFields.rows(value, keys: ["vipDays"]).isEmpty { previewVIP = false }
            if let seconds = value.number("countdown"), (1...86400).contains(seconds), !value.flag("canSign") {
                rewardDeadline = Date().addingTimeInterval(TimeInterval(seconds))
            } else { rewardDeadline = nil }
            let locked = value.flag("locked")
            canClaim = value.flag("canSign") && !locked && !value.flag("signedToday")
            if value.flag("signedToday") { reward = "Checked in today." }
            else if locked { reward = "Reach Level 1 to check in." }
            else if canClaim { reward = "Your daily reward is available." }
            else { reward = "No reward is available right now." }
        } catch {
            if !Task.isCancelled {
                rewardDeadline = nil
                schedule = [:]
                canClaim = false
                reward = "Daily rewards unavailable."
            }
        }
    }

    private func perform(_ operation: String, data: [String: Any] = [:]) async {
        guard !disabled, !awaitingApple, let token = store.session?.token else { return }
        actionInProgress = true
        defer { actionInProgress = false }
        let busyCopy = ["purchase": "Starting purchase…", "restore": "Checking purchases…", "claimReward": "Claiming reward…"]
        status = busyCopy[operation] ?? ""
        do {
            let response = try await request(operation, data)
            guard store.session?.token == token else { return }
            if operation == "claimReward" {
                await reloadBalance()
                await reloadRewards()
                if store.session?.token == token {
                    let coins = response.number("coin") ?? 0
                    status = coins > 0 ? "Reward claimed · \(coins) coins" : "Reward claimed."
                }
            } else {
                updateState(response)
                pollRevision += 1
            }
        } catch {
            if store.session?.token == token { status = store.message(error) }
        }
    }

    private func poll() async {
        guard pollRevision > 0, scenePhase == .active else { return }
        for _ in 0..<9 {
            do { try await Task.sleep(nanoseconds: 5_000_000_000) }
            catch { return }
            guard !Task.isCancelled else { return }
            if disabled { continue }
            await reloadBalance()
            if state == "complete", walletError.isEmpty {
                offerUntil = nil
                await refresh()
                return
            }
            if !awaitingUpdate, walletError.isEmpty { return }
        }
    }
}

struct VavaCheckInSchedule: View {
    let fields: KakaMemberFields
    var recharge = false
    var previewVIP = false
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let boxes = KakaRoomFields.rows(fields, keys: ["rechargeAwards"])
        let days = recharge ? boxes : KakaRoomFields.rows(fields, keys: [previewVIP ? "vipDays" : "days"])
        if !days.isEmpty {
            VStack(spacing: 0) {
                ForEach(days.indices, id: \.self) { index in
                    let day = days[index]
                    let cycle = day.number(recharge ? "day" : "cycle")
                    let hasBox = !recharge && cycle != nil && boxes.contains { $0.number("day") == cycle }
                    dayRow(day, cycle: cycle, hasBox: hasBox)
                    if index + 1 < days.count { KakaTheme.line.frame(height: 0.5).padding(.horizontal, 14) }
                }
            }
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 20))
            if !recharge, !fields.flag("isVip"), let extra = fields.number("vipMoreDiamonds"), extra > 0 {
                Text("VIP extra · \(extra) diamonds per week").font(.subheadline).foregroundStyle(KakaTheme.accent)
            }
        }
    }

    private func dayRow(_ day: KakaMemberFields, cycle: Int64?, hasBox: Bool) -> some View {
        let current = day.flag(recharge ? "isCurrent" : "current")
        let claimed = !previewVIP && day.flag(recharge ? "isReceived" : "claimed")
        let items = KakaRoomFields.rows(day, keys: [recharge ? "awardItems" : "items"])
        let coins = day.number("coin") ?? 0
        return HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                if let cycle { Text("Day \(cycle)").font(.subheadline.bold()) }
                if current || claimed {
                    Text(claimed ? "Claimed" : "Today").font(.caption.bold())
                        .foregroundStyle(claimed ? KakaTheme.voiceAccent : KakaTheme.accent)
                }
            }
            .frame(minWidth: 50, alignment: .leading)
            VStack(alignment: .leading, spacing: 4) {
                if !recharge && coins > 0 {
                    let icon = items.first { $0.number("type") == 1 }?.picture("icon")
                    awardLine("\(coins) coins", icon: icon)
                }
                ForEach(items.indices, id: \.self) { key in
                    let item = items[key]
                    if recharge || item.number("type") != 1 || coins == 0 {
                        itemLine(item)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if hasBox {
                KakaGlyph("gift", size: 18).foregroundStyle(KakaTheme.accent)
                    .accessibilityLabel("Recharge reward")
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 9)
        .frame(minHeight: 52)
        .background(current ? KakaTheme.control : .clear, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    private func itemLine(_ item: KakaMemberFields) -> some View {
        let names: [Int64: String] = [1: "Coins", 2: "Match card", 4: "Frame", 5: "Ride", 6: "Decoration"]
        let name = recharge ? item.string("awardName") : (names[item.number("type") ?? -1] ?? "Reward")
        let count = item.number(recharge ? "awardNum" : "num").map { " × \($0)" } ?? ""
        let period = item.string("validPeriodDesc")
        return awardLine((name.isEmpty ? "Reward" : name) + count + (period.isEmpty ? "" : " · " + period),
                         icon: item.picture(recharge ? "awardIcon" : "icon"))
    }

    private func awardLine(_ text: String, icon: URL?) -> some View {
        HStack(spacing: 7) {
            if let icon, !size.isAccessibilitySize {
                KakaNativeImage(asset: "line-gift.png", remote: icon).scaledToFit()
                    .frame(width: 27, height: 27).accessibilityHidden(true)
            }
            Text(text).font(.subheadline.weight(.medium)).fixedSize(horizontal: false, vertical: true)
        }
    }
}
