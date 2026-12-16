import Foundation
import Security
@preconcurrency import StoreKit

@MainActor
final class KakaCommerce: NSObject {
    static let shared = KakaCommerce()

    private enum Issue: String, LocalizedError {
        case unavailable = "Purchases are unavailable."
        case busy = "Please wait for the current purchase."
        case response = "The store could not confirm this request."
        case storage = "Purchase records could not be saved on this device."
        case receipt = "The App Store receipt is unavailable."

        var errorDescription: String? { rawValue }
    }

    private enum Status: String {
        case idle, apple, deferred, verifying, pending, complete, failed, cancelled, restoring, restored, wrongAccount
    }

    private struct Buyer: Equatable {
        let session: UUID
        let account: Int64
        let scope: String
    }

    private struct Pack {
        let product: SKProduct
        let channelID: Int64
        let channel: String
    }

    enum OfferKind: Int {
        case vip = 1, rebate = 2, chatBoost = 3, welcome = 4
    }

    // Bound to one buyer, server channel and StoreKit price. Never put these in
    // the diamond catalog, even if two templates happen to use the same SKU.
    struct MemberOffer: Identifiable {
        let id: String
        let price: String
        let title: String
        fileprivate let kind: OfferKind
        fileprivate let session: UUID
        fileprivate let product: SKProduct
        fileprivate let channelID: Int64
        fileprivate let method: String
    }

    enum Checkout { case waiting, cancelled, failed, approved, pending }

    struct RoomOffer {
        let level: Int64
        let diamonds: Int64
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
        var transaction: String?
        var receiptAccepted = false
        var credited = false

        func belongs(to buyer: Buyer) -> Bool {
            buyer.account == account && buyer.scope == scope
        }
    }

    private var stoppedOrders: [String: Checkout] = [:]
    private var buyer: Buyer?
    private var offers: [String: Pack] = [:]
    private var status = Status.idle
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
            status = .idle
            offers.removeAll()
            lastRecovery = .distantPast
        }
        return current
    }

    func perform(_ operation: String, productID: String?, session: UUID) async throws -> Data {
        let current = try await activate(session: session)
        let view: [String: Any]
        switch operation {
        case "commerce.catalog":
            view = try await catalog(current)
            checkUnfinished(current)
        case "commerce.purchase":
            guard let productID else { throw Issue.unavailable }
            guard let pack = offers[productID] else { throw Issue.unavailable }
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
            view = ["balance": NSDecimalNumber(decimal: balance).stringValue, "purchaseState": status.rawValue]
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

    private func catalog(_ current: Buyer) async throws -> [String: Any] {
        guard productsReply == nil else { throw Issue.busy }
        offers.removeAll()
        let response = try await request("/_v2/pay/rechargeList", buyer: current)
        guard let rows = Self.rows(response) else { throw Issue.response }
        let eligible = rows.prefix(128).compactMap { row -> (id: String, channel: [String: Any], diamonds: Int64, bonus: Int64, firstBonus: Int64, recommended: Bool)? in
            guard let id = row["batchNo"] as? String, !id.isEmpty, id.utf8.count <= 255,
                  let channels = row["channels"] as? [[String: Any]],
                  let channel = Self.appleChannel(channels),
                  let diamonds = Self.integer(row["diamondNum"]), diamonds > 0 else { return nil }
            let bonus = max(0, Self.integer(row["giveDiamondNum"]) ?? 0)
            let firstBonus = Self.flag(row["bought"]) ? 0 : max(0, Self.integer(row["firstChargeGive"]) ?? 0)
            return (id, channel, diamonds, bonus, firstBonus, Self.flag(row["recommend"]))
        }
        // Do not associate an App Store product with an ambiguous server tier.
        let groups = Dictionary(grouping: eligible, by: \.id)
        let tiers = eligible.filter { groups[$0.id]?.count == 1 }
        let ids = Set(tiers.map(\.id))
        let products: [SKProduct]
        do { products = try await lookup(ids) }
        catch Issue.unavailable { products = [] }
        try Task.checkCancellation()
        try await ensureCurrent(current)
        let favorite = try? await KakaV2API(session: current.session).payCommonRecharge()
        try Task.checkCancellation()
        try await ensureCurrent(current)
        let commonID = favorite?.matched == true ? favorite?.sku?.batchNo : nil
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        let allowed = SKPaymentQueue.canMakePayments()
        var confirmed: [String: Pack] = [:]
        var packs: [[String: Any]] = tiers.map { row in
            // Quantities come from V2. A purchase always needs a matching one-time
            // StoreKit product and its localized price. Never guess a currency.
            var price = ""
            if let product = products.first(where: { $0.productIdentifier == row.id }),
               product.subscriptionPeriod == nil, product.price.compare(NSDecimalNumber.zero) == .orderedDescending,
               let channelID = Self.integer(row.channel["id"]), channelID > 0 {
                formatter.locale = product.priceLocale
                if let localized = formatter.string(from: product.price), !localized.isEmpty {
                    price = localized
                    confirmed[row.id] = Pack(product: product, channelID: channelID,
                                             channel: Self.text(row.channel["payMethodType"]))
                }
            }
            return ["id": row.id, "diamonds": String(row.diamonds), "bonus": String(row.bonus),
                    "firstBonus": String(row.firstBonus), "recommended": row.recommended,
                    "common": row.id == commonID, "price": price, "available": allowed && !price.isEmpty]
        }
        offers = confirmed
        if let id = commonID, let i = packs.firstIndex(where: { ($0["id"] as? String) == id && confirmed[id] != nil }) {
            let first = packs.remove(at: i)
            packs.insert(first, at: 0)
        }
        return ["packs": packs, "missingAppleProducts": ids.subtracting(offers.keys).count,
                "paymentsAllowed": allowed]
    }

    // The Party recommendation is a single, level-specific diamond pack. It must not
    // replace the wallet catalog or reuse a previously selected membership product.
    func roomOffer(level: Int64, session: UUID) async throws -> RoomOffer {
        guard level > 0, SKPaymentQueue.canMakePayments() else { throw Issue.unavailable }
        let current = try await activate(session: session)
        let reply = try await KakaV2API(session: session).payPartyRoomRecharge(roomTempLevel: String(level))
        guard let rows = reply.rows, rows.count == 1, let row = rows.first,
              let id = row.batchNo, !id.isEmpty, id.utf8.count <= 255,
              let diamonds = row.diamondNum, diamonds > 0,
              let channels = (row.raw as? [String: Any])?["channels"] as? [[String: Any]],
              let channel = Self.appleChannel(channels), let key = Self.integer(channel["id"]), key > 0
        else { throw Issue.unavailable }
        try await ensureCurrent(current)
        let products = try await lookup([id])
        try await ensureCurrent(current)
        guard products.count == 1, let product = products.first, product.productIdentifier == id,
              product.subscriptionPeriod == nil else { throw Issue.unavailable }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = product.priceLocale
        guard let price = formatter.string(from: product.price) else { throw Issue.unavailable }
        return RoomOffer(level: level, diamonds: diamonds, price: price, session: session,
                         product: product, channelID: key, method: Self.text(channel["payMethodType"]))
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
              updated.diamonds == offer.diamonds else { throw Issue.unavailable }
        let pack = Pack(product: updated.product, channelID: updated.channelID, channel: updated.method)
        return try await startOrder(pack, flag: 0, buyer: current)
    }

    private static func candidate(_ row: [String: Any], kind: OfferKind) -> (String, Int64, String)? {
        if kind == .welcome && integer(row["tierStatus"]) != 1 { return nil }
        if kind == .rebate && flag(row["purchased"]) { return nil }
        if kind == .chatBoost && (!flag(row["signedToday"]) || flag(row["boostedToday"])) { return nil }
        guard let list = row["skuInfoList"], let channels = rows(list), let channel = appleChannel(channels),
              let key = integer(channel["id"]), key > 0 else { return nil }
        let id: String
        switch kind {
        case .vip, .rebate: id = text(row["batchNo"])
        case .welcome: id = text(row["productId"])
        case .chatBoost: id = text(row["productId"])
        }
        guard !id.isEmpty, id.utf8.count <= 255 else { return nil }
        return (id, key, text(channel["payMethodType"]))
    }

    func memberOffers(_ rows: [[String: Any]], kind: OfferKind, session: UUID) async throws -> [MemberOffer] {
        let current = try await activate(session: session)
        let candidates = rows.prefix(128).compactMap { Self.candidate($0, kind: kind) }
        guard !candidates.isEmpty, SKPaymentQueue.canMakePayments() else { return [] }
        let products = try await lookup(Set(candidates.map { $0.0 }))
        try await ensureCurrent(current)
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        return products.compactMap { product in
            let matches = candidates.filter { $0.0 == product.productIdentifier }
            guard matches.count == 1, let config = matches.first, product.subscriptionPeriod == nil else { return nil }
            formatter.locale = product.priceLocale
            guard let price = formatter.string(from: product.price) else { return nil }
            return MemberOffer(id: config.0, price: price, title: product.localizedTitle, kind: kind,
                               session: session, product: product, channelID: config.1, method: config.2)
        }
    }

    func purchase(_ offer: MemberOffer, session: UUID) async throws -> String {
        guard session == offer.session else { throw Issue.unavailable }
        let current = try await activate(session: session)
        // Refresh eligibility just before creating the order, including single-purchase offers.
        let api = KakaV2API(session: session)
        let rows: [[String: Any]]
        switch offer.kind {
        case .vip:
            rows = try await api.vipPackages().skuList?.compactMap { $0.raw as? [String: Any] } ?? []
        case .rebate:
            rows = try await api.rebateInvestPlans().rows?.compactMap { $0.raw as? [String: Any] } ?? []
        case .chatBoost:
            let sign = try await api.chatcardSigninInfo()
            rows = [try dictionary(sign.raw)]
        case .welcome:
            let info = try await api.firstPackGetEntryInfo()
            guard info.enabled == true, info.show == true, info.bought != true else { throw Issue.unavailable }
            let data = try dictionary(info.raw)
            rows = Self.rows(data["tiers"] ?? NSNull()) ?? []
        }
        try await ensureCurrent(current)
        let candidates = rows.compactMap { Self.candidate($0, kind: offer.kind) }
        guard candidates.contains(where: { $0.0 == offer.id && $0.1 == offer.channelID && $0.2 == offer.method }) else {
            throw Issue.unavailable
        }
        let pack = Pack(product: offer.product, channelID: offer.channelID, channel: offer.method)
        return try await startOrder(pack, flag: offer.kind.rawValue, buyer: current)
    }

    func checkout(_ number: String, session: UUID) throws -> Checkout {
        guard let buyer, session == buyer.session, let order = try loadOrders().first(where: {
            $0.number == number && $0.belongs(to: buyer)
        }) else { throw Issue.unavailable }
        if order.credited { return .approved }
        if let stopped = stoppedOrders[number] { return stopped }
        if status == .pending && Date().timeIntervalSince(lastRecovery) >= 5 { checkUnfinished(buyer) }
        return order.transaction != nil || status == .deferred ? .pending : .waiting
    }

    private func startOrder(_ pack: Pack, flag: Int, buyer current: Buyer) async throws -> String {
        let productID = pack.product.productIdentifier
        guard !makingOrder, !restoring, status != .apple, status != .verifying else { throw Issue.busy }
        guard SKPaymentQueue.canMakePayments(), !Task.isCancelled else { throw Issue.unavailable }
        let queue = SKPaymentQueue.default()
        guard !queue.transactions.contains(where: { $0.payment.productIdentifier == productID && $0.transactionState != .failed }) else {
            throw Issue.busy
        }
        _ = try loadOrders()
        makingOrder = true
        defer { makingOrder = false }
        let result = try dictionary(await request("/_v2/pay/createOrder", [
            "vipFlag": flag, "skuInfoId": pack.channelID, "productId": productID,
            "paymentMethodType": pack.channel,
            "showType": 1
        ], buyer: current))
        guard let number = result["orderCode"] as? String, !number.isEmpty else { throw Issue.response }
        try await ensureCurrent(current)
        var orders = try loadOrders()
        guard !orders.contains(where: { $0.number == number }) else { throw Issue.response }
        orders.append(Order(number: number, account: current.account, scope: current.scope, productID: productID))
        try saveOrders(orders)
        let payment = SKMutablePayment(product: pack.product)
        payment.applicationUsername = number
        status = .apple
        queue.add(payment)
        return number
    }

    private func checkUnfinished(_ current: Buyer, mayRefreshReceipt: Bool = false) {
        lastRecovery = Date()
        guard buyer == current else { return }
        let queue = SKPaymentQueue.default()
        observe(queue, transactions: queue.transactions, mayRefreshReceipt: mayRefreshReceipt)
    }

    private func settle(_ transaction: SKPaymentTransaction, buyer current: Buyer, mayRefreshReceipt: Bool) async {
        guard let id = transaction.transactionIdentifier, !id.isEmpty,
              creditChecks.insert(id).inserted else { return }
        defer { creditChecks.remove(id) }
        do {
            try await ensureCurrent(current)
            let originalOrder = transaction.payment.applicationUsername ?? transaction.original?.payment.applicationUsername
            let productID = transaction.payment.productIdentifier
            guard let association = try loadOrders().first(where: {
                $0.belongs(to: current) && $0.productID == productID && ($0.number == originalOrder || $0.transaction == id)
            }) else {
                status = .wrongAccount
                return
            }
            if !association.credited {
                status = .verifying
                let number = association.number
                let alreadyCredited = if association.transaction != nil {
                    try await creditConfirmed(order: number, buyer: current)
                } else {
                    false
                }
                try revise(number) { $0.transaction = id }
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
            status = .complete
            _ = try? await KakaV2API(session: current.session).paySpecialOfferReset()
        } catch {
            if buyer == current { status = .pending }
        }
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
        return try JSONDecoder().decode([Order].self, from: data)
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

    private func observe(_ queue: SKPaymentQueue, transactions: [SKPaymentTransaction], mayRefreshReceipt: Bool) {
        for transaction in transactions {
            switch transaction.transactionState {
            case .purchased, .restored:
                if let buyer { Task { await self.settle(transaction, buyer: buyer, mayRefreshReceipt: mayRefreshReceipt) } }
            case .failed:
                if let buyer, let number = transaction.payment.applicationUsername,
                   let orders = try? loadOrders(), orders.contains(where: { $0.number == number && $0.belongs(to: buyer) }) {
                    status = (transaction.error as? SKError)?.code == .paymentCancelled ? .cancelled : .failed
                    stoppedOrders[number] = status == .cancelled ? .cancelled : .failed
                }
                queue.finishTransaction(transaction)
            case .deferred, .purchasing:
                if let buyer, let number = transaction.payment.applicationUsername,
                   let orders = try? loadOrders(), orders.contains(where: { $0.number == number && $0.belongs(to: buyer) }) {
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
            if self.productsRequest === request {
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
