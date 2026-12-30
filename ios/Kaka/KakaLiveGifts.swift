import CoreFoundation
import Foundation

@MainActor
final class KakaLiveGifts {
    static let shared = KakaLiveGifts()

    enum Failure: String, Error {
        case unavailable = "gift-unavailable"
        case refresh = "gift-refresh"
        case busy = "gift-busy"
        case balance = "gift-balance"
    }

    typealias Audience = @MainActor (Int64?, String?) -> Bool

    private struct Host: Equatable {
        let id: Int64
        let relay: String
        let channel: String
        let name: String
    }

    private struct Gift: Equatable {
        let id: Int64
        let name: String
        let cost: Decimal
        let image: String
    }

    private struct Duel: Equatable {
        let id: String
        let opponent: Int64
        let channel: String
    }

    private struct Offer {
        let session: UUID
        let room: Int64
        let host: Host
        let gifts: [Gift]
        let balance: Decimal
        let duel: Duel?
        let expires: Date
    }

    private var offer: Offer?
    fileprivate static var checkoutActive = false

    func preview(roomID: Int64, session: UUID, isAudience: Audience) async throws -> Data {
        guard roomID > 0, isAudience(nil, nil) else { throw Failure.unavailable }
        let current = try await quote(roomID: roomID, session: session, isAudience: isAudience)
        return try catalogPayload(current)
    }

    func perform(operation: String, roomID: Int64, giftID: Int64?, quantity: Int, session: UUID,
                 isAudience: @escaping Audience) async throws -> Data {
        guard !Self.checkoutActive else { throw Failure.busy }
        guard roomID > 0, isAudience(nil, nil) else { throw Failure.unavailable }
        Self.checkoutActive = true
        defer { Self.checkoutActive = false }

        switch operation {
        case "gift.catalog" where giftID == nil:
            offer = nil
            let current = try await quote(roomID: roomID, session: session, isAudience: isAudience)
            offer = current
            return try catalogPayload(current)
        case "gift.send":
            guard (1...9_999).contains(quantity), let giftID, let previous = offer,
                  previous.session == session, previous.room == roomID,
                  previous.expires > Date(), let chosen = previous.gifts.first(where: { $0.id == giftID }),
                  isAudience(previous.host.id, previous.host.channel) else { throw Failure.refresh }
            offer = nil
            let latest = try await quote(roomID: roomID, session: session, isAudience: isAudience)
            guard latest.host == previous.host, latest.duel == previous.duel,
                  let current = latest.gifts.first(where: { $0.id == giftID }),
                  current.name == chosen.name, current.cost == chosen.cost else { throw Failure.refresh }
            guard latest.balance >= current.cost * Decimal(quantity) else { throw Failure.balance }
            return try await send(current, quantity: quantity, room: latest, isAudience: isAudience)
        default:
            throw Failure.unavailable
        }
    }

    private func catalogPayload(_ offer: Offer) throws -> Data {
        let gifts: [[String: Any]] = offer.gifts.map { gift in
            ["id": String(gift.id), "name": gift.name, "cost": Self.display(gift.cost),
             "image": gift.image, "available": offer.balance >= gift.cost]
        }
        return try KakaRemoteClient.json(["host": offer.host.name, "gifts": gifts,
                                          "balance": Self.display(offer.balance)])
    }

    private func quote(roomID: Int64, session: UUID, isAudience: Audience) async throws -> Offer {
        let payer = try await KakaAccountStore.shared.remoteUserID(session: session)
        let data = try await request("/_v2/discover/live/room/get", fields: ["roomId": roomID], session: session)
        let result = try KakaRemoteClient.object(data)
        let room = (result["detail"] as? [String: Any]).flatMap {
            Self.identifier($0, ["roomId", "id"]) == roomID ? $0 : nil
        } ?? result
        guard Self.identifier(room, ["roomId", "id"]) == roomID else { throw Failure.unavailable }
        let rawDuel = result["pkStatus"] ?? room["pkStatus"]
        let phase = rawDuel == nil || rawDuel is NSNull ? 0 : KakaRemoteClient.userID(rawDuel)
        guard let phase, phase >= 0,
              ![room["alive"], result["alive"]].contains(where: { Self.flag($0) == false }) else {
            throw Failure.unavailable
        }
        let anchor = (room["anchor"] as? [String: Any]) ?? (room["anchorInfo"] as? [String: Any])
        let rawHost = anchor ?? room
        let nested = (rawHost["detail"] as? [String: Any]) ?? (rawHost["profile"] as? [String: Any])
            ?? (rawHost["user"] as? [String: Any]) ?? anchor
        let profile = nested ?? room
        let owner = Self.identifier(room, ["userId"])
        let account = nested.flatMap { Self.identifier($0, ["userId", "id"]) }
        guard let hostID = account ?? owner, hostID != payer, owner == nil || hostID == owner else {
            throw Failure.unavailable
        }
        let channel = Self.first(room, ["agoraChannelId", "channelId"])
        let relay = Self.first(profile, ["yxAccid"])
        let name = Self.first(profile, ["nickname", "nickName"])
        guard !channel.isEmpty, !relay.isEmpty, !name.isEmpty,
              isAudience(hostID, channel) else { throw Failure.unavailable }

        let catalogData = try await request("/_v2/gift/list-v4", fields: ["scene": "LIVE", "anchorId": hostID],
                                            session: session)
        let catalog = try KakaRemoteClient.object(catalogData)
        guard isAudience(hostID, channel) else { throw Failure.unavailable }
        let identity = Host(id: hostID, relay: relay, channel: channel, name: name)
        let gifts = Self.gifts(in: catalog)
        let balance: Decimal
        if let amount = Self.number(catalog["userDiamond"]), amount >= 0 {
            balance = amount
        } else {
            balance = try await wallet(session: session)
        }
        let duel = try await duelContext(phase: phase, roomID: roomID, host: identity, session: session)
        guard isAudience(hostID, channel) else { throw Failure.unavailable }
        return Offer(session: session, room: roomID, host: identity, gifts: gifts, balance: balance,
                     duel: duel, expires: Date().addingTimeInterval(120))
    }

    private func duelContext(phase: Int64, roomID: Int64, host: Host, session: UUID) async throws -> Duel? {
        guard phase > 0 else { return nil }
        guard let match = try await KakaRealtimeMedia.LiveDuel.current(roomID: roomID, hostID: host.id,
                                                                      channel: host.channel, session: session) else { return nil }
        guard !match.id.isEmpty, match.id.utf8.count <= 128,
              match.id.rangeOfCharacter(from: .controlCharacters) == nil else { throw Failure.refresh }
        return Duel(id: match.id, opponent: Int64(match.opponent), channel: match.channel)
    }

    private func send(_ gift: Gift, quantity: Int, room: Offer, isAudience: Audience) async throws -> Data {
        guard isAudience(room.host.id, room.host.channel) else { throw Failure.unavailable }
        let status: String
        var receiptBalance: Decimal?
        do {
            let data = try await request("/_v2/discover/live/gift/send", fields: [
                "roomId": room.room, "anchorYxAccid": room.host.relay, "pkState": room.duel == nil ? 0 : 1,
                "giftId": gift.id, "num": quantity
            ], session: room.session)
            let receipt = try KakaRemoteClient.object(data)
            if Self.flag(receipt["success"]) == true {
                status = "sent"
                receiptBalance = Self.number(receipt["newBalance"] ?? receipt["userDiamond"] ?? receipt["diamond"])
            } else {
                status = Self.flag(receipt["success"]) == false ? "declined" : "uncertain"
            }
        } catch let sessionError as KakaAccountStore.Failure where sessionError == .expired || sessionError == .sessionChanged {
            throw sessionError
        } catch {
            status = "uncertain"
        }
        var result: [String: Any] = ["status": status]
        let refreshed = try? await wallet(session: room.session)
        if let balance = receiptBalance ?? refreshed, balance >= 0 {
            result["balance"] = Self.display(balance)
        }
        return try KakaRemoteClient.json(result)
    }

    private func wallet(session: UUID) async throws -> Decimal {
        let data = try await request("/_v2/user/info", fields: [:], session: session)
        let profile = try KakaRemoteClient.object(data)
        guard let amount = Self.number(profile["diamondNum"]), amount >= 0 else { throw Failure.balance }
        return amount
    }

    private func request(_ path: String, fields: [String: Any], session: UUID) async throws -> Data {
        let body = try KakaRemoteClient.json(fields)
        return try await KakaAccountStore.shared.call(path: path, body: body, session: session)
    }

    private static func gifts(in catalog: [String: Any]) -> [Gift] {
        guard let sections = catalog["tabs"] as? [[String: Any]] else { return [] }
        let summary = catalog["info"] as? [String: Any]
        let level = KakaRemoteClient.userID(summary?["level"]) ?? 0
        var seen = Set<Int64>()
        var result: [Gift] = []
        for section in sections.prefix(40) {
            let category = first(section, ["tabCode", "category"])
            guard ordinary(category), ordinary(first(section, ["tabName"])),
                  let entries = section["gifts"] as? [[String: Any]] else { continue }
            for entry in entries.prefix(100) {
                let genre = first(entry, ["category", "tabCode"])
                guard let id = identifier(entry, ["giftId", "id"]),
                      let cost = number(entry["giftPrice"] ?? entry["price"] ?? entry["diamond"]), cost >= 0,
                      ordinary(genre), flag(entry["vaild"]) == true, flag(entry["guardianOnly"]) != true,
                      !KakaLiveGifts.isRandomReward(entry),
                      (KakaRemoteClient.userID(entry["guardianLevel"]) ?? 0) <= 0 else { continue }
                let badges = ["EXCLUSIVE", "VIP", "SVIP"]
                let gated = badges.contains(genre.uppercased()) || badges.contains(category.uppercased())
                let minimum = KakaRemoteClient.userID(entry["level"] ?? entry["unlockLevel"]) ?? 0
                if gated && (flag(entry["unlock"]) != true || level < minimum) { continue }
                let scope = first(entry, ["giftShowRang"]).split(separator: ",").map {
                    $0.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                }
                if !scope.isEmpty && !scope.contains("1") && !scope.contains("LIVE_ROOM_BOTTOM") { continue }
                let label = first(entry, ["name", "marquee"])
                guard !label.isEmpty, seen.insert(id).inserted else { continue }
                let art = first(entry, ["giftSmallImg", "giftIcon", "giftImg", "icon", "url"])
                result.append(Gift(id: id, name: VavaEnglish.gift(label, id: id), cost: cost, image: art))
                if result.count >= 100 { return result }
            }
        }
        return result
    }

    fileprivate static func first(_ fields: [String: Any], _ aliases: [String]) -> String {
        for name in aliases {
            if let value = fields[name] as? String, !value.isEmpty { return value }
        }
        return ""
    }

    fileprivate static func identifier(_ fields: [String: Any], _ aliases: [String]) -> Int64? {
        for name in aliases {
            if let id = KakaRemoteClient.userID(fields[name]), id > 0 { return id }
        }
        return nil
    }

    fileprivate static func flag(_ value: Any?) -> Bool? {
        if let text = value as? String {
            switch text.lowercased() {
            case "true", "1": return true
            case "false", "0": return false
            default: return nil
            }
        }
        if let number = value as? NSNumber {
            if number == 1 { return true }
            if number == 0 { return false }
        }
        return nil
    }

    static func number(_ value: Any?) -> Decimal? {
        let text: String
        if let value = value as? String {
            text = value
        } else if let value = value as? NSNumber, CFGetTypeID(value) != CFBooleanGetTypeID() {
            text = value.stringValue
        } else {
            return nil
        }
        guard text.range(of: #"^[0-9]+(?:\.[0-9]+)?$"#, options: .regularExpression) != nil else { return nil }
        return Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))
    }

    static func isRandomReward(_ fields: [String: Any]) -> Bool {
        if (KakaRemoteClient.userID(fields["mysteryBoxConfigId"]) ?? 0) != 0 ||
            flag(fields["mysteryBoxFlag"]) == true || flag(fields["luckyGift"]) == true { return true }
        return ["category", "tabCode", "tabName", "catalogSection"].contains {
            randomCategory(fields[$0] as? String ?? "")
        }
    }

    private static func randomCategory(_ value: String) -> Bool {
        let tag = value.lowercased().filter { $0.isLetter || $0.isNumber }
        return ["lucky", "luckygift", "luckygifts", "mysterybox", "mysteryboxes", "blindbox",
                "\u{5E78}\u{8FD0}\u{793C}\u{7269}", "\u{76F2}\u{76D2}"].contains(tag)
    }

    fileprivate static func ordinary(_ value: String) -> Bool {
        let tag = value.folding(options: [.diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .lowercased().filter { $0.isLetter || $0.isNumber }
        return !randomCategory(tag) && !["guardian", "guardiangift", "named", "namegift", "namedgift"].contains(tag)
    }

    static func display(_ number: Decimal) -> String { NSDecimalNumber(decimal: number).stringValue }
}

@MainActor
enum KakaPeerGifts {
    struct Gift: Identifiable, Equatable {
        let id: Int64
        let name: String
        let cost: Decimal
        let image: URL?
        let effect: URL?
        fileprivate let eligibility: [String]
    }

    struct Catalog {
        let gifts: [Gift]
        let balance: Decimal
    }

    enum Destination {
        case message(account: String)

        var scene: String {
            switch self {
            case .message: return "IM"
            }
        }
    }

    static func catalog(scene: String, peerID: Int64, session: UUID,
                        stillValid: @MainActor () -> Bool) async throws -> Catalog {
        guard scene == "IM", peerID > 0, stillValid() else { throw KakaLiveGifts.Failure.unavailable }
        let payer = try await KakaAccountStore.shared.remoteUserID(session: session)
        guard peerID != payer, stillValid() else { throw KakaLiveGifts.Failure.unavailable }
        let payload = try await request("/_v2/gift/list-v3", fields: ["scene": scene, "anchorId": peerID],
                                        session: session)
        let info = payload["info"] as? [String: Any]
        let level = KakaRemoteClient.userID(info?["level"]) ?? 0
        let balance: Decimal
        if let value = KakaLiveGifts.number(payload["userDiamond"] ?? info?["draft"]) {
            balance = value
        } else {
            balance = try await wallet(session: session)
        }
        try Task.checkCancellation()
        guard stillValid() else { throw KakaLiveGifts.Failure.unavailable }
        let list = payload["giftList"] as? [String: Any]
        let rows = payload["giftList"] as? [[String: Any]]
            ?? ["rows", "records", "data"].lazy.compactMap { list?[$0] as? [[String: Any]] }.first
            ?? []
        var seen = Set<Int64>()
        let gifts = rows.prefix(200).compactMap { row -> Gift? in
            let category = KakaLiveGifts.first(row, ["category", "tabCode", "catalogSection"])
            let minimumLevel = KakaRemoteClient.userID(row["level"] ?? row["unlockLevel"]) ?? 0
            let unlocked = KakaLiveGifts.flag(row["unlock"])
            let gated = ["EXCLUSIVE", "VIP", "SVIP"].contains(category.uppercased())
            guard let id = KakaLiveGifts.identifier(row, ["giftId", "id"]),
                  let cost = KakaLiveGifts.number(row["giftPrice"] ?? row["price"] ?? row["diamond"]),
                  KakaLiveGifts.ordinary(category), KakaLiveGifts.flag(row["vaild"]) == true,
                  KakaLiveGifts.flag(row["guardianOnly"]) != true,
                  !KakaLiveGifts.isRandomReward(row),
                  (KakaRemoteClient.userID(row["guardianLevel"]) ?? 0) <= 0,
                  !gated || (unlocked == true && level >= minimumLevel) else { return nil }
            let name = KakaLiveGifts.first(row, ["name", "marquee"]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, name.utf8.count <= 240, seen.insert(id).inserted else { return nil }
            let art = KakaLiveGifts.first(row, ["giftSmallImg", "giftIcon", "giftImg", "icon", "url"])
            let image = URL(string: art).flatMap { url in
                url.scheme?.lowercased() == "https" && url.host != nil && url.user == nil && url.password == nil ? url : nil
            }
            let effectURLs = ["giftSvga", "giftAnimation", "animUrl", "svgaUrl", "mp4Url", "giftImg"]
                .compactMap { key -> URL? in
                    guard let source = row[key] as? String, source.utf8.count <= 2_048 else { return nil }
                    return URL(string: source)
                }
            let effect = KakaRoomGiftEffects.preferredURL(effectURLs)
            return Gift(id: id, name: VavaEnglish.gift(name, id: id), cost: cost, image: image, effect: effect,
                        eligibility: [category, String(minimumLevel), unlocked.map { String($0) } ?? ""])
        }
        return Catalog(gifts: gifts, balance: balance)
    }

    static func send(_ gift: Gift, quantity: Int, destination: Destination, peerID: Int64, session: UUID,
                     stillValid: @MainActor () -> Bool) async throws -> KakaVoiceGifts.Delivery {
        guard !KakaLiveGifts.checkoutActive else { throw KakaLiveGifts.Failure.busy }
        guard (1...9_999).contains(quantity), stillValid() else { throw KakaLiveGifts.Failure.unavailable }
        KakaLiveGifts.checkoutActive = true
        defer { KakaLiveGifts.checkoutActive = false }
        let path: String
        let routing: [String: Any]
        let peer: String
        switch destination {
        case .message(let account):
            path = "/_v2/discover/im/gift/send"
            routing = ["yxAccid": account, "channelId": ""]
            peer = account
        }
        let identity = try await KakaAccountStore.shared.roomMessagingIdentity(session: session)
        guard !peer.isEmpty, peer.utf8.count <= 128, peer != identity.account else { throw KakaLiveGifts.Failure.unavailable }
        let latest = try await catalog(scene: destination.scene, peerID: peerID, session: session, stillValid: stillValid)
        guard let offered = latest.gifts.first(where: { $0.id == gift.id }),
              gift.name == offered.name, gift.cost == offered.cost, gift.eligibility == offered.eligibility else {
            throw KakaLiveGifts.Failure.refresh
        }
        let total = offered.cost * Decimal(quantity)
        guard !total.isNaN else { throw KakaLiveGifts.Failure.refresh }
        let balance = try await wallet(session: session)
        guard balance >= total else { throw KakaLiveGifts.Failure.balance }
        try Task.checkCancellation()
        guard stillValid() else { throw KakaLiveGifts.Failure.unavailable }
        var fields = routing
        fields["giftId"] = offered.id
        fields["num"] = quantity
        do {
            let receipt = try await request(path, fields: fields, session: session)
            guard let acknowledged = KakaLiveGifts.flag(receipt["success"]) else { return .uncertain }
            guard acknowledged else { return .declined }
            if let refreshed = KakaLiveGifts.number(receipt["newBalance"] ?? receipt["userDiamond"] ?? receipt["diamond"]) {
                return .sent(balance: refreshed)
            }
            return .sent(balance: try? await wallet(session: session))
        } catch {
            return .uncertain
        }
    }

    private static func wallet(session: UUID) async throws -> Decimal {
        let fields = try await request("/_v2/user/info", fields: [:], session: session)
        guard let value = KakaLiveGifts.number(fields["diamondNum"]) else { throw KakaLiveGifts.Failure.balance }
        return value
    }

    private static func request(_ path: String, fields: [String: Any], session: UUID) async throws -> [String: Any] {
        let data = try await KakaAccountStore.shared.call(path: path, body: try KakaRemoteClient.json(fields), session: session)
        return try KakaRemoteClient.object(data)
    }
}

@MainActor
enum KakaVoiceGifts {
    static let recipientLimit = 20
    static let quantityLimit = 9_999

    struct Recipient: Identifiable {
        let id: Int64
        let account: String
        let name: String
        let portrait: URL?
    }

    struct Gift: Identifiable {
        let id: Int64
        let name: String
        let cost: Decimal
        let image: URL?
        fileprivate let eligibility: [String]
    }

    struct Category: Identifiable {
        let id: Int
        let name: String
        let preferred: Bool
        let gifts: [Gift]
    }

    struct Catalog {
        let categories: [Category]
        let quantities: [Int]
        let balance: Decimal
    }

    enum Delivery {
        case sent(balance: Decimal?)
        case declined
        case uncertain
    }

    enum Failure: LocalizedError {
        case changedRecipients
        case unavailable

        var errorDescription: String? {
            switch self {
            case .changedRecipients: return "People on mic have changed. Refresh to choose recipients again."
            case .unavailable: return "Gifts are unavailable in this voice room."
            }
        }
    }

    static func catalog(roomID: Int64, session: UUID, isAudience: @MainActor () -> Bool) async throws -> Catalog {
        guard roomID > 0, isAudience() else { throw Failure.unavailable }
        let data = try await request("gift/getPartyRoomGift", fields: ["roomId": roomID, "apiVersion": 2, "showType": "0", "showMysteryBox": false], session: session)
        let payload = try KakaRemoteClient.object(data)
        let walletInfo = payload["info"] as? [String: Any]
        let balance: Decimal
        if let amount = KakaLiveGifts.number(payload["userDiamond"] ?? walletInfo?["draft"]) {
            balance = amount
        } else {
            let wallet = try await KakaAccountStore.shared.call(path: "/_v2/user/info", body: Data("{}".utf8), session: session)
            guard let amount = KakaLiveGifts.number(try KakaRemoteClient.object(wallet)["diamondNum"]) else {
                throw Failure.unavailable
            }
            balance = amount
        }
        guard isAudience() else { throw Failure.unavailable }
        try Task.checkCancellation()
        var quantities: Set<Int> = [1]
        for value in (payload["sendGiftConfig"] as? [Any] ?? []).prefix(40) {
            if let amount = KakaRemoteClient.userID(value), (1...Int64(quantityLimit)).contains(amount) {
                quantities.insert(Int(amount))
            }
        }
        return Catalog(categories: categories(payload), quantities: quantities.sorted(), balance: balance)
    }

    static func send(_ gift: Gift, quantity: Int, recipients: [Recipient], roomID: Int64, session: UUID,
                     media: KakaRealtimeMedia, isAudience: @MainActor () -> Bool) async throws -> Delivery {
        guard !KakaLiveGifts.checkoutActive else { throw KakaLiveGifts.Failure.busy }
        guard (1...quantityLimit).contains(quantity), !recipients.isEmpty, recipients.count <= recipientLimit,
              Set(recipients.map(\.id)).count == recipients.count,
              Set(recipients.map(\.account)).count == recipients.count else { throw Failure.changedRecipients }
        KakaLiveGifts.checkoutActive = true
        defer { KakaLiveGifts.checkoutActive = false }

        let latest = try await catalog(roomID: roomID, session: session, isAudience: isAudience)
        guard let offered = latest.categories.lazy.flatMap(\.gifts).first(where: { $0.id == gift.id }),
              offered.name == gift.name, offered.cost == gift.cost,
              offered.eligibility == gift.eligibility else { throw KakaLiveGifts.Failure.refresh }
        guard latest.balance >= offered.cost * Decimal(quantity * recipients.count) else { throw KakaLiveGifts.Failure.balance }
        let available = try await media.voiceGiftRecipients(roomID: roomID, session: session)
        guard recipients.allSatisfy({ selected in available.contains { $0.id == selected.id && $0.account == selected.account } }) else {
            throw Failure.changedRecipients
        }
        guard isAudience() else { throw Failure.unavailable }
        try Task.checkCancellation()

        do {
            let data = try await request("gift/sendGift", fields: ["roomId": roomID, "giftId": offered.id,
                                                                  "scene": "PARTY_ROOM", "num": quantity, "yxAccidList": recipients.map(\.account)], session: session)
            let payload = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
            guard let receipt = payload as? [String: Any] else { return .uncertain }
            if let success = receipt["success"] {
                guard let acknowledged = KakaLiveGifts.flag(success) else { return .uncertain }
                guard acknowledged else { return .declined }
            }
            let balance = KakaLiveGifts.number(receipt["newBalance"] ?? receipt["userDiamond"] ?? receipt["diamond"])
            guard balance != nil || KakaLiveGifts.flag(receipt["success"]) == true else { return .uncertain }
            return .sent(balance: balance)
        } catch {
            return .uncertain
        }
    }

    private static func categories(_ payload: [String: Any]) -> [Category] {
        var seen = Set<Int64>()
        let tabs = payload["tabs"] as? [[String: Any]] ?? []
        let groups = tabs.isEmpty ? (payload["giftInfoDtoList"] as? [[String: Any]] ?? []) : tabs
        return groups.prefix(40).enumerated().compactMap { id, group in
            let code = KakaLiveGifts.first(group, ["tabCode", "category"])
            let title = KakaLiveGifts.first(group, ["tabName"])
            guard KakaLiveGifts.ordinary(code), KakaLiveGifts.ordinary(title) else { return nil }
            let items = group["gifts"] as? [[String: Any]] ?? group["giftVoList"] as? [[String: Any]] ?? []
            let gifts: [Gift] = items.prefix(100).compactMap { entry in
                let category = KakaLiveGifts.first(entry, ["category"])
                let name = KakaLiveGifts.first(entry, ["giftName", "name"]).trimmingCharacters(in: .whitespacesAndNewlines)
                guard let giftID = KakaLiveGifts.identifier(entry, ["giftId", "id"]), !name.isEmpty,
                      let price = KakaLiveGifts.number(entry["giftPrice"] ?? entry["price"] ?? entry["diamond"]),
                      !KakaLiveGifts.isRandomReward(entry),
                      KakaLiveGifts.ordinary(category), KakaLiveGifts.flag(entry["guardianOnly"]) != true,
                      (KakaRemoteClient.userID(entry["guardianLevel"]) ?? 0) == 0,
                      KakaLiveGifts.flag(entry["vaild"]) != false, KakaLiveGifts.flag(entry["unlock"]) != false,
                      seen.insert(giftID).inserted else { return nil }
                let image = KakaLiveGifts.first(entry, ["giftSmallImg", "giftIcon", "giftImg", "icon", "url"])
                let eligibility = [code, category, KakaLiveGifts.first(entry, ["tabCode"]),
                                   KakaLiveGifts.flag(entry["vaild"]).map { String($0) } ?? "",
                                   KakaLiveGifts.flag(entry["unlock"]).map { String($0) } ?? ""]
                return Gift(id: giftID, name: VavaEnglish.gift(String(name.prefix(100)), id: giftID), cost: price, image: URL(string: image), eligibility: eligibility)
            }
            guard !gifts.isEmpty else { return nil }
            return Category(id: id, name: title.isEmpty || VavaEnglish.containsHan(title) ? "Gifts" : String(title.prefix(50)),
                            preferred: KakaLiveGifts.flag(group["isDefault"]) == true, gifts: gifts)
        }
    }

    private static func request(_ action: String, fields: [String: Any], session: UUID) async throws -> Data {
        try await KakaAccountStore.shared.call(path: "/_v2/party/" + action,
                                               body: KakaRemoteClient.json(fields), session: session)
    }
}
