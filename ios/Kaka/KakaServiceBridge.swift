import Foundation

@MainActor
enum KakaServiceBridge {
    private struct Route {
        let path: String
        let required: Set<String>
        let optional: Set<String>

        init(_ path: String, _ required: Set<String> = [], optional: Set<String> = []) {
            self.path = path
            self.required = required
            self.optional = optional
        }

        func accepts(_ fields: Set<String>) -> Bool {
            required.isSubset(of: fields) && fields.isSubset(of: required.union(optional))
        }
    }

    private static let routes: [String: Route] = [
        "listLiveRooms": Route("/_v2/discover/live/list", ["currentPage", "pageSize", "isMiddleEast"]),
        "listLiveRoomsByRegion": Route("/_v2/discover/live/pool", ["currentPage", "pageSize", "isMiddleEast", "countryIds"]),
        "listLiveRegions": Route("/_v2/discover/country", ["type"]),
        "getLiveRoom": Route("/_v2/discover/live/room/get", ["roomId"]),
        "live.condition": Route("/_v2/live/room-status", ["channelId"]),
        "live.entryEffect": Route("/_v2/discover/live/openEffect", ["anchorUserId"]),
        "listVoiceRooms": Route("/_v2/party/room/list", ["pageSize", "version"],
                               optional: ["languageCode", "queryParam", "snapshotId", "offset"]),
        "voice.followed": Route("/_v2/party/room/followed/list", ["pageSize"], optional: ["offset"]),
        "voice.recent": Route("/_v2/party/room/recent/list", ["pageSize"], optional: ["offset"]),
        "voice.banners": Route("/_v2/party/room/homeBanner/list"),
        "voice.phrases": Route("/_v2/party/room/getQuickPhrases"),
        "voice.creation.types": Route("/_v2/party/room/getRoomTypeList"),
        "voice.creation.eligibility": Route("/_v2/party/room/getCreateRoomConditions"),
        "voice.creation.languages": Route("/_v2/party/room/language/list"),
        "voice.creation.backgrounds": Route("/_v2/party/room/v2/getBgImages"),
        "voice.creation.layouts": Route("/_v2/party/room/getRoomTempList", ["type"]),
        "voice.creation.ownedRoom": Route("/_v2/party/room/getMyRoomAndFamilyInfo"),
        "voice.creation.update": Route("/_v2/party/room/updateRoom",
                                      ["roomId", "roomName", "greetingMessage", "roomLanguage"],
                                      optional: ["roomAvatar", "roomType"]),
        "voice.creation.submit": Route("/_v2/party/room/create",
                                      ["roomName", "greetingMessage", "roomAvatar", "roomLanguage", "roomTempId"],
                                      optional: ["bgImgId", "roomType"]),
        "voice.management.role": Route("/_v2/party/room/getRoomInfoCard", ["roomId", "userId"]),
        "voice.management.announcement": Route("/_v2/party/room/getAnnouncement", ["roomId"]),
        "voice.management.setAnnouncement": Route("/_v2/party/room/editAnnouncement", ["roomId", "announcement"]),
        "voice.management.setLock": Route("/_v2/party/room/lockRoom", ["roomId", "lockRoomFlag"], optional: ["password"]),
        "voice.management.setSeatApproval": Route("/_v2/party/room/updateOnSeatEnable", ["roomId", "enable"]),
        "voice.management.setBackground": Route("/_v2/party/room/setBgImages", ["roomId", "bgImgId"]),
        "voice.management.seatQueue": Route("/_v2/party/seat/getQueueSeatList", ["roomId", "pageSize", "offset"]),
        "voice.management.approveSeat": Route("/_v2/party/seat/agreeSeat",
                                             ["roomId", "yxRoomId", "roomTempId", "targetUserId", "seatIndex", "operatorType"]),
        "voice.management.declineSeat": Route("/_v2/party/seat/refuseQueueSeat",
                                             ["roomId", "yxRoomId", "targetUserId"]),
        "voice.management.members": Route("/_v2/party/room/getViewers", ["roomId", "pageSize", "type"], optional: ["offset"]),
        "voice.management.blocklist": Route("/_v2/party/room/getKickOutBlacklist", ["roomId"]),
        "voice.management.administrator": Route("/_v2/party/room/setAdmin",
                                                ["roomId", "userId", "operationType"]),
        "voice.management.kick": Route("/_v2/party/room/kickOutRoom",
                                      ["roomId", "yxRoomId", "targetUserId", "seatIndex", "banType"]),
        "voice.management.unblock": Route("/_v2/party/room/removeKickOutBlacklist", ["roomId", "targetUserId"]),
        "voice.management.muteSeat": Route("/_v2/party/seat/prohibitSeat",
                                           ["roomId", "yxRoomId", "roomTempId", "seatIndex", "operatorType"]),
        "voice.management.setHostSeat": Route("/_v2/party/seat/setHostSeat",
                                              ["roomId", "yxRoomId", "roomTempId", "seatIndex"]),
        "voice.management.closeHostSeat": Route("/_v2/party/seat/closeHostSeat",
                                                ["roomId", "yxRoomId", "roomTempId", "seatIndex"]),
        "voice.management.lockSeat": Route("/_v2/party/seat/lockSeat",
                                           ["roomId", "yxRoomId", "roomTempId", "seatIndex", "operatorType"]),
        "voice.management.removeOccupant": Route("/_v2/party/seat/holdSeat",
                                                 ["roomId", "yxRoomId", "roomTempId", "seatIndex", "targetUserId", "operatorType"]),
        "voice.invitation.candidates": Route("/_v2/party/room/getRecommendInviteList", ["roomId", "pageSize"], optional: ["offset"]),
        "voice.invitation.send": Route("/_v2/party/room/inviteUserRoom", ["roomId", "inviteYxAccIds"]),
        "listFollowing": Route("/_v2/user/relations", ["type"]),
        "getHost": Route("/_v2/user/personalCard", ["userId"]),
        "getHostPortrait": Route("/_v2/anchor/detail", ["userId"]),
        "getHostPresence": Route("/_v2/anchor/batchQueryYxStatByUid", ["userIds"]),
        "setRelationship": Route("/_v2/user/followUser", ["followUserId", "followType"]),
        "reportUser": Route("/_v2/feedback/save", ["targetUserId", "feedbackType"], optional: ["roomId", "suggestion"]),
        "profile.read": Route("/_v2/user/info"),
        "profile.update": Route("/_v2/user/update", ["nickname", "signature"]),
        "support.faq": Route("/_v2/user/customer/problems"),
        "gift.backpack": Route("/_v2/gift/backpack/list", ["scene", "page", "pageSize"]),
        "ranking.directory": Route("/_v2/discover/home/rank", ["boardType", "period"]),
        "ranking.liveRoom": Route("/_v2/discover/live/rank", ["roomId", "rankType"]),
        "ranking.voice.honor": Route("/_v2/party/room/rank/getHonorRanks", ["roomId", "rankType"]),
        "ranking.voice.contribution": Route("/_v2/party/room/rank/getContributionRanks", ["roomId", "rankType"]),
        "ranking.voice.charm": Route("/_v2/party/room/rank/getCharmRanks", ["rankType"]),
        "ranking.voice.room": Route("/_v2/party/room/rank/getRoomRanks", ["rankType"]),
        "ranking.voice.wealth": Route("/_v2/party/room/rank/getUserRichRanks", ["rankType"]),
        "ranking.voice.family": Route("/_v2/party/room/rank/getPartyRichRanks", ["rankType"]),
        "audience.live": Route("/_v2/discover/live/audience", ["roomId"]),
        "directory.campaigns": Route("/_v2/home/banner/list", ["types"]),
        "directory.peopleSuggestions": Route("/_v2/discover/search/recommend", ["condition", "type", "pageNum", "pageSize"]),
        "directory.peopleSearch": Route("/_v2/discover/search", ["condition", "type", "pageNum", "pageSize"]),
        "directory.newHosts": Route("/_v2/discover/anchor/new", ["currentPage", "pageSize"], optional: ["countryIds"]),
        "live.wishlist": Route("/_v2/discover/live/wishlist", ["roomId"]),
    ]

    private static let commerceOperations: Set<String> = [
        "commerce.catalog", "commerce.purchase", "commerce.restore", "commerce.wallet",
        "commerce.rewards", "commerce.claimReward", "commerce.level",
    ]

    static func perform(operation: String, input: [String: Any], session: UUID) async throws -> Data {
        if commerceOperations.contains(operation) {
            let productID = input["productID"] as? String
            if operation == "commerce.purchase" {
                guard input.count == 1, let productID, !productID.isEmpty, productID.utf8.count <= 180 else {
                    throw KakaAccountStore.Failure.invalidInput
                }
            } else if !input.isEmpty {
                throw KakaAccountStore.Failure.invalidInput
            }
            return try await KakaCommerce.shared.perform(operation, productID: productID, session: session)
        }
        if operation == "verse.generate" {
            guard input.count == 5, let topic = input["topic"] as? String,
                  let style = input["style"] as? String, let bpm = input["bpm"] as? Int,
                  let length = input["length"] as? Int, let scheme = input["scheme"] as? String else {
                throw KakaAccountStore.Failure.invalidInput
            }
            let verse = KakaGroqVerse(topic: topic, style: style, bpm: bpm, length: length, scheme: scheme)
            return try await KakaAccountStore.shared.generateVerse(verse, session: session)
        }
        let route = routes[operation]
        if operation == "profile.update" {
            guard let name = input["nickname"] as? String, (1...24).contains(name.utf16.count),
                  !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  let bio = input["signature"] as? String, bio.utf16.count <= 120 else {
                throw KakaAccountStore.Failure.invalidInput
            }
        }
        if operation == "voice.creation.submit" || operation == "voice.creation.update" {
            guard let cover = (input["roomAvatar"] ?? "") as? String,
                  cover.isEmpty || KakaRoomFields.url(cover) != nil,
                  let name = input["roomName"] as? String, KakaVoiceRoomText.valid(name, limit: 20),
                  let greeting = input["greetingMessage"] as? String, KakaVoiceRoomText.valid(greeting, limit: 60),
                  let language = input["roomLanguage"] as? String, !language.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  language.utf8.count <= 64,
                  let id = KakaRemoteClient.userID(input[operation == "voice.creation.submit" ? "roomTempId" : "roomId"]), id > 0,
                  input["bgImgId"].map({ ($0 as? Int64 ?? 0) > 0 }) ?? true else {
                throw KakaAccountStore.Failure.invalidInput
            }
        }
        guard let route, route.accepts(Set(input.keys)), JSONSerialization.isValidJSONObject(input) else {
            throw KakaAccountStore.Failure.invalidInput
        }
        switch operation {
        case "getHostPortrait":
            guard let id = KakaRemoteClient.userID(input["userId"]), id > 0 else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "getHostPresence":
            guard let ids = input["userIds"] as? [Int64], ids.count == 1, let id = ids.first, id > 0 else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "live.condition":
            guard let channel = input["channelId"] as? String, (1...64).contains(channel.utf8.count),
                  channel.rangeOfCharacter(from: .controlCharacters) == nil else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "live.entryEffect":
            guard let host = KakaRemoteClient.userID(input["anchorUserId"]), host > 0 else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "listLiveRegions":
            guard KakaRemoteClient.userID(input["type"]) == 1 else { throw KakaAccountStore.Failure.invalidInput }
        case "listLiveRoomsByRegion":
            guard let region = input["countryIds"] as? String, let id = Int64(region), id > 0,
                  String(id) == region, let page = input["currentPage"] as? Int, page > 0,
                  input["pageSize"] as? Int == 10, input["isMiddleEast"] as? Bool == false else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "voice.creation.layouts":
            guard KakaRemoteClient.userID(input["type"]) == 1 else { throw KakaAccountStore.Failure.invalidInput }
        case let voice where voice.hasPrefix("voice.management.") || voice.hasPrefix("voice.invitation."):
            try validateVoiceRoom(voice, input: input)
        case "ranking.directory":
            guard let board = input["boardType"] as? String, ["wealth", "anchor"].contains(board),
                  let period = input["period"] as? String, ["day", "week", "month"].contains(period) else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "ranking.liveRoom", "audience.live", "live.wishlist":
            guard let room = KakaRemoteClient.userID(input["roomId"]), room > 0 else {
                throw KakaAccountStore.Failure.invalidInput
            }
            if operation == "ranking.liveRoom" {
                guard let period = input["rankType"] as? String, ["now", "today", "week"].contains(period) else {
                    throw KakaAccountStore.Failure.invalidInput
                }
            }
        case let ranking where ranking.hasPrefix("ranking.voice."):
            guard input["roomId"].map({ (KakaRemoteClient.userID($0) ?? 0) > 0 }) ?? true,
                  let period = input["rankType"] as? String, ["day", "week", "month"].contains(period) else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "directory.campaigns":
            guard let items = input["types"] as? [Int], items == [2] else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "directory.peopleSuggestions", "directory.peopleSearch":
            guard let query = input["condition"] as? String, query.utf8.count <= 256,
                  query.rangeOfCharacter(from: .controlCharacters) == nil,
                  query.isEmpty == (operation == "directory.peopleSuggestions"),
                  let page = input["pageNum"] as? Int, page > 0,
                  let pageSize = input["pageSize"] as? Int, (1...20).contains(pageSize) else {
                throw KakaAccountStore.Failure.invalidInput
            }
            let isID = !query.isEmpty && query.utf8.allSatisfy { (48...57).contains($0) }
            guard (!isID || (Int64(query) ?? 0) > 0),
                  (input["type"] as? String) == (isID ? "0" : "1") else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "directory.newHosts":
            guard let page = input["currentPage"] as? Int, page > 0,
                  input["pageSize"] as? Int == 10,
                  input["countryIds"].map({ (KakaRemoteClient.userID($0) ?? 0) > 0 }) ?? true else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "gift.backpack":
            guard input["scene"] as? String == "", let page = KakaRemoteClient.userID(input["page"]), page > 0,
                  let size = KakaRemoteClient.userID(input["pageSize"]), (1...100).contains(size) else {
                throw KakaAccountStore.Failure.invalidInput
            }
        default:
            break
        }
        let body = try JSONSerialization.data(withJSONObject: input)
        guard body.count <= 16 * 1024 else { throw KakaAccountStore.Failure.invalidInput }
        return try await KakaAccountStore.shared.call(path: route.path, body: body, session: session)
    }

    private static func validateVoiceRoom(_ operation: String, input: [String: Any]) throws {
        guard let room = KakaRemoteClient.userID(input["roomId"]), room > 0 else {
            throw KakaAccountStore.Failure.invalidInput
        }
        switch operation {
        case "voice.management.role":
            guard let user = KakaRemoteClient.userID(input["userId"]), user > 0 else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "voice.management.setAnnouncement":
            guard let text = input["announcement"] as? String,
                  !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "voice.management.setLock":
            let locked = KakaRemoteClient.userID(input["lockRoomFlag"])
            let password = input["password"] as? String
            guard (locked == 0 && input["password"] == nil)
                    || (locked == 1 && password.map(KakaVoiceManagementContext.validPassword) == true) else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "voice.management.setSeatApproval":
            guard let enabled = KakaRemoteClient.userID(input["enable"]), (0...1).contains(enabled) else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "voice.management.seatQueue":
            guard let offset = KakaRemoteClient.userID(input["offset"]), offset >= 0,
                  let size = KakaRemoteClient.userID(input["pageSize"]), (1...100).contains(size) else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "voice.management.members":
            guard input["offset"].map({ (KakaRemoteClient.userID($0) ?? -1) >= 0 }) ?? true,
                  let type = input["type"] as? Int, (0...1).contains(type),
                  KakaRemoteClient.userID(input["pageSize"]) == 20 else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "voice.management.lockSeat", "voice.management.removeOccupant", "voice.management.muteSeat",
             "voice.management.setHostSeat", "voice.management.closeHostSeat":
            guard let chatroom = input["yxRoomId"] as? String, !chatroom.isEmpty, chatroom.utf8.count <= 128,
                  let template = KakaRemoteClient.userID(input["roomTempId"]), template > 0,
                  let seat = KakaRemoteClient.userID(input["seatIndex"]), seat > 0 else {
                throw KakaAccountStore.Failure.invalidInput
            }
            if operation == "voice.management.setHostSeat" || operation == "voice.management.closeHostSeat" { break }
            guard let type = KakaRemoteClient.userID(input["operatorType"]) else {
                throw KakaAccountStore.Failure.invalidInput
            }
            if operation == "voice.management.lockSeat" {
                guard type == 8 || type == 9 else { throw KakaAccountStore.Failure.invalidInput }
            } else if operation == "voice.management.muteSeat" {
                guard type == 6 || type == 7 else { throw KakaAccountStore.Failure.invalidInput }
            } else {
                guard type == 3, let user = KakaRemoteClient.userID(input["targetUserId"]), user > 0 else {
                    throw KakaAccountStore.Failure.invalidInput
                }
            }
        case "voice.invitation.send":
            guard let accounts = input["inviteYxAccIds"] as? [String], accounts.count == 1,
                  let account = accounts.first, (1...128).contains(account.utf8.count),
                  account.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else {
                throw KakaAccountStore.Failure.invalidInput
            }
        case "voice.management.setBackground", "voice.management.approveSeat", "voice.management.declineSeat",
             "voice.management.administrator", "voice.management.kick", "voice.management.unblock":
            let target: String
            switch operation {
            case "voice.management.setBackground": target = "bgImgId"
            case "voice.management.administrator": target = "userId"
            default: target = "targetUserId"
            }
            guard let targetID = KakaRemoteClient.userID(input[target]), targetID > 0 else {
                throw KakaAccountStore.Failure.invalidInput
            }
            if let chat = input["yxRoomId"] {
                guard let id = chat as? String, (1...128).contains(id.utf8.count) else {
                    throw KakaAccountStore.Failure.invalidInput
                }
            }
            if operation == "voice.management.approveSeat" {
                guard let seat = KakaRemoteClient.userID(input["seatIndex"]), seat >= 0,
                      let template = KakaRemoteClient.userID(input["roomTempId"]), template > 0,
                      KakaRemoteClient.userID(input["operatorType"]) == 4 else {
                    throw KakaAccountStore.Failure.invalidInput
                }
            } else if operation == "voice.management.administrator" {
                guard let type = KakaRemoteClient.userID(input["operationType"]), (1...2).contains(type) else {
                    throw KakaAccountStore.Failure.invalidInput
                }
            } else if operation == "voice.management.kick" {
                guard let seat = KakaRemoteClient.userID(input["seatIndex"]), seat == -1 || seat > 0,
                      let ban = KakaRemoteClient.userID(input["banType"]), (1...2).contains(ban) else {
                    throw KakaAccountStore.Failure.invalidInput
                }
            }
        default:
            break
        }
    }

    static let configuration: [String: String] = {
        guard let url = Bundle.main.url(forResource: "KakaService.private", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let values = try? JSONDecoder().decode([String: String].self, from: data) else { return [:] }
        return values
    }()
}
