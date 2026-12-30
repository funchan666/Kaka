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
        var applePrice: String
        let referencePrice: String
        let selectionID: UUID
        let common: Bool
        let recommended: Bool

        init?(_ raw: [String: Any]) {
            guard let id = raw["id"] as? String, !id.isEmpty,
                  let quantity = raw["diamonds"] as? String, let amount = Int64(quantity), amount > 0,
                  let key = raw["selectionID"] as? String, let selection = UUID(uuidString: key) else { return nil }
            self.id = id
            diamonds = amount
            bonus = Int64(raw["bonus"] as? String ?? "") ?? 0
            firstBonus = Int64(raw["firstBonus"] as? String ?? "") ?? 0
            applePrice = raw["applePrice"] as? String ?? ""
            referencePrice = raw["referencePrice"] as? String ?? ""
            selectionID = selection
            common = raw["common"] as? Bool == true
            recommended = raw["recommended"] as? Bool == true
        }

        var perks: [String] {
            var lines: [String] = []
            if bonus > 0 { lines.append("+\(bonus.formatted()) bonus") }
            if firstBonus > 0 { lines.append("+\(firstBonus.formatted()) on first purchase") }
            return lines
        }

        func badge(for recommendation: Recommendation?) -> String? {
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
    @State private var recovery: [String: String] = [:]
    @State private var contactingSupport = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var paymentsAllowed = false
    @State private var checkingID: String?
    @State private var quote: KakaCommerce.WalletQuote?
    @State private var packs: [Pack] = []
    @State private var packStatus = "Loading recharge packs…"
    @State private var level = ""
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
    ]

    private var awaitingApple: Bool { ["apple", "verifying", "restoring"].contains(state) }
    private var awaitingUpdate: Bool { awaitingApple || state == "pending" || state == "deferred" }
    private var disabled: Bool { actionInProgress || updating || checkingID != nil }

    var body: some View {
        VavaSheetFrame(scrolls: false, maxWidth: 570, spacing: 0) {
            HStack(spacing: 12) {
                KakaBackButton { dismiss() }.disabled(actionInProgress)
                Text("Wallet").font(.title2.bold()).accessibilityAddTraits(.isHeader)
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
                            if !recovery.isEmpty { recoveryNotice }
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
        .fullScreenCover(isPresented: $contactingSupport) {
            KakaStudioSheet(title: "Contact support", art: .voice) { KakaNativeChatView() }
        }
        .task { await refresh() }
        .task(id: checkingID) { await checkPrice() }
        .task(id: pollRevision) { await poll() }
        .task(id: rewardDeadline) {
            guard let deadline = rewardDeadline else { return }
            do { try await Task.sleep(nanoseconds: UInt64(max(1, deadline.timeIntervalSinceNow + 1) * 1e9)) }
            catch { return }
            if scenePhase == .active && !disabled { await reloadRewards() }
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

    private var recoveryNotice: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Unfinished purchase").font(.headline)
            ForEach(Array(Set(recovery.values)).sorted(), id: \.self) { reason in
                Text(verbatim: reason).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            }
            Text("Don’t pay again. Checking won’t charge you.").font(.footnote).foregroundStyle(KakaTheme.muted)
            KakaStudioButton(title: "Check again") { Task { await retryPurchase() } }
            KakaStudioRow(title: "Contact support", icon: "line-chat.png") { contactingSupport = true }
            Text(verbatim: "vava_servicehelp@outlook.com")
                .font(.footnote).foregroundStyle(KakaTheme.muted).textSelection(.enabled)
        }
        .padding(14)
        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .disabled(disabled)
    }

    private func retryPurchase() async {
        guard !disabled, let token = store.session?.token else { return }
        actionInProgress = true
        defer { actionInProgress = false }
        do {
            try await KakaCommerce.shared.retryUnfinished(session: token)
            guard !Task.isCancelled, store.session?.token == token else { return }
            await reloadBalance()
            pollRevision += 1
        } catch {
            if store.session?.token == token { walletError = store.message(error) }
        }
    }

    @ViewBuilder private func catalog(width: CGFloat) -> some View {
        if !packStatus.isEmpty || !walletError.isEmpty || awaitingUpdate {
            HStack(spacing: 10) {
                if !packStatus.isEmpty {
                    Text(packStatus).font(.subheadline).foregroundStyle(KakaTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.updatesFrequently)
                }
                Spacer(minLength: 0)
                if !updating {
                    Button { Task { await refresh() } } label: {
                        Text(awaitingUpdate ? "Check status" : "Refresh").font(.subheadline.bold()).foregroundStyle(KakaTheme.accent)
                            .frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(KakaPressStyle())
                    .disabled(disabled)
                }
            }
        } else if packs.contains(where: { $0.applePrice.isEmpty && !$0.referencePrice.isEmpty }) {
            Text("Estimates are in USD. Tap a pack to check your App Store price.")
                .font(.footnote).foregroundStyle(KakaTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        if !packs.isEmpty {
            packGrid(width: width)
        }
        Button { Task { await perform("restore") } } label: {
            Text("Restore eligible purchases").font(.subheadline.bold()).foregroundStyle(KakaTheme.accent)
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
        if !awaitingUpdate, section == 0, paymentsAllowed, let confirmed = quote,
           let choice = packs.first(where: { $0.id == confirmed.productID }),
           choice.applePrice == confirmed.price, recovery[choice.id] == nil {
            KakaStudioButton(title: "Buy \(choice.diamonds.formatted()) diamonds · \(confirmed.price)", emphasis: true) {
                Task {
                    guard !awaitingUpdate, section == 0, paymentsAllowed, quote?.id == confirmed.id,
                          recovery[choice.id] == nil else { return }
                    await perform("purchase", data: ["productID": choice.id, "quote": confirmed.id.uuidString])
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
                Text("Diamond balance").font(.subheadline.weight(.medium))
                if let balance {
                    Text(balance).font(.largeTitle.bold())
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
                    .frame(maxWidth: 54, maxHeight: 56)
                    .accessibilityHidden(true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 112)
        .background(KakaTheme.control, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func packGrid(width: CGFloat) -> some View {
        let columns = width >= 332 && typeSize < .xxLarge ? 2 : 1
        let usual = packs.first { $0.common }
        let others = packs.filter { $0.id != usual?.id }

        return VStack(spacing: 10) {
            if let usual {
                packChoice(usual, wide: width >= 332)
            }
            ForEach(Array(stride(from: 0, to: others.count, by: columns)), id: \.self) { start in
                let row = others[start...].prefix(columns)
                HStack(spacing: 10) {
                    ForEach(row) { item in
                        packChoice(item, wide: row.count == 1 && width >= 332)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func priceLabel(for pack: Pack, spoken: Bool = false) -> String {
        if !pack.applePrice.isEmpty { return spoken ? "App Store price \(pack.applePrice)" : pack.applePrice }
        if checkingID == pack.id { return "Checking price…" }
        if !pack.referencePrice.isEmpty {
            return spoken ? "Estimated price \(pack.referencePrice)" : "Est. \(pack.referencePrice)"
        }
        return paymentsAllowed ? "Check price" : "Unavailable"
    }

    private func packChoice(_ pack: Pack, wide: Bool) -> some View {
        let unfinished = recovery[pack.id] != nil
        let selected = !unfinished && quote?.productID == pack.id
        let badge = unfinished ? "Unfinished" : (paymentsAllowed ? pack.badge(for: recommendation) : nil)
        let price = priceLabel(for: pack)
        let details = [badge, priceLabel(for: pack, spoken: true)].compactMap { $0 }
        let label = (["\(pack.diamonds.formatted()) diamonds"] + pack.perks + details).joined(separator: ", ")
        return Button {
            guard !disabled, paymentsAllowed, !awaitingUpdate, recovery[pack.id] == nil else { return }
            quote = nil
            packStatus = ""
            checkingID = pack.id
        } label: {
            PackTile(pack: pack, badge: badge, selected: selected, wide: wide, priceText: price)
        }
        .buttonStyle(KakaPressStyle())
        .disabled(!paymentsAllowed || disabled || awaitingUpdate || unfinished)
        .accessibilityLabel(label)
        .accessibilityHint(pack.applePrice.isEmpty ? "Checks the App Store price before purchase." : "Selects this pack for purchase.")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private struct PackTile: View {
        let pack: Pack
        let badge: String?
        let selected: Bool
        let wide: Bool
        let priceText: String
        @Environment(\.dynamicTypeSize) private var typeSize

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: 19, style: .continuous)
            VStack(spacing: 8) {
                if let badge {
                    Text(badge).font(.caption.bold()).foregroundStyle(KakaTheme.accent)
                }
                if wide && typeSize < .xxLarge {
                    HStack(spacing: 12) {
                        gem
                        VStack(alignment: .leading, spacing: 3) {
                            quantity
                            bonuses
                        }
                        Spacer(minLength: 0)
                        price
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
            Image("VavaGem").resizable().scaledToFit()
                .frame(width: wide ? 32 : 23, height: wide ? 28 : 21)
                .accessibilityHidden(true)
        }

        private var quantity: some View {
            Text(pack.diamonds.formatted())
                .font(.title3.bold())
                .monospacedDigit().foregroundStyle(KakaTheme.ink)
                .minimumScaleFactor(0.8).layoutPriority(1)
        }

        private var bonuses: some View {
            ForEach(pack.perks, id: \.self) { perk in
                Text(perk).font(.caption.weight(.semibold)).foregroundStyle(KakaTheme.voiceAccent)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }

        private var price: some View {
            HStack(spacing: 5) {
                if selected { KakaGlyph("check", size: 16) }
                Text(verbatim: priceText).font(selected ? .headline : .subheadline.weight(.semibold))
                    .monospacedDigit()
            }
            .foregroundStyle(selected ? KakaTheme.accent : KakaTheme.muted)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func checkPrice() async {
        guard let id = checkingID else { return }
        defer { if checkingID == id { checkingID = nil } }
        guard let token = store.session?.token, let pack = packs.first(where: { $0.id == id }),
              paymentsAllowed, !awaitingUpdate, recovery[id] == nil else { return }
        do {
            let confirmed = try await KakaCommerce.shared.walletQuote(
                productID: id, selectionID: pack.selectionID, session: token
            )
            guard !Task.isCancelled, store.session?.token == token, checkingID == id,
                  recovery[id] == nil, !awaitingUpdate, confirmed.productID == id,
                  let index = packs.firstIndex(where: { $0.selectionID == pack.selectionID }) else { return }
            packs[index].applePrice = confirmed.price
            quote = confirmed
        } catch {
            guard !Task.isCancelled, store.session?.token == token, checkingID == id else { return }
            packStatus = "Couldn’t confirm the App Store price. Tap the pack to retry."
        }
    }

    private func updateState(_ result: [String: Any]) {
        state = result["purchaseState"] as? String ?? ""
        status = Self.displayStatus[state] ?? ""
    }

    private func reloadBalance(updatePurchaseState: Bool = true) async {
        guard let token = store.session?.token else { return }
        do {
            let value = try await request("wallet")
            guard !Task.isCancelled, store.session?.token == token else { return }
            guard let amount = value["balance"] as? String else {
                throw KakaStudioIssue(text: "Wallet unavailable.")
            }
            balance = amount
            recovery = value["recovery"] as? [String: String] ?? [:]
            if let quote, recovery[quote.productID] != nil { self.quote = nil }
            walletError = ""
            if updatePurchaseState { updateState(value) }
        } catch {
            if !Task.isCancelled, store.session?.token == token { walletError = store.message(error) }
        }
    }

    private func refresh() async {
        guard !disabled, let token = store.session?.token else { return }
        updating = true
        quote = nil
        paymentsAllowed = false
        packs.removeAll()
        packStatus = "Loading recharge packs…"
        defer { updating = false }
        walletError = ""
        async let balanceUpdate: Void = reloadBalance()
        do {
            let catalog = try await request("catalog")
            guard !Task.isCancelled, store.session?.token == token else { return }
            packs = (catalog["packs"] as? [[String: Any]] ?? []).compactMap(Pack.init)
                .sorted { $0.diamonds < $1.diamonds }
            paymentsAllowed = catalog["paymentsAllowed"] as? Bool == true
            if packs.isEmpty { packStatus = "There are no diamond packs right now." }
            else if !paymentsAllowed { packStatus = "Purchases are disabled on this device." }
            else { packStatus = "" }
        } catch {
            if !Task.isCancelled, store.session?.token == token {
                packs = []
                packStatus = "Recharge packs are unavailable."
            }
        }
        await balanceUpdate
        guard !Task.isCancelled, store.session?.token == token else { return }
        await reloadRewards()
        guard !Task.isCancelled, store.session?.token == token else { return }
        if let value = try? await request("level"), !Task.isCancelled, store.session?.token == token {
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
        } else if !Task.isCancelled, store.session?.token == token {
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
        let busyCopy = ["purchase": "Confirming price and pack details…", "restore": "Checking purchases…", "claimReward": "Claiming reward…"]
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
                if operation == "purchase" { quote = nil }
                updateState(response)
                pollRevision += 1
            }
        } catch {
            guard store.session?.token == token else { return }
            if operation == "purchase" {
                quote = nil
                if let change = error as? KakaCommerce.WalletPriceChange,
                   let index = packs.firstIndex(where: { $0.selectionID == change.selectionID }) {
                    packs[index].applePrice = change.price ?? ""
                } else {
                    packs = []
                }
                packStatus = store.message(error)
                status = ""
                await reloadBalance(updatePurchaseState: false)
            } else {
                status = store.message(error)
            }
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
