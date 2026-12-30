import Foundation
import Security
@preconcurrency import StoreKit

@MainActor
final class KakaCommerce: NSObject {
    static let shared = KakaCommerce()

    private enum Issue: String, LocalizedError {
        case unavailable = "Purchases are unavailable."
        case updated = "This offer changed. Refresh and check the price before buying."
        case busy = "Please wait for the current purchase."
        case response = "The store could not confirm this request."
        case storage = "Purchase records are unavailable. Unlock this device and try again."
        case recovery = "Check the unfinished purchase in Wallet before buying again."
        case receipt = "The App Store receipt is unavailable."

        var errorDescription: String? { rawValue }
    }

    private enum Status: String {
        case idle, apple, deferred, verifying, pending, complete, failed, cancelled, restoring, restored
    }

    private enum Recovery: String, Error {
        case wrongAccount = "Sign in to the Vava account that started this purchase."
        case unmatched = "We couldn’t match an Apple transaction to an order on this device. Try the original device or contact support with your Apple order reference."
        case locked = "Purchase records can’t be read right now. Unlock this device and check again."
        case waiting = "Apple hasn’t provided a transaction ID yet. Check again shortly."
    }

    private struct Buyer: Equatable {
        let session: UUID
        let account: Int64
        let scope: String
    }

    private static let diamondAmounts: [String: Int64] = [
        "hhjvofmjkuksxmjq": 2_450,
        "zdnggkzusfmzfysx": 5_150,
        "sbcuqiiytgouhnjb": 10_800,
        "hrjqzsfmatuwzgdm": 29_400,
        "znvrqalmnbbqqmsn": 63_700
    ]

    private struct DiamondTier {
        let selectionID = UUID()
        let id: String
        let channelID: Int64
        let method: String
        let diamonds: Int64
        let bonus: Int64
        let firstBonus: Int64
        let recommended: Bool
        let referencePrice: String?
    }

    private typealias WalletPrice = (product: SKProduct, label: String)

    struct WalletQuote {
        let productID: String
        let price: String
        let id: UUID
    }

    struct WalletPriceChange: LocalizedError {
        let selectionID: UUID
        let price: String?

        var errorDescription: String? {
            price == nil
                ? "Couldn’t verify the App Store price. Tap the pack to retry."
                : "The App Store price changed. Check the new price and select the pack again."
        }
    }

    private struct Pack {
        let product: SKProduct
        let channelID: Int64
        let channel: String
        var walletTier: DiamondTier?
        let quote = UUID()
    }

    enum OfferKind: Int {
        case vip = 1, rebate = 2, welcome = 4
    }

    fileprivate struct MemberQuote: Equatable {
        let id: String
        let channelID: Int64
        let method: String
        let terms: [String: Int64]

        func name(for kind: OfferKind) -> String {
            switch kind {
            case .vip:
                guard let days = terms["vipDays"], days > 0 else { return "VIP pass" }
                return days == 1 ? "VIP · 1 day" : "VIP · \(days) days"
            case .rebate:
                guard let daily = terms["dailyAmount"], daily > 0 else { return "Daily rebate" }
                return "Rebate · \(daily) per day"
            case .welcome:
                return "Welcome pack"
            }
        }
    }

    struct RebateTerms {
        let days: Int64
        let daily: Int64
        let rebateTotal: Int64
        let planTotal: Int64?

        fileprivate init?(_ terms: [String: Int64]) {
            guard let days = terms["rebateDays"], days > 0,
                  let daily = terms["dailyAmount"], daily > 0,
                  let total = terms["rebateTotal"], total >= daily else { return nil }
            if let overall = terms["totalDiamonds"], overall < total { return nil }
            self.days = days
            self.daily = daily
            rebateTotal = total
            planTotal = terms["totalDiamonds"]
        }
    }

    struct MemberOffer: Identifiable {
        var id: String { quote.id }
        let price: String
        let title: String
        fileprivate let kind: OfferKind
        fileprivate let session: UUID
        fileprivate let product: SKProduct
        fileprivate let quote: MemberQuote

        var rebate: RebateTerms? {
            kind == .rebate ? RebateTerms(quote.terms) : nil
        }
    }

    enum Checkout { case waiting, cancelled, failed, approved, pending }

    struct RoomOffer {
        let level: Int64
        let diamonds: Int64
        let bonus: Int64
        let firstBonus: Int64
        let price: String
        fileprivate let session: UUID
        fileprivate let product: SKProduct
        fileprivate let channelID: Int64
        fileprivate let method: String
    }

    private struct Order: Codable {
        let number: String
        let account: Int64
        let scope: String
        let productID: String
        var paymentToken: UUID?
        var transaction: String?
        var receiptAccepted = false
        var credited = false

        func matchesPayment(_ value: String?) -> Bool {
            guard let value else { return false }
            if let paymentToken { return UUID(uuidString: value) == paymentToken }
            return value == number
        }

        func belongs(to buyer: Buyer) -> Bool {
            buyer.account == account && buyer.scope == scope
        }
    }

    private var stoppedOrders: [String: Checkout] = [:]
    private var buyer: Buyer?
    private var walletTiers: [String: (tier: DiamondTier, price: WalletPrice?)] = [:]
    private var walletPriceRequest: (request: SKProductsRequest, reply: CheckedContinuation<[SKProduct], Never>)?
    private var walletOffer: Pack?
    private var status = Status.idle
    private var activeProduct: String?
    private var fetchingCatalog = false
    private var makingOrder = false
    private var claimingReward = false
    private var restoring = false
    private var lastRecovery = Date.distantPast
    private var creditChecks: Set<String> = []
    private var productsRequest: SKProductsRequest?
    private var productsReply: CheckedContinuation<[SKProduct], Error>?
    private var receiptRequest: SKReceiptRefreshRequest?
    private var receiptReply: CheckedContinuation<Void, Error>?
    private var receiptRefresh: Task<Void, Error>?

    private override init() {
        super.init()
        SKPaymentQueue.default().add(self)
    }

    func resume(session: UUID) async {
        guard let current = try? await activate(session: session) else { return }
        checkUnfinished(current)
    }

    private func activate(session: UUID) async throws -> Buyer {
        let account = try await KakaAccountStore.shared.remoteUserID(session: session)
        let scope = try await KakaAccountStore.shared.remoteCommerceScope(session: session)
        let current = Buyer(session: session, account: account, scope: scope)
        if buyer != current {
            buyer = current
            stoppedOrders.removeAll()
            activeProduct = nil
            status = .idle
            walletTiers.removeAll()
            walletOffer = nil
            lastRecovery = .distantPast
        }
        return current
    }

    func perform(_ operation: String, productID: String?, quote: UUID?, session: UUID) async throws -> Data {
        let current = try await activate(session: session)
        let view: [String: Any]
        switch operation {
        case "commerce.catalog":
            view = try await catalog(current)
            checkUnfinished(current)
        case "commerce.purchase":
            guard let productID else { throw Issue.unavailable }
            guard let pack = walletOffer, pack.product.productIdentifier == productID,
                  pack.quote == quote else { throw Issue.updated }
            _ = try await startOrder(pack, flag: 0, buyer: current)
            view = ["purchaseState": status.rawValue]
        case "commerce.restore":
            guard !restoring, !makingOrder else { throw Issue.busy }
            restoring = true
            status = .restoring
            checkUnfinished(current, mayRefreshReceipt: true)
            SKPaymentQueue.default().restoreCompletedTransactions()
            view = ["purchaseState": status.rawValue]
        case "commerce.wallet":
            if status == .pending, Date().timeIntervalSince(lastRecovery) >= 5 {
                checkUnfinished(current)
            }
            let profile = try dictionary(await request("/_v2/user/info", buyer: current))
            guard let balance = Self.decimal(profile["diamondNum"]), balance >= 0 else { throw Issue.response }
            let issues = recoveryIssues(for: current)
            view = ["balance": NSDecimalNumber(decimal: balance).stringValue, "purchaseState": status.rawValue,
                    "recovery": issues.mapValues { $0.rawValue }]
        case "commerce.rewards":
            view = try dictionary(await request("/_v2/checkin/detail", buyer: current))
        case "commerce.claimReward":
            guard !claimingReward else { throw Issue.busy }
            claimingReward = true
            defer { claimingReward = false }
            let availability = try dictionary(await request("/_v2/checkin/detail", buyer: current))
            guard Self.flag(availability["canSign"]), !Self.flag(availability["locked"]),
                  !Self.flag(availability["signedToday"]) else { throw Issue.unavailable }
            let reward = try dictionary(await request("/_v2/checkin/perform", buyer: current))
            guard Self.flag(reward["ok"]) else { throw Issue.response }
            view = reward
        case "commerce.level":
            view = try dictionary(await request("/_v2/user/levelInfo", buyer: current))
        default:
            throw Issue.unavailable
        }
        try await ensureCurrent(current)
        return try JSONSerialization.data(withJSONObject: view)
    }

    private static func localPrice(_ product: SKProduct, showCurrencyCode: Bool = false) -> String? {
        guard product.subscriptionPeriod == nil,
              product.price.compare(NSDecimalNumber.zero) == .orderedDescending,
              let currency = product.priceLocale.currencyCode, !currency.isEmpty else { return nil }
        let formatter = NumberFormatter()
        formatter.numberStyle = showCurrencyCode ? .currencyISOCode : .currency
        formatter.locale = product.priceLocale
        if showCurrencyCode { formatter.currencyCode = currency }
        guard let value = formatter.string(from: product.price), !value.isEmpty else { return nil }
        if !VavaEnglish.containsHan(value) { return value }
        formatter.locale = VavaEnglish.locale
        formatter.numberStyle = .currencyISOCode
        formatter.currencyCode = currency
        return formatter.string(from: product.price)
    }

    private static func referencePrice(_ value: Any?) -> String? {
        if let number = value as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() { return nil }
        let raw = text(value).trimmingCharacters(in: .whitespacesAndNewlines)
        guard raw.range(of: #"^[0-9]+(?:\.[0-9]+)?$"#, options: .regularExpression) != nil,
              var amount = decimal(raw), amount > 0 else { return nil }
        var cents = Decimal()
        NSDecimalRound(&cents, &amount, 2, .plain)
        guard cents > 0, abs(amount - cents) < Decimal(1) / 100_000_000 else { return nil }
        let formatter = NumberFormatter()
        formatter.locale = VavaEnglish.locale
        formatter.numberStyle = .currencyISOCode
        formatter.currencyCode = "USD"
        return formatter.string(from: NSDecimalNumber(decimal: cents))
    }

    private static func diamondTier(_ row: [String: Any]) -> DiamondTier? {
        guard let id = row["batchNo"] as? String,
              let diamonds = integer(row["diamondNum"]), diamondAmounts[id] == diamonds,
              let channels = row["channels"] as? [[String: Any]],
              let channel = appleChannel(channels),
              let channelID = integer(channel["id"]), channelID > 0 else { return nil }
        let firstPurchase = ["0", "false"].contains(text(row["bought"]).lowercased())
        return DiamondTier(id: id, channelID: channelID, method: text(channel["payMethodType"]),
                           diamonds: diamonds, bonus: max(0, integer(row["giveDiamondNum"]) ?? 0),
                           firstBonus: firstPurchase ? max(0, integer(row["firstChargeGive"]) ?? 0) : 0,
                           recommended: flag(row["recommend"]), referencePrice: referencePrice(row["price"]))
    }

    private func diamondTiers(_ current: Buyer) async throws -> [DiamondTier] {
        let response = try await request("/_v2/pay/rechargeList", buyer: current)
        guard let rows = Self.rows(response), rows.count <= 128 else { throw Issue.response }
        let byProduct = Dictionary(grouping: rows) { Self.text($0["batchNo"]) }
        return rows.compactMap { row in
            guard let tier = Self.diamondTier(row), byProduct[tier.id]?.count == 1 else { return nil }
            return tier
        }
    }

    private static func walletPrice(for id: String, in products: [SKProduct]) -> WalletPrice? {
        let matches = products.filter { $0.productIdentifier == id }
        guard matches.count == 1, let product = matches.first,
              let label = localPrice(product, showCurrencyCode: true), !label.isEmpty else { return nil }
        return (product, label)
    }

    private func fetchWalletPrice(for id: String) async -> WalletPrice? {
        let products = await walletProducts([id])
        guard products.count == 1 else { return nil }
        return Self.walletPrice(for: id, in: products)
    }

    private func catalog(_ current: Buyer) async throws -> [String: Any] {
        guard !fetchingCatalog, !makingOrder else { throw Issue.busy }
        fetchingCatalog = true
        defer { fetchingCatalog = false }
        walletTiers.removeAll()
        walletOffer = nil
        let tiers = try await diamondTiers(current)
        try Task.checkCancellation()
        try await ensureCurrent(current)
        async let usual = try? KakaV2API(session: current.session).payCommonRecharge()
        let products = await walletProducts(Set(tiers.map(\.id)))
        let favorite = await usual
        try Task.checkCancellation()
        try await ensureCurrent(current)
        try Task.checkCancellation()
        let commonID = favorite?.matched == true ? favorite?.sku?.batchNo : nil
        let packs: [[String: Any]] = tiers.map { row in
            let price = Self.walletPrice(for: row.id, in: products)
            walletTiers[row.id] = (row, price)
            return ["id": row.id, "diamonds": String(row.diamonds), "bonus": String(row.bonus),
                    "firstBonus": String(row.firstBonus), "recommended": row.recommended,
                    "selectionID": row.selectionID.uuidString, "referencePrice": row.referencePrice ?? "",
                    "applePrice": price?.label ?? "", "common": row.id == commonID]
        }
        return ["packs": packs, "paymentsAllowed": SKPaymentQueue.canMakePayments()]
    }

    func walletQuote(productID: String, selectionID: UUID, session: UUID) async throws -> WalletQuote {
        let current = try await activate(session: session)
        guard !fetchingCatalog, !makingOrder, !restoring, walletPriceRequest == nil else { throw Issue.busy }
        guard let entry = walletTiers[productID], entry.tier.selectionID == selectionID else { throw Issue.updated }
        walletOffer = nil
        guard SKPaymentQueue.canMakePayments() else { throw Issue.unavailable }
        var price = entry.price
        if price == nil { price = await fetchWalletPrice(for: productID) }
        try Task.checkCancellation()
        try await ensureCurrent(current)
        try Task.checkCancellation()
        guard walletTiers[productID]?.tier.selectionID == selectionID else { throw Issue.updated }
        guard let price, SKPaymentQueue.canMakePayments() else { throw Issue.unavailable }
        walletTiers[productID]?.price = price
        let tier = entry.tier
        let pack = Pack(product: price.product, channelID: tier.channelID, channel: tier.method, walletTier: tier)
        walletOffer = pack
        return WalletQuote(productID: productID, price: price.label, id: pack.quote)
    }

    func roomOffer(level: Int64, session: UUID) async throws -> RoomOffer {
        guard level > 0, SKPaymentQueue.canMakePayments() else { throw Issue.unavailable }
        let current = try await activate(session: session)
        let reply = try await KakaV2API(session: session).payPartyRoomRecharge(roomTempLevel: String(level))
        guard let rows = reply.rows, rows.count == 1, let row = rows.first?.raw as? [String: Any],
              let tier = Self.diamondTier(row) else { throw Issue.unavailable }
        let id = tier.id
        try await ensureCurrent(current)
        let products = try await lookup([id])
        try await ensureCurrent(current)
        guard products.count == 1, let product = products.first, product.productIdentifier == id,
              let price = Self.localPrice(product), !price.isEmpty else { throw Issue.unavailable }
        return RoomOffer(level: level, diamonds: tier.diamonds, bonus: tier.bonus, firstBonus: tier.firstBonus,
                         price: price, session: session, product: product, channelID: tier.channelID, method: tier.method)
    }

    func purchase(_ offer: RoomOffer, session: UUID) async throws -> String {
        guard session == offer.session else { throw Issue.unavailable }
        let current = try await activate(session: session)
        let updated = try await roomOffer(level: offer.level, session: session)
        try await ensureCurrent(current)
        guard updated.product.productIdentifier == offer.product.productIdentifier,
              updated.channelID == offer.channelID, updated.method == offer.method,
              updated.price == offer.price, updated.product.price == offer.product.price,
              updated.product.priceLocale.currencyCode == offer.product.priceLocale.currencyCode,
              updated.diamonds == offer.diamonds, updated.bonus == offer.bonus,
              updated.firstBonus == offer.firstBonus else { throw Issue.updated }
        let pack = Pack(product: updated.product, channelID: updated.channelID, channel: updated.method)
        return try await startOrder(pack, flag: 0, buyer: current)
    }

    private static func candidate(_ row: [String: Any], kind: OfferKind) -> MemberQuote? {
        if kind == .welcome && integer(row["tierStatus"]) != 1 { return nil }
        if kind == .rebate && flag(row["purchased"]) { return nil }
        guard let list = row["skuInfoList"], let channels = rows(list), let channel = appleChannel(channels),
              let key = integer(channel["id"]), key > 0 else { return nil }
        let id: String
        switch kind {
        case .vip, .rebate: id = text(row["batchNo"])
        case .welcome: id = text(row["productId"])
        }
        guard !id.isEmpty, id.utf8.count <= 255 else { return nil }
        let fields: [String]
        switch kind {
        case .vip: fields = ["vipDays", "isVipFlag"]
        case .rebate: fields = ["planId", "configId", "diamondNum", "rebateTotal", "rebateDays",
                                 "dailyAmount", "firstChargeExtra", "totalDiamonds"]
        case .welcome: fields = ["packConfigId", "packKind", "claimHours"]
        }
        var terms = [String: Int64]()
        for field in fields { terms[field] = integer(row[field]) }
        return MemberQuote(id: id, channelID: key, method: text(channel["payMethodType"]), terms: terms)
    }

    func memberOffers(_ rows: [[String: Any]], kind: OfferKind, session: UUID) async throws -> [MemberOffer] {
        let current = try await activate(session: session)
        let candidates = rows.prefix(128).compactMap { Self.candidate($0, kind: kind) }
        guard !candidates.isEmpty, SKPaymentQueue.canMakePayments() else { return [] }
        let products = try await lookup(Set(candidates.map { $0.id }))
        try await ensureCurrent(current)
        return products.compactMap { product in
            let matches = candidates.filter { $0.id == product.productIdentifier }
            guard matches.count == 1, let config = matches.first,
                  let price = Self.localPrice(product), !price.isEmpty else { return nil }
            let title = VavaEnglish.label(product.localizedTitle, otherwise: config.name(for: kind))
            return MemberOffer(price: price, title: title, kind: kind,
                               session: session, product: product, quote: config)
        }
    }

    func purchase(_ offer: MemberOffer, session: UUID) async throws -> String {
        guard session == offer.session else { throw Issue.unavailable }
        let current = try await activate(session: session)
        let api = KakaV2API(session: session)
        let rows: [[String: Any]]
        switch offer.kind {
        case .vip:
            rows = try await api.vipPackages().skuList?.compactMap { $0.raw as? [String: Any] } ?? []
        case .rebate:
            guard offer.rebate != nil else { throw Issue.updated }
            rows = try await api.rebateInvestPlans().rows?.compactMap { $0.raw as? [String: Any] } ?? []
        case .welcome:
            let info = try await api.firstPackGetEntryInfo()
            guard info.enabled == true, info.show == true, info.bought != true else { throw Issue.unavailable }
            let data = try dictionary(info.raw)
            rows = Self.rows(data["tiers"] ?? NSNull()) ?? []
        }
        try await ensureCurrent(current)
        let candidates = rows.compactMap { Self.candidate($0, kind: offer.kind) }
        let matching = candidates.filter { $0.id == offer.id }
        guard matching.count == 1, matching.first == offer.quote else { throw Issue.updated }
        let product = try await currentProduct(matching: offer.product)
        guard product.localizedTitle == offer.product.localizedTitle else { throw Issue.updated }
        let pack = Pack(product: product, channelID: offer.quote.channelID, channel: offer.quote.method)
        return try await startOrder(pack, flag: offer.kind.rawValue, buyer: current)
    }

    func checkout(_ number: String, session: UUID) throws -> Checkout {
        guard let buyer, session == buyer.session else { throw Issue.unavailable }
        if let stopped = stoppedOrders[number] { return stopped }
        guard let order = try loadOrders().first(where: {
            $0.number == number && $0.belongs(to: buyer)
        }) else { throw Issue.recovery }
        if order.credited { return .approved }
        if recoveryIssues(for: buyer)[order.productID] != nil { throw Issue.recovery }
        if status == .pending && Date().timeIntervalSince(lastRecovery) >= 5 { checkUnfinished(buyer) }
        return order.transaction != nil || status == .deferred ? .pending : .waiting
    }

    private static func matchesPrice(_ latest: SKProduct, _ shown: SKProduct) -> Bool {
        latest.productIdentifier == shown.productIdentifier && latest.subscriptionPeriod == nil &&
        latest.price == shown.price && latest.priceLocale.currencyCode == shown.priceLocale.currencyCode
    }

    private func currentProduct(matching shown: SKProduct) async throws -> SKProduct {
        let products = try await lookup([shown.productIdentifier])
        guard products.count == 1, let latest = products.first, Self.matchesPrice(latest, shown) else { throw Issue.updated }
        return latest
    }

    private func startOrder(_ pack: Pack, flag: Int, buyer current: Buyer) async throws -> String {
        let productID = pack.product.productIdentifier
        guard buyer == current else { throw Issue.unavailable }
        guard !makingOrder, !restoring, status != .apple, status != .verifying,
              pack.walletTier == nil || !fetchingCatalog else { throw Issue.busy }
        if flag == 0, Self.diamondAmounts[productID] == nil { throw Issue.unavailable }
        let queue = SKPaymentQueue.default()
        func checkQueue() throws {
            try Task.checkCancellation()
            guard SKPaymentQueue.canMakePayments() else { throw Issue.unavailable }
            if recoveryIssues(for: current)[productID] != nil { throw Issue.recovery }
            guard !queue.transactions.contains(where: {
                $0.payment.productIdentifier == productID && $0.transactionState != .failed
            }) else { throw Issue.busy }
        }
        try checkQueue()
        _ = try loadOrders()
        makingOrder = true
        defer { makingOrder = false }
        var product = pack.product
        if let shown = pack.walletTier {
            let tiers = try await diamondTiers(current)
            guard let tier = tiers.first(where: { $0.id == productID }),
                  tier.channelID == pack.channelID, tier.method == pack.channel,
                  tier.diamonds == shown.diamonds, tier.bonus == shown.bonus,
                  tier.firstBonus == shown.firstBonus else { throw Issue.updated }
            let latest = await fetchWalletPrice(for: productID)
            try await ensureCurrent(current)
            try Task.checkCancellation()
            guard walletOffer?.quote == pack.quote,
                  walletTiers[productID]?.tier.selectionID == shown.selectionID else { throw Issue.updated }
            walletOffer = nil
            walletTiers[productID]?.price = latest
            guard let verified = latest, Self.matchesPrice(verified.product, pack.product) else {
                throw WalletPriceChange(selectionID: shown.selectionID, price: latest?.label)
            }
            product = verified.product
        }
        try checkQueue()
        let result = try dictionary(await request("/_v2/pay/createOrder", [
            "vipFlag": flag, "skuInfoId": pack.channelID, "productId": productID,
            "paymentMethodType": pack.channel,
            "showType": 1
        ], buyer: current))
        guard let number = result["orderCode"] as? String, !number.isEmpty else { throw Issue.response }
        try await ensureCurrent(current)
        try checkQueue()
        var orders = try loadOrders()
        guard !orders.contains(where: { $0.number == number }) else { throw Issue.response }
        let token = UUID(uuidString: number) ?? UUID()
        orders.append(Order(number: number, account: current.account, scope: current.scope,
                            productID: productID, paymentToken: token))
        try saveOrders(orders)
        let payment = SKMutablePayment(product: product)
        payment.quantity = 1
        payment.applicationUsername = token.uuidString
        activeProduct = productID
        status = .apple
        queue.add(payment)
        return number
    }

    private func match(_ transaction: SKPaymentTransaction, to current: Buyer, in orders: [Order]) -> Result<Order, Recovery> {
        guard let id = transaction.transactionIdentifier, !id.isEmpty else { return .failure(.waiting) }
        let original = transaction.transactionState == .restored ? transaction.original : nil
        let product = transaction.payment.productIdentifier
        let matches = orders.filter { order in
            guard order.productID == product else { return false }
            if let saved = order.transaction {
                return saved == id || saved == original?.transactionIdentifier
            }
            let token = transaction.payment.applicationUsername
            if let token, !token.isEmpty { return order.matchesPayment(token) }
            return order.matchesPayment(original?.payment.applicationUsername)
        }
        guard matches.count == 1, let order = matches.first else { return .failure(.unmatched) }
        guard order.belongs(to: current) else { return .failure(.wrongAccount) }
        return .success(order)
    }

    private func recoveryIssues(for current: Buyer) -> [String: Recovery] {
        let transactions = SKPaymentQueue.default().transactions.filter {
            $0.transactionState == .purchased || $0.transactionState == .restored
        }
        guard !transactions.isEmpty else { return [:] }
        let orders = try? loadOrders()
        var issues: [String: Recovery] = [:]
        for transaction in transactions {
            let product = transaction.payment.productIdentifier
            guard let orders else {
                issues[product] = .locked
                continue
            }
            if case .failure(let issue) = match(transaction, to: current, in: orders) {
                issues[product] = issue
            }
        }
        return issues
    }

    func retryUnfinished(session: UUID) async throws {
        let current = try await activate(session: session)
        guard !makingOrder, !restoring else { throw Issue.busy }
        lastRecovery = Date()
        for transaction in SKPaymentQueue.default().transactions
            where transaction.transactionState == .purchased || transaction.transactionState == .restored {
            try Task.checkCancellation()
            try await ensureCurrent(current)
            await settle(transaction, buyer: current, mayRefreshReceipt: true)
        }
    }

    private func checkUnfinished(_ current: Buyer, mayRefreshReceipt: Bool = false) {
        lastRecovery = Date()
        guard buyer == current else { return }
        let queue = SKPaymentQueue.default()
        observe(queue, transactions: queue.transactions, mayRefreshReceipt: mayRefreshReceipt)
    }

    private func settle(_ transaction: SKPaymentTransaction, buyer current: Buyer, mayRefreshReceipt: Bool) async {
        guard let id = transaction.transactionIdentifier, !id.isEmpty else {
            clearUnmatchedSelection(transaction, buyer: current)
            return
        }
        guard creditChecks.insert(id).inserted else { return }
        defer { creditChecks.remove(id) }
        do {
            try await ensureCurrent(current)
            let association = try match(transaction, to: current, in: loadOrders()).get()
            if !association.credited {
                status = .verifying
                let number = association.number
                let alreadyCredited = if association.transaction != nil {
                    try await creditConfirmed(order: number, buyer: current)
                } else {
                    false
                }
                if association.transaction == nil {
                    try revise(number) { $0.transaction = id }
                }
                if !association.receiptAccepted && !alreadyCredited {
                    let receipt = try await appReceipt(mayRefresh: mayRefreshReceipt)
                    let callback = try JSONSerialization.data(withJSONObject: ["orderCode": number])
                    let verification = try await request("/_v2/pay/verifyIosPurchase", [
                        "transactionId": id, "payload": receipt.base64EncodedString(),
                        "callbackResult": String(decoding: callback, as: UTF8.self)
                    ], buyer: current)
                    guard try dictionary(verification)["success"] as? Bool == true else { throw Issue.response }
                    try revise(number) { $0.receiptAccepted = true }
                }
                let confirmed = alreadyCredited ? true : try await creditConfirmed(order: number, buyer: current)
                guard confirmed else {
                    status = .pending
                    return
                }
                try revise(number) { $0.credited = true }
            }
            try await ensureCurrent(current)
            SKPaymentQueue.default().finishTransaction(transaction)
            if activeProduct == transaction.payment.productIdentifier { activeProduct = nil }
            status = .complete
        } catch is Recovery {
            clearUnmatchedSelection(transaction, buyer: current)
        } catch {
            if buyer == current { status = .pending }
        }
    }

    private func clearUnmatchedSelection(_ transaction: SKPaymentTransaction, buyer current: Buyer) {
        guard buyer == current, activeProduct == transaction.payment.productIdentifier else { return }
        activeProduct = nil
        status = .idle
    }

    private func creditConfirmed(order: String, buyer: Buyer) async throws -> Bool {
        let phase = try dictionary(await request("/_v2/pay/orderStatus", ["orderCode": order], buyer: buyer))
        return Self.integer(phase["state"]) == 2
    }

    private func revise(_ number: String, update: (inout Order) -> Void) throws {
        var orders = try loadOrders()
        guard let index = orders.firstIndex(where: { $0.number == number }) else { throw Issue.storage }
        update(&orders[index])
        try saveOrders(orders)
    }

    private func ensureCurrent(_ current: Buyer) async throws {
        let account = try await KakaAccountStore.shared.remoteUserID(session: current.session)
        guard buyer == current, account == current.account else { throw Issue.unavailable }
    }

    private func request(_ path: String, _ fields: [String: Any] = [:], buyer current: Buyer) async throws -> Any {
        try await ensureCurrent(current)
        let body = try JSONSerialization.data(withJSONObject: fields)
        let data = try await KakaAccountStore.shared.call(path: path, body: body, session: current.session)
        try await ensureCurrent(current)
        return try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
    }

    private func dictionary(_ value: Any) throws -> [String: Any] {
        guard let dictionary = value as? [String: Any] else { throw Issue.response }
        return dictionary
    }

    private static func text(_ value: Any?) -> String {
        if let string = value as? String { return string }
        if let number = value as? NSNumber { return number.stringValue }
        return ""
    }

    private static func integer(_ value: Any?) -> Int64? { Int64(text(value)) }
    private static func decimal(_ value: Any?) -> Decimal? {
        Decimal(string: text(value), locale: Locale(identifier: "en_US_POSIX"))
    }
    private static func flag(_ value: Any?) -> Bool {
        ["1", "true"].contains(text(value).lowercased())
    }

    private static func rows(_ value: Any, depth: Int = 0) -> [[String: Any]]? {
        if let rows = value as? [[String: Any]] { return rows }
        guard depth < 8, let object = value as? [String: Any] else { return nil }
        for key in ["rows", "records", "roster", "data", "result", "items"] {
            if let nested = object[key], let rows = rows(nested, depth: depth + 1) { return rows }
        }
        return nil
    }

    static func appleChannel(_ channels: [[String: Any]]) -> [String: Any]? {
        let apple = channels.filter { channel in
            let mode = text(channel["channelType"]).uppercased()
            let name = text(channel["payMethodType"]).uppercased()
            guard (integer(channel["id"]) ?? 0) > 0, !name.isEmpty else { return false }
            if !mode.isEmpty { return ["IOS", "7"].contains(mode) && ["APPSTORE", "APPLEPAY", "APPLE_IAP", "IAP"].contains(name) }
            return name == "APPLE_IAP"
        }
        return apple.first { flag($0["recent"]) || flag($0["recentFlag"]) }
            ?? apple.first { flag($0["firstRecommend"]) || flag($0["firstRecommendFlag"]) } ?? apple.first
    }

    private func walletProducts(_ identifiers: Set<String>) async -> [SKProduct] {
        guard !identifiers.isEmpty, !Task.isCancelled else { return [] }
        if let pending = walletPriceRequest { finishWalletPrices(pending.request) }
        let request = SKProductsRequest(productIdentifiers: identifiers)
        let timeout = Task { @MainActor in
            do { try await Task.sleep(nanoseconds: 8_000_000_000) }
            catch { return }
            self.finishWalletPrices(request)
        }
        defer { timeout.cancel() }
        return await withTaskCancellationHandler {
            await withCheckedContinuation { reply in
                walletPriceRequest = (request, reply)
                request.delegate = self
                request.start()
            }
        } onCancel: {
            Task { @MainActor in self.finishWalletPrices(request) }
        }
    }

    private func finishWalletPrices(_ request: SKRequest, products: [SKProduct]? = nil) {
        guard let pending = walletPriceRequest, pending.request === request else { return }
        walletPriceRequest = nil
        if products == nil { request.cancel() }
        pending.reply.resume(returning: products ?? [])
    }

    private func lookup(_ identifiers: Set<String>) async throws -> [SKProduct] {
        guard !identifiers.isEmpty else { return [] }
        guard productsReply == nil else { throw Issue.busy }
        return try await withCheckedThrowingContinuation { continuation in
            let request = SKProductsRequest(productIdentifiers: identifiers)
            productsRequest = request
            productsReply = continuation
            request.delegate = self
            request.start()
        }
    }

    private func appReceipt(mayRefresh: Bool) async throws -> Data {
        if let data = existingReceipt() { return data }
        guard mayRefresh else { throw Issue.receipt }
        let running: Task<Void, Error>
        if let receiptRefresh {
            running = receiptRefresh
        } else {
            running = Task { @MainActor in
                defer { self.receiptRefresh = nil }
                try await withCheckedThrowingContinuation { continuation in
                    let request = SKReceiptRefreshRequest()
                    self.receiptRequest = request
                    self.receiptReply = continuation
                    request.delegate = self
                    request.start()
                }
            }
            receiptRefresh = running
        }
        try await running.value
        guard let data = existingReceipt() else { throw Issue.receipt }
        return data
    }

    private func existingReceipt() -> Data? {
        guard let url = Bundle.main.appStoreReceiptURL, let data = try? Data(contentsOf: url), !data.isEmpty else { return nil }
        return data
    }

    private var ledger: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: (Bundle.main.bundleIdentifier ?? "Kaka") + ".commerce.orders.v1",
         kSecAttrAccount as String: "storekit"]
    }

    private func loadOrders() throws -> [Order] {
        var query = ledger
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let code = SecItemCopyMatching(query as CFDictionary, &result)
        if code == errSecItemNotFound { return [] }
        guard code == errSecSuccess, let data = result as? Data else { throw Issue.storage }
        guard let orders = try? JSONDecoder().decode([Order].self, from: data) else { throw Issue.storage }
        return orders
    }

    private func saveOrders(_ orders: [Order]) throws {
        let data = try JSONEncoder().encode(orders)
        let code = SecItemUpdate(ledger as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if code == errSecItemNotFound {
            var item = ledger
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw Issue.storage }
        } else if code != errSecSuccess {
            throw Issue.storage
        }
    }

    private func pendingOrder(for payment: SKPayment) -> Order? {
        guard let buyer, let orders = try? loadOrders() else { return nil }
        return orders.first {
            $0.belongs(to: buyer) && $0.productID == payment.productIdentifier &&
            $0.transaction == nil && $0.matchesPayment(payment.applicationUsername)
        }
    }

    private func observe(_ queue: SKPaymentQueue, transactions: [SKPaymentTransaction], mayRefreshReceipt: Bool) {
        for transaction in transactions {
            switch transaction.transactionState {
            case .purchased, .restored:
                if let buyer { Task { await self.settle(transaction, buyer: buyer, mayRefreshReceipt: mayRefreshReceipt) } }
            case .failed:
                if let order = pendingOrder(for: transaction.payment) {
                    if activeProduct == order.productID { activeProduct = nil }
                    status = (transaction.error as? SKError)?.code == .paymentCancelled ? .cancelled : .failed
                    stoppedOrders[order.number] = status == .cancelled ? .cancelled : .failed
                }
                queue.finishTransaction(transaction)
            case .deferred, .purchasing:
                if let order = pendingOrder(for: transaction.payment) {
                    activeProduct = order.productID
                    status = transaction.transactionState == .deferred ? .deferred : .apple
                }
            @unknown default:
                break
            }
        }
    }
}

extension KakaCommerce: SKPaymentTransactionObserver, SKProductsRequestDelegate {
    nonisolated func paymentQueue(_ queue: SKPaymentQueue, updatedTransactions transactions: [SKPaymentTransaction]) {
        Task { @MainActor in
            self.observe(queue, transactions: transactions, mayRefreshReceipt: self.restoring || self.status == .apple)
        }
    }

    nonisolated func paymentQueueRestoreCompletedTransactionsFinished(_ queue: SKPaymentQueue) {
        Task { @MainActor in
            self.restoring = false
            if self.status == .restoring { self.status = .restored }
            if let buyer = self.buyer { self.checkUnfinished(buyer) }
        }
    }

    nonisolated func paymentQueue(_ queue: SKPaymentQueue, restoreCompletedTransactionsFailedWithError error: Error) {
        Task { @MainActor in
            self.restoring = false
            if self.status == .restoring {
                self.status = (error as? SKError)?.code == .paymentCancelled ? .cancelled : .failed
            }
        }
    }

    nonisolated func productsRequest(_ request: SKProductsRequest, didReceive response: SKProductsResponse) {
        Task { @MainActor in
            if self.walletPriceRequest?.request === request {
                self.finishWalletPrices(request, products: response.products)
                return
            }
            guard self.productsRequest === request else { return }
            let reply = self.productsReply
            self.productsReply = nil
            self.productsRequest = nil
            reply?.resume(returning: response.products)
        }
    }

    nonisolated func requestDidFinish(_ request: SKRequest) {
        Task { @MainActor in
            guard self.receiptRequest === request else { return }
            let reply = self.receiptReply
            self.receiptReply = nil
            self.receiptRequest = nil
            reply?.resume()
        }
    }

    nonisolated func request(_ request: SKRequest, didFailWithError error: Error) {
        Task { @MainActor in
            if self.walletPriceRequest?.request === request {
                self.finishWalletPrices(request, products: [])
            } else if self.productsRequest === request {
                let reply = self.productsReply
                self.productsReply = nil
                self.productsRequest = nil
                reply?.resume(throwing: Issue.unavailable)
            } else if self.receiptRequest === request {
                let reply = self.receiptReply
                self.receiptReply = nil
                self.receiptRequest = nil
                reply?.resume(throwing: Issue.receipt)
            }
        }
    }
}
