import Foundation

protocol KakaV2Payload {
    var raw: Any { get }
    init(raw: Any)
}

extension KakaV2Payload {
    fileprivate func field(_ name: String) -> Any? {
        guard let value = (raw as? [String: Any])?[name], !(value is NSNull) else { return nil }
        return value
    }
    fileprivate func decimalField(_ name: String) -> Decimal? {
        if let value = field(name) as? NSNumber { return value.decimalValue }
        guard let text = field(name) as? String else { return nil }
        return Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))
    }
}

@MainActor
struct KakaV2API {
    let session: UUID

    private func execute<T: KakaV2Payload>(_ request: KakaV2Request) async throws -> T {
        let bytes = try await KakaAccountStore.shared.call(request, session: session)
        try Task.checkCancellation()
        return T(raw: try JSONSerialization.jsonObject(with: bytes, options: [.fragmentsAllowed]))
    }

    struct AnchorDetailResult: KakaV2Payload {
        let raw: Any
        struct DetailValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var icon: String? { field("icon") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var onlineGroupStatus: Int64? { KakaRemoteClient.userID(field("onlineGroupStatus")) }
            var countryId: String? { field("countryId") as? String }
            var birthday: Any? { field("birthday") }
            var yxAccid: String? { field("yxAccid") as? String }
            var connRate: String? { field("connRate") as? String }
            var vip: Int64? { KakaRemoteClient.userID(field("vip")) }
            var description: String? { field("description") as? String }
            var picList: [Any]? { field("picList") as? [Any] }
            var followFlag: Int64? { KakaRemoteClient.userID(field("followFlag")) }
            var giftList: [Any]? { field("giftList") as? [Any] }
            var guardianList: [Any]? { field("guardianList") as? [Any] }
            var signature: String? { field("signature") as? String }
            var userFriendMap: Any? { field("userFriendMap") }
            var score: String? { field("score") as? String }
            var commentIds: [Any]? { field("commentIds") as? [Any] }
            var isBlocked: Int64? { KakaRemoteClient.userID(field("isBlocked")) }
            struct CommentsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var num: Int64? { KakaRemoteClient.userID(field("num")) }
            }
            var comments: [CommentsValue]? { (field("comments") as? [Any])?.map { CommentsValue(raw: $0) } }
            struct ThumbsValue: KakaV2Payload {
                let raw: Any
                var num: Int64? { KakaRemoteClient.userID(field("num")) }
                var type: Int64? { KakaRemoteClient.userID(field("type")) }
            }
            var thumbs: [ThumbsValue]? { (field("thumbs") as? [Any])?.map { ThumbsValue(raw: $0) } }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var levelName: String? { field("levelName") as? String }
            var liveFlag: Int64? { KakaRemoteClient.userID(field("liveFlag")) }
            struct AgoraLiveSimpleVOValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var yxRoomId: String? { field("yxRoomId") as? String }
                var agoraChannelId: String? { field("agoraChannelId") as? String }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var liveDescribe: String? { field("liveDescribe") as? String }
                var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
            }
            var agoraLiveSimpleVO: AgoraLiveSimpleVOValue? { field("agoraLiveSimpleVO").map { AgoraLiveSimpleVOValue(raw: $0) } }
            var language: String? { field("language") as? String }
            var firendCountMap: Any? { field("firendCountMap") }
            var intimacyLevel: Int64? { KakaRemoteClient.userID(field("intimacyLevel")) }
            var intimacyExperienceValue: Int64? { KakaRemoteClient.userID(field("intimacyExperienceValue")) }
            var upNeddExperienceValue: Int64? { KakaRemoteClient.userID(field("upNeddExperienceValue")) }
            var cpYxId: String? { field("cpYxId") as? String }
            var cpUserId: Int64? { KakaRemoteClient.userID(field("cpUserId")) }
            var intimacyGift: Any? { field("intimacyGift") }
            var agentTag: Bool? { field("agentTag") as? Bool }
            var vipExpireTime: Int64? { KakaRemoteClient.userID(field("vipExpireTime")) }
            var headFrame: String? { field("headFrame") as? String }
            var receiveGiftList: [Any]? { field("receiveGiftList") as? [Any] }
            var inPartyRoom: Bool? { field("inPartyRoom") as? Bool }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
            var medals: [Any]? { field("medals") as? [Any] }
            var friendNum: Int64? { KakaRemoteClient.userID(field("friendNum")) }
            var fansNum: Int64? { KakaRemoteClient.userID(field("fansNum")) }
            var upsNum: Int64? { KakaRemoteClient.userID(field("upsNum")) }
            var partyRoom: Any? { field("partyRoom") }
            var chatBubble: String? { field("chatBubble") as? String }
            var chatBubbleMirror: String? { field("chatBubbleMirror") as? String }
            var chatBubbleAnchor: String? { field("chatBubbleAnchor") as? String }
            var cardFrame: String? { field("cardFrame") as? String }
            var cardFrameAnchor: String? { field("cardFrameAnchor") as? String }
            var activeTycoon: Bool? { field("activeTycoon") as? Bool }
        }
        var detail: DetailValue? { field("detail").map { DetailValue(raw: $0) } }
        struct MomentsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var textContent: String? { field("textContent") as? String }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var onlineGroupStatus: Int64? { KakaRemoteClient.userID(field("onlineGroupStatus")) }
            var onlineStatus: Int64? { KakaRemoteClient.userID(field("onlineStatus")) }
            var imgUrls: [String]? { field("imgUrls") as? [String] }
            var likeFlag: Int64? { KakaRemoteClient.userID(field("likeFlag")) }
            var likeNum: Int64? { KakaRemoteClient.userID(field("likeNum")) }
            var followFlag: Int64? { KakaRemoteClient.userID(field("followFlag")) }
            var createTime: Any? { field("createTime") }
            var commentNum: Int64? { KakaRemoteClient.userID(field("commentNum")) }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var appId: String? { field("appId") as? String }
            var friendsCircleType: Int64? { KakaRemoteClient.userID(field("friendsCircleType")) }
            var agoraLiveSimpleVO: Any? { field("agoraLiveSimpleVO") }
            var isNewOffical: Int64? { KakaRemoteClient.userID(field("isNewOffical")) }
            var top: Int64? { KakaRemoteClient.userID(field("top")) }
            var visiable: Int64? { KakaRemoteClient.userID(field("visiable")) }
            var officalTop: Int64? { KakaRemoteClient.userID(field("officalTop")) }
            var title: String? { field("title") as? String }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
        }
        var moments: [MomentsValue]? { (field("moments") as? [Any])?.map { MomentsValue(raw: $0) } }
        var friendCircleList: [Any]? { field("friendCircleList") as? [Any] }
        var picList: [Any]? { field("picList") as? [Any] }
        var giftList: [Any]? { field("giftList") as? [Any] }
        var receiveGiftList: [Any]? { field("receiveGiftList") as? [Any] }
    }
    func anchorDetail(userId: Int64? = nil, yxAccid: String? = nil) async throws -> AnchorDetailResult {
        try await execute(.anchorDetail(userId: userId, yxAccid: yxAccid))
    }

    struct AnchorBatchQueryYxStatResult: KakaV2Payload {
        let raw: Any
        var userId: String? { field("userId") as? String }
        var nickname: String? { field("nickname") as? String }
        var icon: String? { field("icon") as? String }
        var yxAccid: String? { field("yxAccid") as? String }
        var onlineGroupStatus: Int64? { KakaRemoteClient.userID(field("onlineGroupStatus")) }
        var isAgent: Bool? { field("isAgent") as? Bool }
        var vipExpireTime: Int64? { KakaRemoteClient.userID(field("vipExpireTime")) }
        var level: Int64? { KakaRemoteClient.userID(field("level")) }
        var userLevelName: String? { field("userLevelName") as? String }
        var countryId: String? { field("countryId") as? String }
        var liveFlag: Int64? { KakaRemoteClient.userID(field("liveFlag")) }
        var headFrame: String? { field("headFrame") as? String }
        var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
        var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
        struct ViewerCpValue: KakaV2Payload {
            let raw: Any
            var isCp: Bool? { field("isCp") as? Bool }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var decayStatus: Int64? { KakaRemoteClient.userID(field("decayStatus")) }
        }
        var viewerCp: ViewerCpValue? { field("viewerCp").map { ViewerCpValue(raw: $0) } }
    }
    func anchorBatchQueryYxStat(yxAccIds: [String]? = nil) async throws -> AnchorBatchQueryYxStatResult {
        try await execute(.anchorBatchQueryYxStat(yxAccIds: yxAccIds))
    }

    struct AnchorBatchQueryYxStatByUidResult: KakaV2Payload {
        let raw: Any
        var userId: String? { field("userId") as? String }
        var nickname: String? { field("nickname") as? String }
        var icon: String? { field("icon") as? String }
        var yxAccid: String? { field("yxAccid") as? String }
        var onlineGroupStatus: Int64? { KakaRemoteClient.userID(field("onlineGroupStatus")) }
        var isAgent: Bool? { field("isAgent") as? Bool }
        var vipExpireTime: Int64? { KakaRemoteClient.userID(field("vipExpireTime")) }
        var level: Int64? { KakaRemoteClient.userID(field("level")) }
        var userLevelName: String? { field("userLevelName") as? String }
        var countryId: String? { field("countryId") as? String }
        var liveFlag: Int64? { KakaRemoteClient.userID(field("liveFlag")) }
        var headFrame: String? { field("headFrame") as? String }
        var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
        var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
    }
    func anchorBatchQueryYxStatByUid(userIds: [Int64]? = nil) async throws -> AnchorBatchQueryYxStatByUidResult {
        try await execute(.anchorBatchQueryYxStatByUid(userIds: userIds))
    }

    struct CheckinDetailResult: KakaV2Payload {
        let raw: Any
        var signedToday: Bool? { field("signedToday") as? Bool }
        var currentCycle: Int64? { KakaRemoteClient.userID(field("currentCycle")) }
        var canSign: Bool? { field("canSign") as? Bool }
        var locked: Bool? { field("locked") as? Bool }
        var countdown: Int64? { KakaRemoteClient.userID(field("countdown")) }
        var isVip: Bool? { field("isVip") as? Bool }
        struct DaysValue: KakaV2Payload {
            let raw: Any
            var cycle: Int64? { KakaRemoteClient.userID(field("cycle")) }
            var claimed: Bool? { field("claimed") as? Bool }
            var current: Bool? { field("current") as? Bool }
            var coin: Int64? { KakaRemoteClient.userID(field("coin")) }
            struct ItemsValue: KakaV2Payload {
                let raw: Any
                var type: Int64? { KakaRemoteClient.userID(field("type")) }
                var num: Int64? { KakaRemoteClient.userID(field("num")) }
                var icon: String? { field("icon") as? String }
                var validPeriodDesc: String? { field("validPeriodDesc") as? String }
            }
            var items: [ItemsValue]? { (field("items") as? [Any])?.map { ItemsValue(raw: $0) } }
        }
        var days: [DaysValue]? { (field("days") as? [Any])?.map { DaysValue(raw: $0) } }
        var vipDays: [Any]? { field("vipDays") as? [Any] }
        var vipMoreDiamonds: Int64? { KakaRemoteClient.userID(field("vipMoreDiamonds")) }
        struct RechargeAwardsValue: KakaV2Payload {
            let raw: Any
            var day: Int64? { KakaRemoteClient.userID(field("day")) }
            var isCurrent: Bool? { field("isCurrent") as? Bool }
            var isReceived: Bool? { field("isReceived") as? Bool }
            struct AwardItemsValue: KakaV2Payload {
                let raw: Any
                var awardType: Int64? { KakaRemoteClient.userID(field("awardType")) }
                var awardIcon: String? { field("awardIcon") as? String }
                var awardNum: Int64? { KakaRemoteClient.userID(field("awardNum")) }
                var awardId: Int64? { KakaRemoteClient.userID(field("awardId")) }
                var validPeriod: Int64? { KakaRemoteClient.userID(field("validPeriod")) }
                var validPeriodDesc: String? { field("validPeriodDesc") as? String }
                var awardName: String? { field("awardName") as? String }
            }
            var awardItems: [AwardItemsValue]? { (field("awardItems") as? [Any])?.map { AwardItemsValue(raw: $0) } }
        }
        var rechargeAwards: [RechargeAwardsValue]? { (field("rechargeAwards") as? [Any])?.map { RechargeAwardsValue(raw: $0) } }
        struct RechargeBonusValue: KakaV2Payload {
            let raw: Any
            var thresholdMet: Bool? { field("thresholdMet") as? Bool }
            var bonusClaimed: Bool? { field("bonusClaimed") as? Bool }
            var currencyCode: String? { field("currencyCode") as? String }
            var currencySymbol: String? { field("currencySymbol") as? String }
            var amount: Decimal? { decimalField("amount") }
        }
        var rechargeBonus: RechargeBonusValue? { field("rechargeBonus").map { RechargeBonusValue(raw: $0) } }
    }
    func checkinDetail() async throws -> CheckinDetailResult {
        try await execute(.checkinDetail())
    }

    struct CheckinPerformResult: KakaV2Payload {
        let raw: Any
        var ok: Bool? { field("ok") as? Bool }
        var isVip: Bool? { field("isVip") as? Bool }
        var coin: Int64? { KakaRemoteClient.userID(field("coin")) }
        struct ItemsValue: KakaV2Payload {
            let raw: Any
            var type: Int64? { KakaRemoteClient.userID(field("type")) }
            var num: Int64? { KakaRemoteClient.userID(field("num")) }
            var icon: String? { field("icon") as? String }
            var validPeriodDesc: String? { field("validPeriodDesc") as? String }
        }
        var items: [ItemsValue]? { (field("items") as? [Any])?.map { ItemsValue(raw: $0) } }
    }
    func checkinPerform() async throws -> CheckinPerformResult {
        try await execute(.checkinPerform())
    }

    func checkinBonusPerform() async throws -> Acknowledgement {
        try await execute(.checkinBonusPerform())
    }

    struct ConfigEntryResult: KakaV2Payload {
        let raw: Any
        var cdnDomainConfig: String? { field("cdnDomainConfig") as? String }
    }
    func configEntry() async throws -> ConfigEntryResult {
        try await execute(.configEntry())
    }

    struct ConfigSysParamsResult: KakaV2Payload {
        let raw: Any
        struct TranslatorConfigValue: KakaV2Payload {
            let raw: Any
            var key: String? { field("key") as? String }
            var region: String? { field("region") as? String }
        }
        var translatorConfig: TranslatorConfigValue? { field("translatorConfig").map { TranslatorConfigValue(raw: $0) } }
        struct PaidMessageConfigValue: KakaV2Payload {
            let raw: Any
            var isPayMessage: Bool? { field("isPayMessage") as? Bool }
            var msgPrice: Decimal? { decimalField("msgPrice") }
            var freeMsgCount: Int64? { KakaRemoteClient.userID(field("freeMsgCount")) }
        }
        var paidMessageConfig: PaidMessageConfigValue? { field("paidMessageConfig").map { PaidMessageConfigValue(raw: $0) } }
    }
    func configSysParams() async throws -> ConfigSysParamsResult {
        try await execute(.configSysParams())
    }

    struct ConfigQueryByKeysResult: KakaV2Payload {
        let raw: Any
        var configs: Any? { field("configs") }
    }
    func configQueryByKeys(keys: String) async throws -> ConfigQueryByKeysResult {
        try await execute(.configQueryByKeys(keys: keys))
    }

    struct CpSpaceResult: KakaV2Payload {
        let raw: Any
        var visible: Bool? { field("visible") as? Bool }
        var isSelf: Bool? { field("self") as? Bool }
        var subjectUserId: Int64? { KakaRemoteClient.userID(field("subjectUserId")) }
        var subjectIsAnchor: Bool? { field("subjectIsAnchor") as? Bool }
        struct TopRelationValue: KakaV2Payload {
            let raw: Any
            struct LeftValue: KakaV2Payload {
                let raw: Any
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var yxAccid: String? { field("yxAccid") as? String }
                var nickname: String? { field("nickname") as? String }
                var avatar: String? { field("avatar") as? String }
                var headFrame: String? { field("headFrame") as? String }
                var headFrameSmallImg: String? { field("headFrameSmallImg") as? String }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            }
            var left: LeftValue? { field("left").map { LeftValue(raw: $0) } }
            struct RightValue: KakaV2Payload {
                let raw: Any
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var yxAccid: String? { field("yxAccid") as? String }
                var nickname: String? { field("nickname") as? String }
                var avatar: String? { field("avatar") as? String }
                var headFrame: String? { field("headFrame") as? String }
                var headFrameSmallImg: String? { field("headFrameSmallImg") as? String }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            }
            var right: RightValue? { field("right").map { RightValue(raw: $0) } }
            var cpValue: Int64? { KakaRemoteClient.userID(field("cpValue")) }
            var cpLevel: Int64? { KakaRemoteClient.userID(field("cpLevel")) }
            var relationStatus: String? { field("relationStatus") as? String }
            var cpDays: Int64? { KakaRemoteClient.userID(field("cpDays")) }
        }
        var topRelation: TopRelationValue? { field("topRelation").map { TopRelationValue(raw: $0) } }
        struct ListValue: KakaV2Payload {
            let raw: Any
            var relationId: Int64? { KakaRemoteClient.userID(field("relationId")) }
            var selfUserId: Int64? { KakaRemoteClient.userID(field("selfUserId")) }
            var targetUserId: Int64? { KakaRemoteClient.userID(field("targetUserId")) }
            var targetYxAccid: String? { field("targetYxAccid") as? String }
            var targetNickname: String? { field("targetNickname") as? String }
            var targetAvatar: String? { field("targetAvatar") as? String }
            var targetUserType: Int64? { KakaRemoteClient.userID(field("targetUserType")) }
            var cpValue: Int64? { KakaRemoteClient.userID(field("cpValue")) }
            var cpLevel: Int64? { KakaRemoteClient.userID(field("cpLevel")) }
            var relationStatus: String? { field("relationStatus") as? String }
            var lastUpdateTime: Int64? { KakaRemoteClient.userID(field("lastUpdateTime")) }
            var cpDays: Int64? { KakaRemoteClient.userID(field("cpDays")) }
        }
        var list: [ListValue]? { (field("list") as? [Any])?.map { ListValue(raw: $0) } }
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
    }
    func cpSpace(targetUserId: Int64, previewSize: Int? = nil) async throws -> CpSpaceResult {
        try await execute(.cpSpace(targetUserId: targetUserId, previewSize: previewSize))
    }

    struct CpListResult: KakaV2Payload {
        let raw: Any
        var visible: Bool? { field("visible") as? Bool }
        var subjectUserId: Int64? { KakaRemoteClient.userID(field("subjectUserId")) }
        var subjectIsAnchor: Bool? { field("subjectIsAnchor") as? Bool }
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        var pageNum: Int64? { KakaRemoteClient.userID(field("pageNum")) }
        var pageSize: Int64? { KakaRemoteClient.userID(field("pageSize")) }
        struct ListValue: KakaV2Payload {
            let raw: Any
            var relationId: Int64? { KakaRemoteClient.userID(field("relationId")) }
            var selfUserId: Int64? { KakaRemoteClient.userID(field("selfUserId")) }
            var targetUserId: Int64? { KakaRemoteClient.userID(field("targetUserId")) }
            var targetYxAccid: String? { field("targetYxAccid") as? String }
            var targetNickname: String? { field("targetNickname") as? String }
            var targetAvatar: String? { field("targetAvatar") as? String }
            var targetUserType: Int64? { KakaRemoteClient.userID(field("targetUserType")) }
            var cpValue: Int64? { KakaRemoteClient.userID(field("cpValue")) }
            var cpLevel: Int64? { KakaRemoteClient.userID(field("cpLevel")) }
            var relationStatus: String? { field("relationStatus") as? String }
            var lastUpdateTime: Int64? { KakaRemoteClient.userID(field("lastUpdateTime")) }
            var cpDays: Int64? { KakaRemoteClient.userID(field("cpDays")) }
        }
        var list: [ListValue]? { (field("list") as? [Any])?.map { ListValue(raw: $0) } }
        struct SubjectValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var headFrame: String? { field("headFrame") as? String }
            var headFrameSmallImg: String? { field("headFrameSmallImg") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
        }
        var subject: SubjectValue? { field("subject").map { SubjectValue(raw: $0) } }
        struct TopRelationValue: KakaV2Payload {
            let raw: Any
            struct LeftValue: KakaV2Payload {
                let raw: Any
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var yxAccid: String? { field("yxAccid") as? String }
                var nickname: String? { field("nickname") as? String }
                var avatar: String? { field("avatar") as? String }
                var headFrame: String? { field("headFrame") as? String }
                var headFrameSmallImg: String? { field("headFrameSmallImg") as? String }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            }
            var left: LeftValue? { field("left").map { LeftValue(raw: $0) } }
            struct RightValue: KakaV2Payload {
                let raw: Any
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var yxAccid: String? { field("yxAccid") as? String }
                var nickname: String? { field("nickname") as? String }
                var avatar: String? { field("avatar") as? String }
                var headFrame: String? { field("headFrame") as? String }
                var headFrameSmallImg: String? { field("headFrameSmallImg") as? String }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            }
            var right: RightValue? { field("right").map { RightValue(raw: $0) } }
            var cpValue: Int64? { KakaRemoteClient.userID(field("cpValue")) }
            var cpLevel: Int64? { KakaRemoteClient.userID(field("cpLevel")) }
            var relationStatus: String? { field("relationStatus") as? String }
            var cpDays: Int64? { KakaRemoteClient.userID(field("cpDays")) }
        }
        var topRelation: TopRelationValue? { field("topRelation").map { TopRelationValue(raw: $0) } }
    }
    func cpList(targetUserId: Int64, pageNum: Int? = nil, pageSize: Int? = nil) async throws -> CpListResult {
        try await execute(.cpList(targetUserId: targetUserId, pageNum: pageNum, pageSize: pageSize))
    }

    struct CpDetailResult: KakaV2Payload {
        let raw: Any
        var relationId: Int64? { KakaRemoteClient.userID(field("relationId")) }
        var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
        var anchorId: Int64? { KakaRemoteClient.userID(field("anchorId")) }
        struct LeftValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var headFrame: String? { field("headFrame") as? String }
            var headFrameSmallImg: String? { field("headFrameSmallImg") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
        }
        var left: LeftValue? { field("left").map { LeftValue(raw: $0) } }
        struct RightValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var headFrame: String? { field("headFrame") as? String }
            var headFrameSmallImg: String? { field("headFrameSmallImg") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
        }
        var right: RightValue? { field("right").map { RightValue(raw: $0) } }
        var cpValue: Int64? { KakaRemoteClient.userID(field("cpValue")) }
        var cpLevel: Int64? { KakaRemoteClient.userID(field("cpLevel")) }
        var nextLevelCpValue: Int64? { KakaRemoteClient.userID(field("nextLevelCpValue")) }
        var currentLevelCpValue: Int64? { KakaRemoteClient.userID(field("currentLevelCpValue")) }
        var relationStatus: String? { field("relationStatus") as? String }
        var decayStartDate: Int64? { KakaRemoteClient.userID(field("decayStartDate")) }
        var dailyDecay: Int64? { KakaRemoteClient.userID(field("dailyDecay")) }
        var establishTime: Int64? { KakaRemoteClient.userID(field("establishTime")) }
        var cpDays: Int64? { KakaRemoteClient.userID(field("cpDays")) }
        var lastGiftTime: Int64? { KakaRemoteClient.userID(field("lastGiftTime")) }
        var userContributed: Int64? { KakaRemoteClient.userID(field("userContributed")) }
        var anchorContributed: Int64? { KakaRemoteClient.userID(field("anchorContributed")) }
        struct BenefitsValue: KakaV2Payload {
            let raw: Any
            var cpLevel: Int64? { KakaRemoteClient.userID(field("cpLevel")) }
            var benefitType: Int64? { KakaRemoteClient.userID(field("benefitType")) }
            var propId: Int64? { KakaRemoteClient.userID(field("propId")) }
            var propIcon: String? { field("propIcon") as? String }
            var benefitValue: Int64? { KakaRemoteClient.userID(field("benefitValue")) }
            var benefitRemark: String? { field("benefitRemark") as? String }
            var ownerSide: Int64? { KakaRemoteClient.userID(field("ownerSide")) }
            var unlocked: Bool? { field("unlocked") as? Bool }
        }
        var benefits: [BenefitsValue]? { (field("benefits") as? [Any])?.map { BenefitsValue(raw: $0) } }
    }
    func cpDetail(relationId: Int64? = nil, userId: Int64? = nil, anchorId: Int64? = nil) async throws -> CpDetailResult {
        try await execute(.cpDetail(relationId: relationId, userId: userId, anchorId: anchorId))
    }

    struct CpConfigResult: KakaV2Payload {
        let raw: Any
        var configVersion: Int64? { KakaRemoteClient.userID(field("configVersion")) }
        var pointPerDiamond: Int64? { KakaRemoteClient.userID(field("pointPerDiamond")) }
        struct LevelsValue: KakaV2Payload {
            let raw: Any
            var cpLevel: Int64? { KakaRemoteClient.userID(field("cpLevel")) }
            var cpThreshold: Int64? { KakaRemoteClient.userID(field("cpThreshold")) }
            struct BenefitsValue: KakaV2Payload {
                let raw: Any
                var cpLevel: Int64? { KakaRemoteClient.userID(field("cpLevel")) }
                var benefitType: Int64? { KakaRemoteClient.userID(field("benefitType")) }
                var propId: Int64? { KakaRemoteClient.userID(field("propId")) }
                var propIcon: String? { field("propIcon") as? String }
                var benefitValue: Int64? { KakaRemoteClient.userID(field("benefitValue")) }
                var benefitRemark: String? { field("benefitRemark") as? String }
                var ownerSide: Int64? { KakaRemoteClient.userID(field("ownerSide")) }
                var unlocked: Bool? { field("unlocked") as? Bool }
            }
            var benefits: [BenefitsValue]? { (field("benefits") as? [Any])?.map { BenefitsValue(raw: $0) } }
        }
        var levels: [LevelsValue]? { (field("levels") as? [Any])?.map { LevelsValue(raw: $0) } }
    }
    func cpConfig() async throws -> CpConfigResult {
        try await execute(.cpConfig())
    }

    func cpSpaceSwitch(visible: Bool) async throws -> Acknowledgement {
        try await execute(.cpSpaceSwitch(visible: visible))
    }

    struct DiamondGiftTierConfigResult: KakaV2Payload {
        let raw: Any
        struct TiersValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var tierName: String? { field("tierName") as? String }
            var tierType: Int64? { KakaRemoteClient.userID(field("tierType")) }
            var tierIcon: String? { field("tierIcon") as? String }
            var totalDiamonds: Int64? { KakaRemoteClient.userID(field("totalDiamonds")) }
            var giftCount: Int64? { KakaRemoteClient.userID(field("giftCount")) }
            var expirySeconds: Int64? { KakaRemoteClient.userID(field("expirySeconds")) }
            var giftCountOptions: [Any]? { field("giftCountOptions") as? [Any] }
            var sortWeight: Int64? { KakaRemoteClient.userID(field("sortWeight")) }
        }
        var tiers: [TiersValue]? { (field("tiers") as? [Any])?.map { TiersValue(raw: $0) } }
        var immediateWarmupSeconds: Int64? { KakaRemoteClient.userID(field("immediateWarmupSeconds")) }
        var delayedWarmupSeconds: Int64? { KakaRemoteClient.userID(field("delayedWarmupSeconds")) }
        var refundMinutes: Int64? { KakaRemoteClient.userID(field("refundMinutes")) }
        var defaultWarmupMode: Int64? { KakaRemoteClient.userID(field("defaultWarmupMode")) }
    }
    func diamondGiftTierConfig() async throws -> DiamondGiftTierConfigResult {
        try await execute(.diamondGiftTierConfig())
    }

    struct DiamondGiftRoomCurrentResult: KakaV2Payload {
        let raw: Any
        struct ActiveListValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            var senderId: Int64? { KakaRemoteClient.userID(field("senderId")) }
            var senderName: String? { field("senderName") as? String }
            var senderAvatar: String? { field("senderAvatar") as? String }
            var tierId: Int64? { KakaRemoteClient.userID(field("tierId")) }
            var tierType: Int64? { KakaRemoteClient.userID(field("tierType")) }
            var tierName: String? { field("tierName") as? String }
            var totalDiamonds: Int64? { KakaRemoteClient.userID(field("totalDiamonds")) }
            var giftCount: Int64? { KakaRemoteClient.userID(field("giftCount")) }
            var claimedCount: Int64? { KakaRemoteClient.userID(field("claimedCount")) }
            var claimedDiamonds: Int64? { KakaRemoteClient.userID(field("claimedDiamonds")) }
            var state: Int64? { KakaRemoteClient.userID(field("state")) }
            var warmupMode: Int64? { KakaRemoteClient.userID(field("warmupMode")) }
            var refundMinutes: Int64? { KakaRemoteClient.userID(field("refundMinutes")) }
            var warmupSeconds: Int64? { KakaRemoteClient.userID(field("warmupSeconds")) }
            var expirySeconds: Int64? { KakaRemoteClient.userID(field("expirySeconds")) }
            var warmupAt: Int64? { KakaRemoteClient.userID(field("warmupAt")) }
            var openAt: Int64? { KakaRemoteClient.userID(field("openAt")) }
            var expireAt: Int64? { KakaRemoteClient.userID(field("expireAt")) }
            var userClaimed: Bool? { field("userClaimed") as? Bool }
            var userDiamonds: Int64? { KakaRemoteClient.userID(field("userDiamonds")) }
            var serverTime: Int64? { KakaRemoteClient.userID(field("serverTime")) }
        }
        var activeList: [ActiveListValue]? { (field("activeList") as? [Any])?.map { ActiveListValue(raw: $0) } }
        var activeCount: Int64? { KakaRemoteClient.userID(field("activeCount")) }
    }
    func diamondGiftRoomCurrent(roomId: Int64) async throws -> DiamondGiftRoomCurrentResult {
        try await execute(.diamondGiftRoomCurrent(roomId: roomId))
    }

    struct DiamondGiftSendResult: KakaV2Payload {
        let raw: Any
        var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
        var diamondNum: Int64? { KakaRemoteClient.userID(field("diamondNum")) }
    }
    func diamondGiftSend(roomId: Int64, tierId: Int64, giftCount: Int, warmupMode: Int? = nil) async throws -> DiamondGiftSendResult {
        try await execute(.diamondGiftSend(roomId: roomId, tierId: tierId, giftCount: giftCount, warmupMode: warmupMode))
    }

    struct DiamondGiftClaimResult: KakaV2Payload {
        let raw: Any
        var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
        var diamonds: Int64? { KakaRemoteClient.userID(field("diamonds")) }
        var senderId: Int64? { KakaRemoteClient.userID(field("senderId")) }
        var claimStatus: String? { field("claimStatus") as? String }
    }
    func diamondGiftClaim(giftId: Int64) async throws -> DiamondGiftClaimResult {
        try await execute(.diamondGiftClaim(giftId: giftId))
    }

    struct DiamondGiftDetailResult: KakaV2Payload {
        let raw: Any
        var id: Int64? { KakaRemoteClient.userID(field("id")) }
        var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
        var senderId: Int64? { KakaRemoteClient.userID(field("senderId")) }
        var senderName: String? { field("senderName") as? String }
        var senderAvatar: String? { field("senderAvatar") as? String }
        var tierId: Int64? { KakaRemoteClient.userID(field("tierId")) }
        var tierType: Int64? { KakaRemoteClient.userID(field("tierType")) }
        var tierName: String? { field("tierName") as? String }
        var totalDiamonds: Int64? { KakaRemoteClient.userID(field("totalDiamonds")) }
        var giftCount: Int64? { KakaRemoteClient.userID(field("giftCount")) }
        var claimedCount: Int64? { KakaRemoteClient.userID(field("claimedCount")) }
        var claimedDiamonds: Int64? { KakaRemoteClient.userID(field("claimedDiamonds")) }
        var state: Int64? { KakaRemoteClient.userID(field("state")) }
        var warmupMode: Int64? { KakaRemoteClient.userID(field("warmupMode")) }
        var refundMinutes: Int64? { KakaRemoteClient.userID(field("refundMinutes")) }
        var warmupSeconds: Int64? { KakaRemoteClient.userID(field("warmupSeconds")) }
        var expirySeconds: Int64? { KakaRemoteClient.userID(field("expirySeconds")) }
        var warmupAt: Int64? { KakaRemoteClient.userID(field("warmupAt")) }
        var openAt: Int64? { KakaRemoteClient.userID(field("openAt")) }
        var expireAt: Int64? { KakaRemoteClient.userID(field("expireAt")) }
        var settledAt: Int64? { KakaRemoteClient.userID(field("settledAt")) }
        var userClaimed: Bool? { field("userClaimed") as? Bool }
        var userDiamonds: Int64? { KakaRemoteClient.userID(field("userDiamonds")) }
        var serverTime: Int64? { KakaRemoteClient.userID(field("serverTime")) }
    }
    func diamondGiftDetail(giftId: Int64) async throws -> DiamondGiftDetailResult {
        try await execute(.diamondGiftDetail(giftId: giftId))
    }

    struct DiamondGiftWinnersResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var userName: String? { field("userName") as? String }
            var userAvatar: String? { field("userAvatar") as? String }
            var diamonds: Int64? { KakaRemoteClient.userID(field("diamonds")) }
            var claimedAt: Int64? { KakaRemoteClient.userID(field("claimedAt")) }
            var topShare: Bool? { field("topShare") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func diamondGiftWinners(giftId: Int64) async throws -> DiamondGiftWinnersResult {
        try await execute(.diamondGiftWinners(giftId: giftId))
    }

    struct DiscoverLiveListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var backgroundImgUrl: String? { field("backgroundImgUrl") as? String }
            var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
            var followFlag: Int64? { KakaRemoteClient.userID(field("followFlag")) }
            var anchorLevelName: String? { field("anchorLevelName") as? String }
            var groupStatus: Int64? { KakaRemoteClient.userID(field("groupStatus")) }
            var userStatus: Int64? { KakaRemoteClient.userID(field("userStatus")) }
            var countryId: String? { field("countryId") as? String }
            var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
            var pkId: String? { field("pkId") as? String }
            var muteStatus: Int64? { KakaRemoteClient.userID(field("muteStatus")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverLiveList(currentPage: Int? = nil, pageSize: Int? = nil, keyword: String? = nil, ids: [Int64]? = nil, isMiddleEast: Bool? = nil, ignoreAnchorIds: [Int64]? = nil, countryIds: String? = nil) async throws -> DiscoverLiveListResult {
        try await execute(.discoverLiveList(currentPage: currentPage, pageSize: pageSize, keyword: keyword, ids: ids, isMiddleEast: isMiddleEast, ignoreAnchorIds: ignoreAnchorIds, countryIds: countryIds))
    }

    struct DiscoverLiveRoomGetResult: KakaV2Payload {
        let raw: Any
        var id: Int64? { KakaRemoteClient.userID(field("id")) }
        var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
        var yxAccid: String? { field("yxAccid") as? String }
        var nickname: String? { field("nickname") as? String }
        var icon: String? { field("icon") as? String }
        var countryId: String? { field("countryId") as? String }
        var yxRoomId: String? { field("yxRoomId") as? String }
        var agoraChannelId: String? { field("agoraChannelId") as? String }
        var liveName: String? { field("liveName") as? String }
        var liveDescribe: String? { field("liveDescribe") as? String }
        var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
        var followFlag: Int64? { KakaRemoteClient.userID(field("followFlag")) }
        var anchorLevelName: String? { field("anchorLevelName") as? String }
        var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
        var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
        var unitPrice: Int64? { KakaRemoteClient.userID(field("unitPrice")) }
        var freeMinutes: Int64? { KakaRemoteClient.userID(field("freeMinutes")) }
        var wheelEnabled: Int64? { KakaRemoteClient.userID(field("wheelEnabled")) }
        var liveRoomState: Int64? { KakaRemoteClient.userID(field("liveRoomState")) }
        var userStatus: Int64? { KakaRemoteClient.userID(field("userStatus")) }
        var currentLiveIncome: Int64? { KakaRemoteClient.userID(field("currentLiveIncome")) }
        var hotScore: Int64? { KakaRemoteClient.userID(field("hotScore")) }
        var currentAnchorRank: Int64? { KakaRemoteClient.userID(field("currentAnchorRank")) }
        struct BigBrotherListValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var icon: String? { field("icon") as? String }
            var cost: Int64? { KakaRemoteClient.userID(field("cost")) }
        }
        var bigBrotherList: BigBrotherListValue? { field("bigBrotherList").map { BigBrotherListValue(raw: $0) } }
        struct SysTipConfigValue: KakaV2Payload {
            let raw: Any
            struct FollowTipConfigValue: KakaV2Payload {
                let raw: Any
                var time: Int64? { KakaRemoteClient.userID(field("time")) }
            }
            var followTipConfig: FollowTipConfigValue? { field("followTipConfig").map { FollowTipConfigValue(raw: $0) } }
        }
        var sysTipConfig: SysTipConfigValue? { field("sysTipConfig").map { SysTipConfigValue(raw: $0) } }
        var headFrame: String? { field("headFrame") as? String }
        var announcement: String? { field("announcement") as? String }
        struct RecommendLiveAnchorListValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            var icon: String? { field("icon") as? String }
        }
        var recommendLiveAnchorList: [RecommendLiveAnchorListValue]? { (field("recommendLiveAnchorList") as? [Any])?.map { RecommendLiveAnchorListValue(raw: $0) } }
    }
    func discoverLiveRoomGet(type: Int? = nil, roomId: Int64) async throws -> DiscoverLiveRoomGetResult {
        try await execute(.discoverLiveRoomGet(type: type, roomId: roomId))
    }

    func discoverLiveOpenEffect(anchorUserId: Int64) async throws -> Acknowledgement {
        try await execute(.discoverLiveOpenEffect(anchorUserId: anchorUserId))
    }

    struct DiscoverLivePkDetailResult: KakaV2Payload {
        let raw: Any
        var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
        var rightRoomId: Int64? { KakaRemoteClient.userID(field("rightRoomId")) }
        var pkId: String? { field("pkId") as? String }
        var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
        var pkDuration: Int64? { KakaRemoteClient.userID(field("pkDuration")) }
        var pkPunishingDuration: Int64? { KakaRemoteClient.userID(field("pkPunishingDuration")) }
        var remainSeconds: Int64? { KakaRemoteClient.userID(field("remainSeconds")) }
        var leftUserId: Int64? { KakaRemoteClient.userID(field("leftUserId")) }
        var leftName: String? { field("leftName") as? String }
        var leftAvatar: String? { field("leftAvatar") as? String }
        var leftAgoraChannelId: String? { field("leftAgoraChannelId") as? String }
        var leftScore: Int64? { KakaRemoteClient.userID(field("leftScore")) }
        var leftMuteStatus: Int64? { KakaRemoteClient.userID(field("leftMuteStatus")) }
        var rightUserId: Int64? { KakaRemoteClient.userID(field("rightUserId")) }
        var rightName: String? { field("rightName") as? String }
        var rightAvatar: String? { field("rightAvatar") as? String }
        var rightAgoraChannelId: String? { field("rightAgoraChannelId") as? String }
        var rightScore: Int64? { KakaRemoteClient.userID(field("rightScore")) }
        var rightPkStatus: Int64? { KakaRemoteClient.userID(field("rightPkStatus")) }
        struct LeftTop3Value: KakaV2Payload {
            let raw: Any
            var anchorId: Int64? { KakaRemoteClient.userID(field("anchorId")) }
            var nickName: String? { field("nickName") as? String }
            var avatar: String? { field("avatar") as? String }
            var countryId: String? { field("countryId") as? String }
            var levelName: String? { field("levelName") as? String }
            var contribution: Int64? { KakaRemoteClient.userID(field("contribution")) }
            var isVip: Bool? { field("isVip") as? Bool }
        }
        var leftTop3: [LeftTop3Value]? { (field("leftTop3") as? [Any])?.map { LeftTop3Value(raw: $0) } }
        var rightTop3: [Any]? { field("rightTop3") as? [Any] }
    }
    func discoverLivePkDetail(roomId: Int64, pkId: String? = nil) async throws -> DiscoverLivePkDetailResult {
        try await execute(.discoverLivePkDetail(roomId: roomId, pkId: pkId))
    }

    struct DiscoverLiveRtcTokenResult: KakaV2Payload {
        let raw: Any
        var rtcToken: String? { field("rtcToken") as? String }
        var channelId: String? { field("channelId") as? String }
        var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
    }
    func discoverLiveRtcToken(roomId: Int64) async throws -> DiscoverLiveRtcTokenResult {
        try await execute(.discoverLiveRtcToken(roomId: roomId))
    }

    struct DiscoverRtcUserTokenResult: KakaV2Payload {
        let raw: Any
        var rtcToken: String? { field("rtcToken") as? String }
        var channelId: String? { field("channelId") as? String }
        var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
    }
    func discoverRtcUserToken() async throws -> DiscoverRtcUserTokenResult {
        try await execute(.discoverRtcUserToken())
    }

    struct DiscoverLiveGiftListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var name: String? { field("name") as? String }
            var icon: String? { field("icon") as? String }
            var price: Int64? { KakaRemoteClient.userID(field("price")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverLiveGiftList() async throws -> DiscoverLiveGiftListResult {
        try await execute(.discoverLiveGiftList())
    }

    struct DiscoverLiveGiftSendResult: KakaV2Payload {
        let raw: Any
        var success: Bool? { field("success") as? Bool }
        var newBalance: Decimal? { decimalField("newBalance") }
        var message: String? { field("message") as? String }
    }
    func discoverLiveGiftSend(roomId: Int64, anchorYxAccid: String, giftId: Int, num: Int, pkState: Int? = nil) async throws -> DiscoverLiveGiftSendResult {
        try await execute(.discoverLiveGiftSend(roomId: roomId, anchorYxAccid: anchorYxAccid, giftId: giftId, num: num, pkState: pkState))
    }

    struct DiscoverImGiftSendResult: KakaV2Payload {
        let raw: Any
        var success: Bool? { field("success") as? Bool }
        var newBalance: Decimal? { decimalField("newBalance") }
        var message: String? { field("message") as? String }
    }
    func discoverImGiftSend(yxAccid: String, giftId: Int, num: Int, channelId: String? = nil, tempId: Int64? = nil, pkState: Int? = nil, isFirst: Int? = nil, isPay: Int? = nil) async throws -> DiscoverImGiftSendResult {
        try await execute(.discoverImGiftSend(yxAccid: yxAccid, giftId: giftId, num: num, channelId: channelId, tempId: tempId, pkState: pkState, isFirst: isFirst, isPay: isPay))
    }

    struct DiscoverLiveWishlistResult: KakaV2Payload {
        let raw: Any
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
            var giftName: String? { field("giftName") as? String }
            var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
            var giftSmallImg: String? { field("giftSmallImg") as? String }
            var giftNum: Int64? { KakaRemoteClient.userID(field("giftNum")) }
            var completeGiftNum: Int64? { KakaRemoteClient.userID(field("completeGiftNum")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverLiveWishlist(roomId: Int64) async throws -> DiscoverLiveWishlistResult {
        try await execute(.discoverLiveWishlist(roomId: roomId))
    }

    struct DiscoverLiveRankResult: KakaV2Payload {
        let raw: Any
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var costNum: Int64? { KakaRemoteClient.userID(field("costNum")) }
            var userLevel: String? { field("userLevel") as? String }
            var vipFlag: Bool? { field("vipFlag") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverLiveRank(roomId: Int64, rankType: String) async throws -> DiscoverLiveRankResult {
        try await execute(.discoverLiveRank(roomId: roomId, rankType: rankType))
    }

    struct DiscoverHomeRankResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var num: Int64? { KakaRemoteClient.userID(field("num")) }
            var userLevelName: String? { field("userLevelName") as? String }
            var vipFlag: Bool? { field("vipFlag") as? Bool }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var countryId: String? { field("countryId") as? String }
            var followFlag: Int64? { KakaRemoteClient.userID(field("followFlag")) }
            var onlineStatus: Int64? { KakaRemoteClient.userID(field("onlineStatus")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverHomeRank(boardType: String, period: String) async throws -> DiscoverHomeRankResult {
        try await execute(.discoverHomeRank(boardType: boardType, period: period))
    }

    struct DiscoverLiveAudienceResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var userLevelName: String? { field("userLevelName") as? String }
            var vipFlag: Bool? { field("vipFlag") as? Bool }
            var countryId: String? { field("countryId") as? String }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverLiveAudience(roomId: Int64) async throws -> DiscoverLiveAudienceResult {
        try await execute(.discoverLiveAudience(roomId: roomId))
    }

    struct DiscoverAnchorOnlineResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var icon: String? { field("icon") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var groupStatus: Int64? { KakaRemoteClient.userID(field("groupStatus")) }
            var countryId: String? { field("countryId") as? String }
            var birthday: Any? { field("birthday") }
            var yxAccid: String? { field("yxAccid") as? String }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var anchorLevelName: String? { field("anchorLevelName") as? String }
            var anchorRanking: Int64? { KakaRemoteClient.userID(field("anchorRanking")) }
            var liveFlag: Int64? { KakaRemoteClient.userID(field("liveFlag")) }
            var liveUrl: String? { field("liveUrl") as? String }
            var liveUrlFlv: String? { field("liveUrlFlv") as? String }
            var liveUrlHls: String? { field("liveUrlHls") as? String }
            struct AgoraLiveSimpleVOValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var yxRoomId: String? { field("yxRoomId") as? String }
                var agoraChannelId: String? { field("agoraChannelId") as? String }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var liveDescribe: String? { field("liveDescribe") as? String }
                var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
            }
            var agoraLiveSimpleVO: AgoraLiveSimpleVOValue? { field("agoraLiveSimpleVO").map { AgoraLiveSimpleVOValue(raw: $0) } }
            var followed: Int64? { KakaRemoteClient.userID(field("followed")) }
            var labelId: [Any]? { field("labelId") as? [Any] }
            var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
            var isAgent: Bool? { field("isAgent") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverAnchorOnline(tagId: Int64? = nil, awardId: Int64? = nil, currentPage: Int? = nil, pageSize: Int? = nil, onlineStatus: Int? = nil, countryIds: String? = nil, isFollow: Int? = nil, isInviteVersion: Int? = nil, inviterId: Int64? = nil) async throws -> DiscoverAnchorOnlineResult {
        try await execute(.discoverAnchorOnline(tagId: tagId, awardId: awardId, currentPage: currentPage, pageSize: pageSize, onlineStatus: onlineStatus, countryIds: countryIds, isFollow: isFollow, isInviteVersion: isInviteVersion, inviterId: inviterId))
    }

    struct DiscoverAnchorLiveResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var icon: String? { field("icon") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var groupStatus: Int64? { KakaRemoteClient.userID(field("groupStatus")) }
            var countryId: String? { field("countryId") as? String }
            var birthday: Any? { field("birthday") }
            var yxAccid: String? { field("yxAccid") as? String }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var anchorLevelName: String? { field("anchorLevelName") as? String }
            var anchorRanking: Int64? { KakaRemoteClient.userID(field("anchorRanking")) }
            var liveFlag: Int64? { KakaRemoteClient.userID(field("liveFlag")) }
            var liveUrl: String? { field("liveUrl") as? String }
            var liveUrlFlv: String? { field("liveUrlFlv") as? String }
            var liveUrlHls: String? { field("liveUrlHls") as? String }
            struct AgoraLiveSimpleVOValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var yxRoomId: String? { field("yxRoomId") as? String }
                var agoraChannelId: String? { field("agoraChannelId") as? String }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var liveDescribe: String? { field("liveDescribe") as? String }
                var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
            }
            var agoraLiveSimpleVO: AgoraLiveSimpleVOValue? { field("agoraLiveSimpleVO").map { AgoraLiveSimpleVOValue(raw: $0) } }
            var followed: Int64? { KakaRemoteClient.userID(field("followed")) }
            var labelId: [Any]? { field("labelId") as? [Any] }
            var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
            var isAgent: Bool? { field("isAgent") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverAnchorLive(tagId: Int64? = nil, awardId: Int64? = nil, currentPage: Int? = nil, pageSize: Int? = nil, onlineStatus: Int? = nil, countryIds: String? = nil, isFollow: Int? = nil, isInviteVersion: Int? = nil, inviterId: Int64? = nil) async throws -> DiscoverAnchorLiveResult {
        try await execute(.discoverAnchorLive(tagId: tagId, awardId: awardId, currentPage: currentPage, pageSize: pageSize, onlineStatus: onlineStatus, countryIds: countryIds, isFollow: isFollow, isInviteVersion: isInviteVersion, inviterId: inviterId))
    }

    struct DiscoverSearchResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var icon: String? { field("icon") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var groupStatus: Int64? { KakaRemoteClient.userID(field("groupStatus")) }
            var countryId: String? { field("countryId") as? String }
            var birthday: Any? { field("birthday") }
            var yxAccid: String? { field("yxAccid") as? String }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var anchorLevelName: String? { field("anchorLevelName") as? String }
            var anchorRanking: Int64? { KakaRemoteClient.userID(field("anchorRanking")) }
            var liveFlag: Int64? { KakaRemoteClient.userID(field("liveFlag")) }
            var liveUrl: String? { field("liveUrl") as? String }
            var liveUrlFlv: String? { field("liveUrlFlv") as? String }
            var liveUrlHls: String? { field("liveUrlHls") as? String }
            struct AgoraLiveSimpleVOValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var yxRoomId: String? { field("yxRoomId") as? String }
                var agoraChannelId: String? { field("agoraChannelId") as? String }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var liveDescribe: String? { field("liveDescribe") as? String }
                var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
            }
            var agoraLiveSimpleVO: AgoraLiveSimpleVOValue? { field("agoraLiveSimpleVO").map { AgoraLiveSimpleVOValue(raw: $0) } }
            var followed: Int64? { KakaRemoteClient.userID(field("followed")) }
            var labelId: [Any]? { field("labelId") as? [Any] }
            var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
            var isAgent: Bool? { field("isAgent") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverSearch(condition: String? = nil, pageNum: Int? = nil, pageSize: Int? = nil, type: String? = nil) async throws -> DiscoverSearchResult {
        try await execute(.discoverSearch(condition: condition, pageNum: pageNum, pageSize: pageSize, type: type))
    }

    struct DiscoverSearchRecommendResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var icon: String? { field("icon") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var groupStatus: Int64? { KakaRemoteClient.userID(field("groupStatus")) }
            var countryId: String? { field("countryId") as? String }
            var birthday: Any? { field("birthday") }
            var yxAccid: String? { field("yxAccid") as? String }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var anchorLevelName: String? { field("anchorLevelName") as? String }
            var anchorRanking: Int64? { KakaRemoteClient.userID(field("anchorRanking")) }
            var liveFlag: Int64? { KakaRemoteClient.userID(field("liveFlag")) }
            var liveUrl: String? { field("liveUrl") as? String }
            var liveUrlFlv: String? { field("liveUrlFlv") as? String }
            var liveUrlHls: String? { field("liveUrlHls") as? String }
            struct AgoraLiveSimpleVOValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var yxRoomId: String? { field("yxRoomId") as? String }
                var agoraChannelId: String? { field("agoraChannelId") as? String }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var liveDescribe: String? { field("liveDescribe") as? String }
                var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
            }
            var agoraLiveSimpleVO: AgoraLiveSimpleVOValue? { field("agoraLiveSimpleVO").map { AgoraLiveSimpleVOValue(raw: $0) } }
            var followed: Int64? { KakaRemoteClient.userID(field("followed")) }
            var labelId: [Any]? { field("labelId") as? [Any] }
            var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
            var isAgent: Bool? { field("isAgent") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverSearchRecommend(condition: String? = nil, pageNum: Int? = nil, pageSize: Int? = nil, type: String? = nil) async throws -> DiscoverSearchRecommendResult {
        try await execute(.discoverSearchRecommend(condition: condition, pageNum: pageNum, pageSize: pageSize, type: type))
    }

    struct DiscoverCountryResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var anchorCountryCode: String? { field("anchorCountryCode") as? String }
            var weight: Int64? { KakaRemoteClient.userID(field("weight")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverCountry(type: Int? = nil) async throws -> DiscoverCountryResult {
        try await execute(.discoverCountry(type: type))
    }

    struct DiscoverLivePoolResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var createTime: Any? { field("createTime") }
            var updateTime: Any? { field("updateTime") }
            var liveDescribe: String? { field("liveDescribe") as? String }
            var liveName: String? { field("liveName") as? String }
            var backgroundImgUrl: String? { field("backgroundImgUrl") as? String }
            var announcement: String? { field("announcement") as? String }
            var agoraChannelId: String? { field("agoraChannelId") as? String }
            var yxRoomId: String? { field("yxRoomId") as? String }
            var liveRoomState: Int64? { KakaRemoteClient.userID(field("liveRoomState")) }
            var lastLiveTime: Any? { field("lastLiveTime") }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
            var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
            var unitPrice: Int64? { KakaRemoteClient.userID(field("unitPrice")) }
            var hotScore: Int64? { KakaRemoteClient.userID(field("hotScore")) }
            var configTemplateId: Int64? { KakaRemoteClient.userID(field("configTemplateId")) }
            var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
            var icon: String? { field("icon") as? String }
            var nickname: String? { field("nickname") as? String }
            var followFlag: Int64? { KakaRemoteClient.userID(field("followFlag")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var anchorLevelName: String? { field("anchorLevelName") as? String }
            var groupStatus: Int64? { KakaRemoteClient.userID(field("groupStatus")) }
            var userStatus: Int64? { KakaRemoteClient.userID(field("userStatus")) }
            var expandMap: Any? { field("expandMap") }
            var isBlockUser: Int64? { KakaRemoteClient.userID(field("isBlockUser")) }
            var whoBlock: Int64? { KakaRemoteClient.userID(field("whoBlock")) }
            var liveWishList: [Any]? { field("liveWishList") as? [Any] }
            var clickAgreement: Bool? { field("clickAgreement") as? Bool }
            var countryId: String? { field("countryId") as? String }
            var currentAnchorRank: Int64? { KakaRemoteClient.userID(field("currentAnchorRank")) }
            var top1UserIcon: String? { field("top1UserIcon") as? String }
            var top1UserScore: Decimal? { decimalField("top1UserScore") }
            var wheelEnabled: Int64? { KakaRemoteClient.userID(field("wheelEnabled")) }
            var bigBrotherList: Any? { field("bigBrotherList") }
            var sysTipConfig: Any? { field("sysTipConfig") }
            var recommendLiveAnchorList: [Any]? { field("recommendLiveAnchorList") as? [Any] }
            var weekIncome: Int64? { KakaRemoteClient.userID(field("weekIncome")) }
            var currentLiveIncome: Int64? { KakaRemoteClient.userID(field("currentLiveIncome")) }
            var headFrame: String? { field("headFrame") as? String }
            var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
            var pkId: String? { field("pkId") as? String }
            var pkCounter: Int64? { KakaRemoteClient.userID(field("pkCounter")) }
            var pkDuration: Int64? { KakaRemoteClient.userID(field("pkDuration")) }
            struct PkOppsiteUserDataValue: KakaV2Payload {
                let raw: Any
                var nickname: String? { field("nickname") as? String }
                var icon: String? { field("icon") as? String }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var agoraChannelId: String? { field("agoraChannelId") as? String }
                var pkCounter: Int64? { KakaRemoteClient.userID(field("pkCounter")) }
                var oppositeBlockedMe: Bool? { field("oppositeBlockedMe") as? Bool }
            }
            var pkOppsiteUserData: PkOppsiteUserDataValue? { field("pkOppsiteUserData").map { PkOppsiteUserDataValue(raw: $0) } }
            var muteStatus: Int64? { KakaRemoteClient.userID(field("muteStatus")) }
            var diamondGiftActive: Int64? { KakaRemoteClient.userID(field("diamondGiftActive")) }
            var rocketPromote: Int64? { KakaRemoteClient.userID(field("rocketPromote")) }
            var rocketLvNo: Int64? { KakaRemoteClient.userID(field("rocketLvNo")) }
            var medals: [Any]? { field("medals") as? [Any] }
            var chatBubble: String? { field("chatBubble") as? String }
            var chatBubbleMirror: String? { field("chatBubbleMirror") as? String }
            var chatBubbleAnchor: String? { field("chatBubbleAnchor") as? String }
            var cardFrameAnchor: String? { field("cardFrameAnchor") as? String }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverLivePool(currentPage: Int? = nil, pageSize: Int? = nil, ids: [Int64]? = nil, ignoreAnchorIds: [Int64]? = nil, isMiddleEast: Bool? = nil, countryIds: String? = nil) async throws -> DiscoverLivePoolResult {
        try await execute(.discoverLivePool(currentPage: currentPage, pageSize: pageSize, ids: ids, ignoreAnchorIds: ignoreAnchorIds, isMiddleEast: isMiddleEast, countryIds: countryIds))
    }

    struct DiscoverLivePkRankResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var contribution: Int64? { KakaRemoteClient.userID(field("contribution")) }
            var userLevelName: String? { field("userLevelName") as? String }
            var countryId: String? { field("countryId") as? String }
            var vipFlag: Bool? { field("vipFlag") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverLivePkRank(pkId: String, anchorId: Int64) async throws -> DiscoverLivePkRankResult {
        try await execute(.discoverLivePkRank(pkId: pkId, anchorId: anchorId))
    }

    struct DiscoverUserRankResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var userYxAccid: String? { field("userYxAccid") as? String }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var headFrame: String? { field("headFrame") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var countryId: String? { field("countryId") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var followFlag: Int64? { KakaRemoteClient.userID(field("followFlag")) }
            var anchorUid: Int64? { KakaRemoteClient.userID(field("anchorUid")) }
            var anchorYxAccid: String? { field("anchorYxAccid") as? String }
            var anchorNickname: String? { field("anchorNickname") as? String }
            var anchorIcon: String? { field("anchorIcon") as? String }
            var anchorHeadFrame: String? { field("anchorHeadFrame") as? String }
            var anchorGender: Int64? { KakaRemoteClient.userID(field("anchorGender")) }
            var costNum: Int64? { KakaRemoteClient.userID(field("costNum")) }
            struct AnchorRewardsValue: KakaV2Payload {
                let raw: Any
                var itemType: Int64? { KakaRemoteClient.userID(field("itemType")) }
                var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
                var itemName: String? { field("itemName") as? String }
                var itemIcon: String? { field("itemIcon") as? String }
                var quantity: Int64? { KakaRemoteClient.userID(field("quantity")) }
                var durationDays: Int64? { KakaRemoteClient.userID(field("durationDays")) }
            }
            var anchorRewards: [AnchorRewardsValue]? { (field("anchorRewards") as? [Any])?.map { AnchorRewardsValue(raw: $0) } }
            struct UserRewardsValue: KakaV2Payload {
                let raw: Any
                var itemType: Int64? { KakaRemoteClient.userID(field("itemType")) }
                var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
                var itemName: String? { field("itemName") as? String }
                var itemIcon: String? { field("itemIcon") as? String }
                var quantity: Int64? { KakaRemoteClient.userID(field("quantity")) }
                var durationDays: Int64? { KakaRemoteClient.userID(field("durationDays")) }
            }
            var userRewards: [UserRewardsValue]? { (field("userRewards") as? [Any])?.map { UserRewardsValue(raw: $0) } }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
        var myRank: Any? { field("myRank") }
    }
    func discoverUserRank(boardType: String, period: String) async throws -> DiscoverUserRankResult {
        try await execute(.discoverUserRank(boardType: boardType, period: period))
    }

    struct MomentsLikeResult: KakaV2Payload {
        let raw: Any
        var success: Bool? { field("success") as? Bool }
    }
    func momentsLike(id: Int64, optionType: Int) async throws -> MomentsLikeResult {
        try await execute(.momentsLike(id: id, optionType: optionType))
    }

    struct MomentsGetCommentsResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var createTime: Any? { field("createTime") }
            var commentContent: String? { field("commentContent") as? String }
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var parentCommentId: Int64? { KakaRemoteClient.userID(field("parentCommentId")) }
            struct SubCommentsValue: KakaV2Payload {
                let raw: Any
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var nickname: String? { field("nickname") as? String }
                var icon: String? { field("icon") as? String }
                var createTime: Any? { field("createTime") }
                var commentContent: String? { field("commentContent") as? String }
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var parentCommentId: Int64? { KakaRemoteClient.userID(field("parentCommentId")) }
                var subComments: [Any]? { field("subComments") as? [Any] }
            }
            var subComments: [SubCommentsValue]? { (field("subComments") as? [Any])?.map { SubCommentsValue(raw: $0) } }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func momentsGetComments(friendsCircleId: Int64, currentPage: Int? = nil, pageSize: Int? = nil) async throws -> MomentsGetCommentsResult {
        try await execute(.momentsGetComments(friendsCircleId: friendsCircleId, currentPage: currentPage, pageSize: pageSize))
    }

    struct MomentsCommentResult: KakaV2Payload {
        let raw: Any
        var success: Bool? { field("success") as? Bool }
    }
    func momentsComment(friendsCircleId: Int64, commentContent: String, parentCommentId: Int64? = nil) async throws -> MomentsCommentResult {
        try await execute(.momentsComment(friendsCircleId: friendsCircleId, commentContent: commentContent, parentCommentId: parentCommentId))
    }

    struct MomentsCreateResult: KakaV2Payload {
        let raw: Any
        var published: Bool? { field("published") as? Bool }
        var friendsCircleId: Int64? { KakaRemoteClient.userID(field("friendsCircleId")) }
        var currentLevel: Int64? { KakaRemoteClient.userID(field("currentLevel")) }
        var targetLevel: Int64? { KakaRemoteClient.userID(field("targetLevel")) }
        var recommendPrice: Decimal? { decimalField("recommendPrice") }
        var recommendBatchNo: String? { field("recommendBatchNo") as? String }
        var recommendDiamondNum: Int64? { KakaRemoteClient.userID(field("recommendDiamondNum")) }
        var validImgUrls: [String]? { field("validImgUrls") as? [String] }
    }
    func momentsCreate(textContent: String, imgUrls: [String]? = nil, displayRange: Int? = nil) async throws -> MomentsCreateResult {
        try await execute(.momentsCreate(textContent: textContent, imgUrls: imgUrls, displayRange: displayRange))
    }

    struct DiscoverAnchorFollowResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var icon: String? { field("icon") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var groupStatus: Int64? { KakaRemoteClient.userID(field("groupStatus")) }
            var countryId: String? { field("countryId") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var anchorLevelName: String? { field("anchorLevelName") as? String }
            var anchorRanking: Int64? { KakaRemoteClient.userID(field("anchorRanking")) }
            var liveFlag: Int64? { KakaRemoteClient.userID(field("liveFlag")) }
            var liveUrl: String? { field("liveUrl") as? String }
            var liveUrlFlv: String? { field("liveUrlFlv") as? String }
            var liveUrlHls: String? { field("liveUrlHls") as? String }
            struct AgoraLiveSimpleVOValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var yxRoomId: String? { field("yxRoomId") as? String }
                var agoraChannelId: String? { field("agoraChannelId") as? String }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var liveDescribe: String? { field("liveDescribe") as? String }
                var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
            }
            var agoraLiveSimpleVO: AgoraLiveSimpleVOValue? { field("agoraLiveSimpleVO").map { AgoraLiveSimpleVOValue(raw: $0) } }
            var followed: Int64? { KakaRemoteClient.userID(field("followed")) }
            var labelId: [String]? { field("labelId") as? [String] }
            var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
            var coverVideoUrl: String? { field("coverVideoUrl") as? String }
            var hasCoverVideo: Bool? { field("hasCoverVideo") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverAnchorFollow(currentPage: Int? = nil, pageSize: Int? = nil) async throws -> DiscoverAnchorFollowResult {
        try await execute(.discoverAnchorFollow(currentPage: currentPage, pageSize: pageSize))
    }

    struct DiscoverAnchorNewResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var groupStatus: Int64? { KakaRemoteClient.userID(field("groupStatus")) }
            var countryId: String? { field("countryId") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var anchorLevelName: String? { field("anchorLevelName") as? String }
            var agoraLiveSimpleVO: Any? { field("agoraLiveSimpleVO") }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverAnchorNew(currentPage: Int? = nil, pageSize: Int? = nil, countryIds: String? = nil) async throws -> DiscoverAnchorNewResult {
        try await execute(.discoverAnchorNew(currentPage: currentPage, pageSize: pageSize, countryIds: countryIds))
    }

    struct MomentsImgCheckResult: KakaV2Payload {
        let raw: Any
        var success: Bool? { field("success") as? Bool }
    }
    func momentsImgCheck(imgUrls: [String]? = nil) async throws -> MomentsImgCheckResult {
        try await execute(.momentsImgCheck(imgUrls: imgUrls))
    }

    struct MomentsPublishConfigResult: KakaV2Payload {
        let raw: Any
        var publishEnabled: Bool? { field("publishEnabled") as? Bool }
        var imageUploadEnabled: Bool? { field("imageUploadEnabled") as? Bool }
    }
    func momentsPublishConfig() async throws -> MomentsPublishConfigResult {
        try await execute(.momentsPublishConfig())
    }

    struct DiscoverLiveReceiveRankResult: KakaV2Payload {
        let raw: Any
        struct AnchorReceiveRankListValue: KakaV2Payload {
            let raw: Any
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var costNum: Int64? { KakaRemoteClient.userID(field("costNum")) }
            var headFrame: String? { field("headFrame") as? String }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
        }
        var anchorReceiveRankList: [AnchorReceiveRankListValue]? { (field("anchorReceiveRankList") as? [Any])?.map { AnchorReceiveRankListValue(raw: $0) } }
        var currentAnchorRank: Int64? { KakaRemoteClient.userID(field("currentAnchorRank")) }
        var costNum: Int64? { KakaRemoteClient.userID(field("costNum")) }
        struct MedalsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var medalName: String? { field("medalName") as? String }
            var fontColor: String? { field("fontColor") as? String }
            var medalImageUrl: String? { field("medalImageUrl") as? String }
        }
        var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
    }
    func discoverLiveReceiveRank(rankType: String, anchorUserId: Int64) async throws -> DiscoverLiveReceiveRankResult {
        try await execute(.discoverLiveReceiveRank(rankType: rankType, anchorUserId: anchorUserId))
    }

    struct DiscoverLiveContributionRankResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var level: String? { field("level") as? String }
            var countryId: String? { field("countryId") as? String }
            var vipExpireTime: Int64? { KakaRemoteClient.userID(field("vipExpireTime")) }
            var isVip: Bool? { field("isVip") as? Bool }
            var income: Int64? { KakaRemoteClient.userID(field("income")) }
            var totalDiamond: Int64? { KakaRemoteClient.userID(field("totalDiamond")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverLiveContributionRank(anchorId: Int64, roomId: Int64) async throws -> DiscoverLiveContributionRankResult {
        try await execute(.discoverLiveContributionRank(anchorId: anchorId, roomId: roomId))
    }

    struct DiscoverLiveGiftRecordResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var countryId: String? { field("countryId") as? String }
            var giftImg: String? { field("giftImg") as? String }
            var giftCount: Int64? { KakaRemoteClient.userID(field("giftCount")) }
            var createTime: Int64? { KakaRemoteClient.userID(field("createTime")) }
            var formattedTime: String? { field("formattedTime") as? String }
            var recordType: Int64? { KakaRemoteClient.userID(field("recordType")) }
            var levelCode: Int64? { KakaRemoteClient.userID(field("levelCode")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverLiveGiftRecord(roomId: Int64, currentPage: Int? = nil, pageSize: Int? = nil) async throws -> DiscoverLiveGiftRecordResult {
        try await execute(.discoverLiveGiftRecord(roomId: roomId, currentPage: currentPage, pageSize: pageSize))
    }

    struct DiscoverLiveWishTop6Result: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var totalDia: Int64? { KakaRemoteClient.userID(field("totalDia")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverLiveWishTop6(roomId: Int64, anchorId: Int64) async throws -> DiscoverLiveWishTop6Result {
        try await execute(.discoverLiveWishTop6(roomId: roomId, anchorId: anchorId))
    }

    func discoverLiveWishRate(roomId: Int64, rating: Int) async throws -> Acknowledgement {
        try await execute(.discoverLiveWishRate(roomId: roomId, rating: rating))
    }

    struct DiscoverLiveActivityPanelResult: KakaV2Payload {
        let raw: Any
        var carouselIntervalMs: Int64? { KakaRemoteClient.userID(field("carouselIntervalMs")) }
        struct ExposureListValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var activityType: String? { field("activityType") as? String }
            var coverUrl: String? { field("coverUrl") as? String }
            var coverFormat: String? { field("coverFormat") as? String }
            var carouselSeq: Int64? { KakaRemoteClient.userID(field("carouselSeq")) }
        }
        var exposureList: [ExposureListValue]? { (field("exposureList") as? [Any])?.map { ExposureListValue(raw: $0) } }
        struct LaunchListValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var activityCode: String? { field("activityCode") as? String }
            var activityType: String? { field("activityType") as? String }
            var coverUrl: String? { field("coverUrl") as? String }
            var coverFormat: String? { field("coverFormat") as? String }
            var guideText: String? { field("guideText") as? String }
            var remainDays: Int64? { KakaRemoteClient.userID(field("remainDays")) }
            var carouselSeq: Int64? { KakaRemoteClient.userID(field("carouselSeq")) }
        }
        var launchList: [LaunchListValue]? { (field("launchList") as? [Any])?.map { LaunchListValue(raw: $0) } }
    }
    func discoverLiveActivityPanel() async throws -> DiscoverLiveActivityPanelResult {
        try await execute(.discoverLiveActivityPanel())
    }

    struct DiscoverLiveActivityConfigResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var liveName: String? { field("liveName") as? String }
            var liveIcon: String? { field("liveIcon") as? String }
            var liveLink: String? { field("liveLink") as? String }
            var livePortUse: String? { field("livePortUse") as? String }
            var openType: Int64? { KakaRemoteClient.userID(field("openType")) }
            var activityStatus: Int64? { KakaRemoteClient.userID(field("activityStatus")) }
            var countDownNum: Int64? { KakaRemoteClient.userID(field("countDownNum")) }
            var screenName: String? { field("screenName") as? String }
            var beginTime: Int64? { KakaRemoteClient.userID(field("beginTime")) }
            var endTime: Int64? { KakaRemoteClient.userID(field("endTime")) }
            var exposureType: Int64? { KakaRemoteClient.userID(field("exposureType")) }
            var doublingStartDate: Int64? { KakaRemoteClient.userID(field("doublingStartDate")) }
            var doublingEndDate: Int64? { KakaRemoteClient.userID(field("doublingEndDate")) }
            var liveFlameIcon: String? { field("liveFlameIcon") as? String }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverLiveActivityConfig() async throws -> DiscoverLiveActivityConfigResult {
        try await execute(.discoverLiveActivityConfig())
    }

    struct DiscoverLiveGiftTipResult: KakaV2Payload {
        let raw: Any
        var isOpen: Bool? { field("isOpen") as? Bool }
        struct GiftValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var name: String? { field("name") as? String }
            var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
            var giftSmallImg: String? { field("giftSmallImg") as? String }
            var giftImg: String? { field("giftImg") as? String }
            var vaild: Int64? { KakaRemoteClient.userID(field("vaild")) }
            var category: String? { field("category") as? String }
            var unlock: String? { field("unlock") as? String }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var weight: Int64? { KakaRemoteClient.userID(field("weight")) }
            var giftTypeV2: Int64? { KakaRemoteClient.userID(field("giftTypeV2")) }
            var giftShowRang: String? { field("giftShowRang") as? String }
            var giftDisplayScene: String? { field("giftDisplayScene") as? String }
            var isOpenBatch: Int64? { KakaRemoteClient.userID(field("isOpenBatch")) }
            var batchTriggerNum: Int64? { KakaRemoteClient.userID(field("batchTriggerNum")) }
            var batchBannerUrl: String? { field("batchBannerUrl") as? String }
            var giftRackBannerUrl: String? { field("giftRackBannerUrl") as? String }
            var giftRackJumpUrl: String? { field("giftRackJumpUrl") as? String }
            var giftRackBannerShowType: Int64? { KakaRemoteClient.userID(field("giftRackBannerShowType")) }
            var bannerUrl: String? { field("bannerUrl") as? String }
            var tempId: Int64? { KakaRemoteClient.userID(field("tempId")) }
            var maxRatio: Decimal? { decimalField("maxRatio") }
            var badgeCode: String? { field("badgeCode") as? String }
            var badgeImageUrl: String? { field("badgeImageUrl") as? String }
            var mysteryBoxConfigId: Int64? { KakaRemoteClient.userID(field("mysteryBoxConfigId")) }
            var guardianLevel: Int64? { KakaRemoteClient.userID(field("guardianLevel")) }
            var isNew: Int64? { KakaRemoteClient.userID(field("isNew")) }
        }
        var gift: GiftValue? { field("gift").map { GiftValue(raw: $0) } }
    }
    func discoverLiveGiftTip(roomId: Int64) async throws -> DiscoverLiveGiftTipResult {
        try await execute(.discoverLiveGiftTip(roomId: roomId))
    }

    struct DiscoverLiveLuckyWhisperResult: KakaV2Payload {
        let raw: Any
        var stayThreshold: Int64? { KakaRemoteClient.userID(field("stayThreshold")) }
        var userType: String? { field("userType") as? String }
        struct DefaultGiftValue: KakaV2Payload {
            let raw: Any
            var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
            var tempId: Int64? { KakaRemoteClient.userID(field("tempId")) }
            var giftName: String? { field("giftName") as? String }
            var giftIcon: String? { field("giftIcon") as? String }
            var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
        }
        var defaultGift: DefaultGiftValue? { field("defaultGift").map { DefaultGiftValue(raw: $0) } }
    }
    func discoverLiveLuckyWhisper(roomId: Int64? = nil) async throws -> DiscoverLiveLuckyWhisperResult {
        try await execute(.discoverLiveLuckyWhisper(roomId: roomId))
    }

    struct DiscoverLiveRoomRecommendResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            var icon: String? { field("icon") as? String }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func discoverLiveRoomRecommend(anchorId: Int64) async throws -> DiscoverLiveRoomRecommendResult {
        try await execute(.discoverLiveRoomRecommend(anchorId: anchorId))
    }

    func feedbackSave(feedbackType: String, targetUserId: Int64? = nil, roomId: Int64? = nil, suggestion: String? = nil, email: String? = nil, pics: [String]? = nil) async throws -> Acknowledgement {
        try await execute(.feedbackSave(feedbackType: feedbackType, targetUserId: targetUserId, roomId: roomId, suggestion: suggestion, email: email, pics: pics))
    }

    struct FeedbackGetFeedbackTypeResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var value: String? { field("value") as? String }
            var name: String? { field("name") as? String }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func feedbackGetFeedbackType() async throws -> FeedbackGetFeedbackTypeResult {
        try await execute(.feedbackGetFeedbackType())
    }

    struct FeedbackMyListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var feedbackType: String? { field("feedbackType") as? String }
            var typeName: String? { field("typeName") as? String }
            var suggestion: String? { field("suggestion") as? String }
            var handleStatus: Int64? { KakaRemoteClient.userID(field("handleStatus")) }
            var lastReply: String? { field("lastReply") as? String }
            var highRisk: Int64? { KakaRemoteClient.userID(field("highRisk")) }
            var createTime: Int64? { KakaRemoteClient.userID(field("createTime")) }
            var handleTime: Int64? { KakaRemoteClient.userID(field("handleTime")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func feedbackMyList(language: String? = nil, page: Int? = nil, size: Int? = nil) async throws -> FeedbackMyListResult {
        try await execute(.feedbackMyList(language: language, page: page, size: size))
    }

    struct GiftBackpackListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var backpackId: Int64? { KakaRemoteClient.userID(field("backpackId")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
            var quantity: Int64? { KakaRemoteClient.userID(field("quantity")) }
            var expireTime: Any? { field("expireTime") }
            var createTime: Any? { field("createTime") }
            var giftName: String? { field("giftName") as? String }
            var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
            var giftIcon: String? { field("giftIcon") as? String }
            var giftSvga: String? { field("giftSvga") as? String }
            var giftTypeV2: Int64? { KakaRemoteClient.userID(field("giftTypeV2")) }
            var giftDisplayScene: String? { field("giftDisplayScene") as? String }
            var isOpenBatch: Int64? { KakaRemoteClient.userID(field("isOpenBatch")) }
            var batchTriggerNum: Int64? { KakaRemoteClient.userID(field("batchTriggerNum")) }
            var remainingTimeDesc: String? { field("remainingTimeDesc") as? String }
            var sendable: Bool? { field("sendable") as? Bool }
            var mysteryBoxFlag: Int64? { KakaRemoteClient.userID(field("mysteryBoxFlag")) }
            var remainSeconds: Int64? { KakaRemoteClient.userID(field("remainSeconds")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func giftBackpackList(scene: String? = nil, page: Int? = nil, pageSize: Int? = nil) async throws -> GiftBackpackListResult {
        try await execute(.giftBackpackList(scene: scene, page: page, pageSize: pageSize))
    }

    struct GiftBackpackSendResult: KakaV2Payload {
        let raw: Any
        var success: Bool? { field("success") as? Bool }
        var remainingQuantity: Int64? { KakaRemoteClient.userID(field("remainingQuantity")) }
        var message: String? { field("message") as? String }
    }
    func giftBackpackSend(yxAccidList: [String], giftId: Int, num: Int, scene: String, liveRoomId: Int64? = nil, channelId: String? = nil, tempId: Int64? = nil, unlockType: Int? = nil, pkState: Int? = nil) async throws -> GiftBackpackSendResult {
        try await execute(.giftBackpackSend(yxAccidList: yxAccidList, giftId: giftId, num: num, scene: scene, liveRoomId: liveRoomId, channelId: channelId, tempId: tempId, unlockType: unlockType, pkState: pkState))
    }

    struct GiftBackpackSendBatchResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        var success: Int64? { KakaRemoteClient.userID(field("success")) }
        struct ItemsValue: KakaV2Payload {
            let raw: Any
            var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
            var num: Int64? { KakaRemoteClient.userID(field("num")) }
            var success: Bool? { field("success") as? Bool }
            var code: String? { field("code") as? String }
            var message: String? { field("message") as? String }
        }
        var items: [ItemsValue]? { (field("items") as? [Any])?.map { ItemsValue(raw: $0) } }
    }
    func giftBackpackSendBatch(items: [KakaV2Request.GiftItem], yxAccidList: [String], scene: String, liveRoomId: Int64? = nil, channelId: String? = nil, tempId: Int64? = nil, unlockType: Int? = nil, pkState: Int? = nil) async throws -> GiftBackpackSendBatchResult {
        try await execute(.giftBackpackSendBatch(items: items, yxAccidList: yxAccidList, scene: scene, liveRoomId: liveRoomId, channelId: channelId, tempId: tempId, unlockType: unlockType, pkState: pkState))
    }

    struct GiftBackpackHasItemsResult: KakaV2Payload {
        let raw: Any
        var hasItems: Bool? { field("hasItems") as? Bool }
    }
    func giftBackpackHasItems() async throws -> GiftBackpackHasItemsResult {
        try await execute(.giftBackpackHasItems())
    }

    struct GiftListV4Result: KakaV2Payload {
        let raw: Any
        struct TabsValue: KakaV2Payload {
            let raw: Any
            var tabCode: String? { field("tabCode") as? String }
            var tabName: String? { field("tabName") as? String }
            var tabSort: Int64? { KakaRemoteClient.userID(field("tabSort")) }
            var isDefault: Bool? { field("isDefault") as? Bool }
            struct GiftsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var name: String? { field("name") as? String }
                var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
                var giftSmallImg: String? { field("giftSmallImg") as? String }
                var giftImg: String? { field("giftImg") as? String }
                var vaild: Int64? { KakaRemoteClient.userID(field("vaild")) }
                var category: String? { field("category") as? String }
                var unlock: String? { field("unlock") as? String }
                var level: Int64? { KakaRemoteClient.userID(field("level")) }
                var weight: Int64? { KakaRemoteClient.userID(field("weight")) }
                var giftTypeV2: Int64? { KakaRemoteClient.userID(field("giftTypeV2")) }
                var giftShowRang: String? { field("giftShowRang") as? String }
                var giftDisplayScene: String? { field("giftDisplayScene") as? String }
                var isOpenBatch: Int64? { KakaRemoteClient.userID(field("isOpenBatch")) }
                var batchTriggerNum: Int64? { KakaRemoteClient.userID(field("batchTriggerNum")) }
                var batchBannerUrl: String? { field("batchBannerUrl") as? String }
                var giftRackBannerUrl: String? { field("giftRackBannerUrl") as? String }
                var giftRackJumpUrl: String? { field("giftRackJumpUrl") as? String }
                var giftRackBannerShowType: Int64? { KakaRemoteClient.userID(field("giftRackBannerShowType")) }
                var bannerUrl: String? { field("bannerUrl") as? String }
                var tempId: Int64? { KakaRemoteClient.userID(field("tempId")) }
                var maxRatio: Decimal? { decimalField("maxRatio") }
                var badgeCode: String? { field("badgeCode") as? String }
                var badgeImageUrl: String? { field("badgeImageUrl") as? String }
                var mysteryBoxConfigId: Int64? { KakaRemoteClient.userID(field("mysteryBoxConfigId")) }
                var guardianLevel: Int64? { KakaRemoteClient.userID(field("guardianLevel")) }
                var isNew: Int64? { KakaRemoteClient.userID(field("isNew")) }
            }
            var gifts: [GiftsValue]? { (field("gifts") as? [Any])?.map { GiftsValue(raw: $0) } }
        }
        var tabs: [TabsValue]? { (field("tabs") as? [Any])?.map { TabsValue(raw: $0) } }
        struct InfoValue: KakaV2Payload {
            let raw: Any
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var draft: Decimal? { decimalField("draft") }
        }
        var info: InfoValue? { field("info").map { InfoValue(raw: $0) } }
    }
    func giftListV4(scene: String, anchorId: Int64? = nil, roomTempLevel: String? = nil) async throws -> GiftListV4Result {
        try await execute(.giftListV4(scene: scene, anchorId: anchorId, roomTempLevel: roomTempLevel))
    }

    struct GiftListV3Result: KakaV2Payload {
        let raw: Any
        struct GiftListValue: KakaV2Payload {
            let raw: Any
            var total: Int64? { KakaRemoteClient.userID(field("total")) }
            struct RowsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var name: String? { field("name") as? String }
                var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
                var giftSmallImg: String? { field("giftSmallImg") as? String }
                var giftImg: String? { field("giftImg") as? String }
                var vaild: Int64? { KakaRemoteClient.userID(field("vaild")) }
                var category: String? { field("category") as? String }
                var unlock: String? { field("unlock") as? String }
                var level: Int64? { KakaRemoteClient.userID(field("level")) }
                var weight: Int64? { KakaRemoteClient.userID(field("weight")) }
                var giftTypeV2: Int64? { KakaRemoteClient.userID(field("giftTypeV2")) }
                var giftShowRang: String? { field("giftShowRang") as? String }
                var giftDisplayScene: String? { field("giftDisplayScene") as? String }
                var isOpenBatch: Int64? { KakaRemoteClient.userID(field("isOpenBatch")) }
                var batchTriggerNum: Int64? { KakaRemoteClient.userID(field("batchTriggerNum")) }
                var batchBannerUrl: String? { field("batchBannerUrl") as? String }
                var giftRackBannerUrl: String? { field("giftRackBannerUrl") as? String }
                var giftRackJumpUrl: String? { field("giftRackJumpUrl") as? String }
                var giftRackBannerShowType: Int64? { KakaRemoteClient.userID(field("giftRackBannerShowType")) }
                var bannerUrl: String? { field("bannerUrl") as? String }
                var tempId: Int64? { KakaRemoteClient.userID(field("tempId")) }
                var maxRatio: Decimal? { decimalField("maxRatio") }
                var badgeCode: String? { field("badgeCode") as? String }
                var badgeImageUrl: String? { field("badgeImageUrl") as? String }
                var mysteryBoxConfigId: Int64? { KakaRemoteClient.userID(field("mysteryBoxConfigId")) }
                var guardianLevel: Int64? { KakaRemoteClient.userID(field("guardianLevel")) }
                var isNew: Int64? { KakaRemoteClient.userID(field("isNew")) }
            }
            var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
        }
        var giftList: GiftListValue? { field("giftList").map { GiftListValue(raw: $0) } }
        struct InfoValue: KakaV2Payload {
            let raw: Any
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var draft: Decimal? { decimalField("draft") }
        }
        var info: InfoValue? { field("info").map { InfoValue(raw: $0) } }
    }
    func giftListV3(scene: String, anchorId: Int64? = nil, roomTempLevel: String? = nil) async throws -> GiftListV3Result {
        try await execute(.giftListV3(scene: scene, anchorId: anchorId, roomTempLevel: roomTempLevel))
    }

    struct GiftMuseumResult: KakaV2Payload {
        let raw: Any
        var wallName: String? { field("wallName") as? String }
        var litCount: Int64? { KakaRemoteClient.userID(field("litCount")) }
        var totalCount: Int64? { KakaRemoteClient.userID(field("totalCount")) }
        struct ListValue: KakaV2Payload {
            let raw: Any
            var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
            var giftName: String? { field("giftName") as? String }
            var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
            var giftImg: String? { field("giftImg") as? String }
            var lit: Bool? { field("lit") as? Bool }
            var sendCount: Int64? { KakaRemoteClient.userID(field("sendCount")) }
            var namingUserId: Int64? { KakaRemoteClient.userID(field("namingUserId")) }
            var namingAvatar: String? { field("namingAvatar") as? String }
            var jackpot: Bool? { field("jackpot") as? Bool }
        }
        var list: [ListValue]? { (field("list") as? [Any])?.map { ListValue(raw: $0) } }
        struct GroupsValue: KakaV2Payload {
            let raw: Any
            var groupId: Int64? { KakaRemoteClient.userID(field("groupId")) }
            var groupType: String? { field("groupType") as? String }
            var groupName: String? { field("groupName") as? String }
            var groupIcon: String? { field("groupIcon") as? String }
            var groupTitleImg: String? { field("groupTitleImg") as? String }
            var litCount: Int64? { KakaRemoteClient.userID(field("litCount")) }
            var totalCount: Int64? { KakaRemoteClient.userID(field("totalCount")) }
            var drawGiftId: Int64? { KakaRemoteClient.userID(field("drawGiftId")) }
            var drawGiftPrice: Int64? { KakaRemoteClient.userID(field("drawGiftPrice")) }
            var themeKey: String? { field("themeKey") as? String }
            var cardBgLit: String? { field("cardBgLit") as? String }
            var cardBgUnlit: String? { field("cardBgUnlit") as? String }
            struct CardsValue: KakaV2Payload {
                let raw: Any
                var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
                var giftName: String? { field("giftName") as? String }
                var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
                var giftImg: String? { field("giftImg") as? String }
                var lit: Bool? { field("lit") as? Bool }
                var sendCount: Int64? { KakaRemoteClient.userID(field("sendCount")) }
                var namingUserId: Int64? { KakaRemoteClient.userID(field("namingUserId")) }
                var namingAvatar: String? { field("namingAvatar") as? String }
                var jackpot: Bool? { field("jackpot") as? Bool }
            }
            var cards: [CardsValue]? { (field("cards") as? [Any])?.map { CardsValue(raw: $0) } }
        }
        var groups: [GroupsValue]? { (field("groups") as? [Any])?.map { GroupsValue(raw: $0) } }
    }
    func giftMuseum(anchorId: Int64, type: Int? = nil) async throws -> GiftMuseumResult {
        try await execute(.giftMuseum(anchorId: anchorId, type: type))
    }

    struct GiftGiftDeliveryResult: KakaV2Payload {
        let raw: Any
        var id: Int64? { KakaRemoteClient.userID(field("id")) }
        var giftName: String? { field("giftName") as? String }
        var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
        var giftSmallImg: String? { field("giftSmallImg") as? String }
        var giftImg: String? { field("giftImg") as? String }
        var vaild: Int64? { KakaRemoteClient.userID(field("vaild")) }
    }
    func giftGiftDelivery() async throws -> GiftGiftDeliveryResult {
        try await execute(.giftGiftDelivery())
    }

    struct GuardianPanelResult: KakaV2Payload {
        let raw: Any
        var anchorId: Int64? { KakaRemoteClient.userID(field("anchorId")) }
        var guardianCount: Int64? { KakaRemoteClient.userID(field("guardianCount")) }
        var top1Avatar: String? { field("top1Avatar") as? String }
        var top1Nickname: String? { field("top1Nickname") as? String }
        var top1AvatarFrameId: String? { field("top1AvatarFrameId") as? String }
        var top1LevelCode: Int64? { KakaRemoteClient.userID(field("top1LevelCode")) }
        var top3Avatars: [String]? { field("top3Avatars") as? [String] }
        struct LevelsValue: KakaV2Payload {
            let raw: Any
            var levelCode: Int64? { KakaRemoteClient.userID(field("levelCode")) }
            struct LevelPrivilegeValue: KakaV2Payload {
                let raw: Any
                var levelCode: Int64? { KakaRemoteClient.userID(field("levelCode")) }
                var levelName: String? { field("levelName") as? String }
                struct RewardsValue: KakaV2Payload {
                    let raw: Any
                    var type: String? { field("type") as? String }
                    var id: String? { field("id") as? String }
                    var staticImg: String? { field("staticImg") as? String }
                    var dynamicImg: String? { field("dynamicImg") as? String }
                    var name: String? { field("name") as? String }
                    var sort: Int64? { KakaRemoteClient.userID(field("sort")) }
                }
                var rewards: [RewardsValue]? { (field("rewards") as? [Any])?.map { RewardsValue(raw: $0) } }
                var roomNoticeFlag: Int64? { KakaRemoteClient.userID(field("roomNoticeFlag")) }
                var broadcastRangeCode: Int64? { KakaRemoteClient.userID(field("broadcastRangeCode")) }
                var hasGuardianGift: Bool? { field("hasGuardianGift") as? Bool }
            }
            var levelPrivilege: LevelPrivilegeValue? { field("levelPrivilege").map { LevelPrivilegeValue(raw: $0) } }
            struct PricesValue: KakaV2Payload {
                let raw: Any
                var durationDays: Int64? { KakaRemoteClient.userID(field("durationDays")) }
                var diamondPrice: Int64? { KakaRemoteClient.userID(field("diamondPrice")) }
                var originalPrice: Int64? { KakaRemoteClient.userID(field("originalPrice")) }
                var discountPercent: Int64? { KakaRemoteClient.userID(field("discountPercent")) }
                var hotFlag: Int64? { KakaRemoteClient.userID(field("hotFlag")) }
                var defaultSelect: Int64? { KakaRemoteClient.userID(field("defaultSelect")) }
            }
            var prices: [PricesValue]? { (field("prices") as? [Any])?.map { PricesValue(raw: $0) } }
        }
        var levels: [LevelsValue]? { (field("levels") as? [Any])?.map { LevelsValue(raw: $0) } }
        struct MyGuardianStatusValue: KakaV2Payload {
            let raw: Any
            var bronzeRemainDays: Int64? { KakaRemoteClient.userID(field("bronzeRemainDays")) }
            var silverRemainDays: Int64? { KakaRemoteClient.userID(field("silverRemainDays")) }
            var goldRemainDays: Int64? { KakaRemoteClient.userID(field("goldRemainDays")) }
            var currentActiveLevel: Int64? { KakaRemoteClient.userID(field("currentActiveLevel")) }
            var noticeGuardianLevel: Int64? { KakaRemoteClient.userID(field("noticeGuardianLevel")) }
        }
        var myGuardianStatus: MyGuardianStatusValue? { field("myGuardianStatus").map { MyGuardianStatusValue(raw: $0) } }
    }
    func guardianPanel(anchorId: Int64, source: String? = nil) async throws -> GuardianPanelResult {
        try await execute(.guardianPanel(anchorId: anchorId, source: source))
    }

    func guardianPurchase(anchorId: Int64, levelCode: Int, durationDays: Int) async throws -> Acknowledgement {
        try await execute(.guardianPurchase(anchorId: anchorId, levelCode: levelCode, durationDays: durationDays))
    }

    struct GuardianListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var genderCode: Int64? { KakaRemoteClient.userID(field("genderCode")) }
            var userLevel: Int64? { KakaRemoteClient.userID(field("userLevel")) }
            var isVip: Int64? { KakaRemoteClient.userID(field("isVip")) }
            var currentLevelCode: Int64? { KakaRemoteClient.userID(field("currentLevelCode")) }
            var remainDays: Int64? { KakaRemoteClient.userID(field("remainDays")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
        var hasMore: Bool? { field("hasMore") as? Bool }
    }
    func guardianList(anchorId: Int64, pageNum: Int? = nil, pageSize: Int? = nil) async throws -> GuardianListResult {
        try await execute(.guardianList(anchorId: anchorId, pageNum: pageNum, pageSize: pageSize))
    }

    struct GuardianMyStatusResult: KakaV2Payload {
        let raw: Any
        var bronzeRemainDays: Int64? { KakaRemoteClient.userID(field("bronzeRemainDays")) }
        var silverRemainDays: Int64? { KakaRemoteClient.userID(field("silverRemainDays")) }
        var goldRemainDays: Int64? { KakaRemoteClient.userID(field("goldRemainDays")) }
        var currentActiveLevel: Int64? { KakaRemoteClient.userID(field("currentActiveLevel")) }
        var noticeGuardianLevel: Int64? { KakaRemoteClient.userID(field("noticeGuardianLevel")) }
    }
    func guardianMyStatus(anchorId: Int64) async throws -> GuardianMyStatusResult {
        try await execute(.guardianMyStatus(anchorId: anchorId))
    }

    struct GuardianLevelPrivilegeResult: KakaV2Payload {
        let raw: Any
        var levelCode: Int64? { KakaRemoteClient.userID(field("levelCode")) }
        var levelName: String? { field("levelName") as? String }
        struct RewardsValue: KakaV2Payload {
            let raw: Any
            var type: String? { field("type") as? String }
            var id: String? { field("id") as? String }
            var staticImg: String? { field("staticImg") as? String }
            var dynamicImg: String? { field("dynamicImg") as? String }
            var name: String? { field("name") as? String }
            var sort: Int64? { KakaRemoteClient.userID(field("sort")) }
        }
        var rewards: [RewardsValue]? { (field("rewards") as? [Any])?.map { RewardsValue(raw: $0) } }
        var roomNoticeFlag: Int64? { KakaRemoteClient.userID(field("roomNoticeFlag")) }
        var broadcastRangeCode: Int64? { KakaRemoteClient.userID(field("broadcastRangeCode")) }
        var hasGuardianGift: Bool? { field("hasGuardianGift") as? Bool }
    }
    func guardianLevelPrivilege(levelCode: Int) async throws -> GuardianLevelPrivilegeResult {
        try await execute(.guardianLevelPrivilege(levelCode: levelCode))
    }

    struct GuardianChatBubbleResult: KakaV2Payload {
        let raw: Any
        var chatBubble: String? { field("chatBubble") as? String }
        var guardianLevel: Int64? { KakaRemoteClient.userID(field("guardianLevel")) }
    }
    func guardianChatBubble(scene: String, targetUserId: Int64? = nil) async throws -> GuardianChatBubbleResult {
        try await execute(.guardianChatBubble(scene: scene, targetUserId: targetUserId))
    }

    struct GuardianActiveLevelsResult: KakaV2Payload {
        let raw: Any
        var levels: [Any]? { field("levels") as? [Any] }
    }
    func guardianActiveLevels() async throws -> GuardianActiveLevelsResult {
        try await execute(.guardianActiveLevels())
    }

    func guardianDisplay(anchorId: Int64, displayFlag: Int) async throws -> Acknowledgement {
        try await execute(.guardianDisplay(anchorId: anchorId, displayFlag: displayFlag))
    }

    struct GuardianAnchorDataResult: KakaV2Payload {
        let raw: Any
        var guardianCount: Int64? { KakaRemoteClient.userID(field("guardianCount")) }
        var triggerPopup: Bool? { field("triggerPopup") as? Bool }
        var hasExpiringGuardian: Bool? { field("hasExpiringGuardian") as? Bool }
    }
    func guardianAnchorData(anchorId: Int64) async throws -> GuardianAnchorDataResult {
        try await execute(.guardianAnchorData(anchorId: anchorId))
    }

    struct HomeBannerListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var picUrl: String? { field("picUrl") as? String }
            var directUrl: String? { field("directUrl") as? String }
            var clickType: Int64? { KakaRemoteClient.userID(field("clickType")) }
            var type: Int64? { KakaRemoteClient.userID(field("type")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func homeBannerList(types: [Int]) async throws -> HomeBannerListResult {
        try await execute(.homeBannerList(types: types))
    }

    struct HomeTagsResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var tagCode: String? { field("tagCode") as? String }
            var tagName: String? { field("tagName") as? String }
            var sort: Int64? { KakaRemoteClient.userID(field("sort")) }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            struct ChildrenTagsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var tagCode: String? { field("tagCode") as? String }
                var tagName: String? { field("tagName") as? String }
                var multilingualName: String? { field("multilingualName") as? String }
                var sort: Int64? { KakaRemoteClient.userID(field("sort")) }
                var level: Int64? { KakaRemoteClient.userID(field("level")) }
            }
            var childrenTags: [ChildrenTagsValue]? { (field("childrenTags") as? [Any])?.map { ChildrenTagsValue(raw: $0) } }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func homeTags() async throws -> HomeTagsResult {
        try await execute(.homeTags())
    }

    struct ImPublicChatroomIdResult: KakaV2Payload {
        let raw: Any
        var roomId: String? { field("roomId") as? String }
    }
    func imPublicChatroomId() async throws -> ImPublicChatroomIdResult {
        try await execute(.imPublicChatroomId())
    }

    struct ImPrivateCheckResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var privateId: Int64? { KakaRemoteClient.userID(field("privateId")) }
            var del: Int64? { KakaRemoteClient.userID(field("del")) }
            var lockStatus: Int64? { KakaRemoteClient.userID(field("lockStatus")) }
            var privateUrl: String? { field("privateUrl") as? String }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func imPrivateCheck(privateIds: [Int64]) async throws -> ImPrivateCheckResult {
        try await execute(.imPrivateCheck(privateIds: privateIds))
    }

    struct ImBreakIceResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var content: String? { field("content") as? String }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func imBreakIce() async throws -> ImBreakIceResult {
        try await execute(.imBreakIce())
    }

    struct ImConnectionListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var icon: String? { field("icon") as? String }
            var totalCost: Decimal? { decimalField("totalCost") }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func imConnectionList() async throws -> ImConnectionListResult {
        try await execute(.imConnectionList())
    }

    struct ImLiveListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            var agoraChannelId: String? { field("agoraChannelId") as? String }
            var yxRoomId: String? { field("yxRoomId") as? String }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var userYxId: String? { field("userYxId") as? String }
            var icon: String? { field("icon") as? String }
            var isFollow: Bool? { field("isFollow") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func imLiveList() async throws -> ImLiveListResult {
        try await execute(.imLiveList())
    }

    struct CustomerServiceChannelResult: KakaV2Payload {
        let raw: Any
        var channelId: Int64? { KakaRemoteClient.userID(field("channelId")) }
        var channelMode: Int64? { KakaRemoteClient.userID(field("channelMode")) }
        var teamId: String? { field("teamId") as? String }
        var customerType: Int64? { KakaRemoteClient.userID(field("customerType")) }
        var groupType: String? { field("groupType") as? String }
        var name: String? { field("name") as? String }
        var avatar: String? { field("avatar") as? String }
    }
    func customerServiceChannel() async throws -> CustomerServiceChannelResult {
        try await execute(.customerServiceChannel())
    }

    struct CustomerServiceTicketsPendingRatingResult: KakaV2Payload {
        let raw: Any
        var ticketId: Int64? { KakaRemoteClient.userID(field("ticketId")) }
        var ticketNo: String? { field("ticketNo") as? String }
        var ticketStatus: Int64? { KakaRemoteClient.userID(field("ticketStatus")) }
        var ratingStatus: Int64? { KakaRemoteClient.userID(field("ratingStatus")) }
        var invitedAt: Any? { field("invitedAt") }
        var score: Int64? { KakaRemoteClient.userID(field("score")) }
        var reason: String? { field("reason") as? String }
        var ratedAt: Any? { field("ratedAt") }
    }
    func customerServiceTicketsPendingRating() async throws -> CustomerServiceTicketsPendingRatingResult {
        try await execute(.customerServiceTicketsPendingRating())
    }

    struct CustomerServiceTicketsRatingResult: KakaV2Payload {
        let raw: Any
        var ticketId: Int64? { KakaRemoteClient.userID(field("ticketId")) }
        var ticketNo: String? { field("ticketNo") as? String }
        var ticketStatus: Int64? { KakaRemoteClient.userID(field("ticketStatus")) }
        var ratingStatus: Int64? { KakaRemoteClient.userID(field("ratingStatus")) }
        var invitedAt: Any? { field("invitedAt") }
        var score: Int64? { KakaRemoteClient.userID(field("score")) }
        var reason: String? { field("reason") as? String }
        var ratedAt: Any? { field("ratedAt") }
    }
    func customerServiceTicketsRating(ticketId: Int64) async throws -> CustomerServiceTicketsRatingResult {
        try await execute(.customerServiceTicketsRating(ticketId: ticketId))
    }

    struct CustomerServiceTicketsRatingSubmitResult: KakaV2Payload {
        let raw: Any
        var ticketId: Int64? { KakaRemoteClient.userID(field("ticketId")) }
        var ticketNo: String? { field("ticketNo") as? String }
        var ticketStatus: Int64? { KakaRemoteClient.userID(field("ticketStatus")) }
        var ratingStatus: Int64? { KakaRemoteClient.userID(field("ratingStatus")) }
        var invitedAt: Any? { field("invitedAt") }
        var score: Int64? { KakaRemoteClient.userID(field("score")) }
        var reason: String? { field("reason") as? String }
        var ratedAt: Any? { field("ratedAt") }
    }
    func customerServiceTicketsRatingSubmit(ticketId: Int64, score: Int, reason: String? = nil) async throws -> CustomerServiceTicketsRatingSubmitResult {
        try await execute(.customerServiceTicketsRatingSubmit(ticketId: ticketId, score: score, reason: reason))
    }

    struct LiveRoomStatusResult: KakaV2Payload {
        let raw: Any
        var channelId: String? { field("channelId") as? String }
        var alive: Bool? { field("alive") as? Bool }
    }
    func liveRoomStatus(channelId: String) async throws -> LiveRoomStatusResult {
        try await execute(.liveRoomStatus(channelId: channelId))
    }

    struct LuckyBoxListResult: KakaV2Payload {
        let raw: Any
        var currentPoints: Int64? { KakaRemoteClient.userID(field("currentPoints")) }
        var activityStatus: Int64? { KakaRemoteClient.userID(field("activityStatus")) }
        var activityEndTime: Int64? { KakaRemoteClient.userID(field("activityEndTime")) }
        struct BoxListValue: KakaV2Payload {
            let raw: Any
            var boxId: Int64? { KakaRemoteClient.userID(field("boxId")) }
            var boxName: String? { field("boxName") as? String }
            var lockBoxIcon: String? { field("lockBoxIcon") as? String }
            var unlockBoxIcon: String? { field("unlockBoxIcon") as? String }
            var openBoxIcon: String? { field("openBoxIcon") as? String }
            var boxEffect: String? { field("boxEffect") as? String }
            var needPoint: Int64? { KakaRemoteClient.userID(field("needPoint")) }
            var rewardNum: Decimal? { decimalField("rewardNum") }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
        }
        var boxList: [BoxListValue]? { (field("boxList") as? [Any])?.map { BoxListValue(raw: $0) } }
    }
    func luckyBoxList() async throws -> LuckyBoxListResult {
        try await execute(.luckyBoxList())
    }

    struct LuckyBoxClaimResult: KakaV2Payload {
        let raw: Any
        var id: Int64? { KakaRemoteClient.userID(field("id")) }
    }
    func luckyBoxClaim(boxId: Int64) async throws -> LuckyBoxClaimResult {
        try await execute(.luckyBoxClaim(boxId: boxId))
    }

    struct LuckySlotsRecommendAnchorsResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var backgroundImgUrl: String? { field("backgroundImgUrl") as? String }
            var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
            var followFlag: Int64? { KakaRemoteClient.userID(field("followFlag")) }
            var anchorLevelName: String? { field("anchorLevelName") as? String }
            var countryId: String? { field("countryId") as? String }
            var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
            var muteStatus: Int64? { KakaRemoteClient.userID(field("muteStatus")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func luckySlotsRecommendAnchors(limit: Int? = nil) async throws -> LuckySlotsRecommendAnchorsResult {
        try await execute(.luckySlotsRecommendAnchors(limit: limit))
    }

    struct MomentsFeedResult: KakaV2Payload {
        let raw: Any
        struct ListValue: KakaV2Payload {
            let raw: Any
            var total: Int64? { KakaRemoteClient.userID(field("total")) }
            struct RowsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var textContent: String? { field("textContent") as? String }
                var nickname: String? { field("nickname") as? String }
                var icon: String? { field("icon") as? String }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var yxAccid: String? { field("yxAccid") as? String }
                var onlineGroupStatus: Int64? { KakaRemoteClient.userID(field("onlineGroupStatus")) }
                var onlineStatus: Int64? { KakaRemoteClient.userID(field("onlineStatus")) }
                var imgUrls: [String]? { field("imgUrls") as? [String] }
                var likeFlag: Int64? { KakaRemoteClient.userID(field("likeFlag")) }
                var likeNum: Int64? { KakaRemoteClient.userID(field("likeNum")) }
                var followFlag: Int64? { KakaRemoteClient.userID(field("followFlag")) }
                var createTime: Any? { field("createTime") }
                var commentNum: Int64? { KakaRemoteClient.userID(field("commentNum")) }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
                var appId: String? { field("appId") as? String }
                var friendsCircleType: Int64? { KakaRemoteClient.userID(field("friendsCircleType")) }
                struct AgoraLiveSimpleVOValue: KakaV2Payload {
                    let raw: Any
                    var id: Int64? { KakaRemoteClient.userID(field("id")) }
                    var yxRoomId: String? { field("yxRoomId") as? String }
                    var agoraChannelId: String? { field("agoraChannelId") as? String }
                    var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                    var liveDescribe: String? { field("liveDescribe") as? String }
                    var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
                }
                var agoraLiveSimpleVO: AgoraLiveSimpleVOValue? { field("agoraLiveSimpleVO").map { AgoraLiveSimpleVOValue(raw: $0) } }
                var isNewOffical: Int64? { KakaRemoteClient.userID(field("isNewOffical")) }
                var top: Int64? { KakaRemoteClient.userID(field("top")) }
                var visiable: Int64? { KakaRemoteClient.userID(field("visiable")) }
                var officalTop: Int64? { KakaRemoteClient.userID(field("officalTop")) }
                var title: String? { field("title") as? String }
                var isAdmin: Int64? { KakaRemoteClient.userID(field("isAdmin")) }
                var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
            }
            var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
        }
        var list: ListValue? { field("list").map { ListValue(raw: $0) } }
        var nextCursor: Int64? { KakaRemoteClient.userID(field("nextCursor")) }
    }
    func momentsFeed(cursorId: Int64? = nil, size: Int? = nil) async throws -> MomentsFeedResult {
        try await execute(.momentsFeed(cursorId: cursorId, size: size))
    }

    struct MomentsQueryListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var textContent: String? { field("textContent") as? String }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var onlineGroupStatus: Int64? { KakaRemoteClient.userID(field("onlineGroupStatus")) }
            var onlineStatus: Int64? { KakaRemoteClient.userID(field("onlineStatus")) }
            var imgUrls: [String]? { field("imgUrls") as? [String] }
            var likeFlag: Int64? { KakaRemoteClient.userID(field("likeFlag")) }
            var likeNum: Int64? { KakaRemoteClient.userID(field("likeNum")) }
            var followFlag: Int64? { KakaRemoteClient.userID(field("followFlag")) }
            var createTime: Any? { field("createTime") }
            var commentNum: Int64? { KakaRemoteClient.userID(field("commentNum")) }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var appId: String? { field("appId") as? String }
            var friendsCircleType: Int64? { KakaRemoteClient.userID(field("friendsCircleType")) }
            struct AgoraLiveSimpleVOValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var yxRoomId: String? { field("yxRoomId") as? String }
                var agoraChannelId: String? { field("agoraChannelId") as? String }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var liveDescribe: String? { field("liveDescribe") as? String }
                var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
            }
            var agoraLiveSimpleVO: AgoraLiveSimpleVOValue? { field("agoraLiveSimpleVO").map { AgoraLiveSimpleVOValue(raw: $0) } }
            var isNewOffical: Int64? { KakaRemoteClient.userID(field("isNewOffical")) }
            var top: Int64? { KakaRemoteClient.userID(field("top")) }
            var visiable: Int64? { KakaRemoteClient.userID(field("visiable")) }
            var officalTop: Int64? { KakaRemoteClient.userID(field("officalTop")) }
            var title: String? { field("title") as? String }
            var isAdmin: Int64? { KakaRemoteClient.userID(field("isAdmin")) }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func momentsQueryList(officalType: Int, keyword: Int64? = nil, currentPage: Int? = nil, pageSize: Int? = nil, onlyImgFlag: Int? = nil, friendsCircleType: Int? = nil) async throws -> MomentsQueryListResult {
        try await execute(.momentsQueryList(officalType: officalType, keyword: keyword, currentPage: currentPage, pageSize: pageSize, onlyImgFlag: onlyImgFlag, friendsCircleType: friendsCircleType))
    }

    struct MomentsDetailResult: KakaV2Payload {
        let raw: Any
        var id: Int64? { KakaRemoteClient.userID(field("id")) }
        var textContent: String? { field("textContent") as? String }
        var nickname: String? { field("nickname") as? String }
        var icon: String? { field("icon") as? String }
        var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
        var yxAccid: String? { field("yxAccid") as? String }
        var onlineGroupStatus: Int64? { KakaRemoteClient.userID(field("onlineGroupStatus")) }
        var onlineStatus: Int64? { KakaRemoteClient.userID(field("onlineStatus")) }
        var imgUrls: [String]? { field("imgUrls") as? [String] }
        var likeFlag: Int64? { KakaRemoteClient.userID(field("likeFlag")) }
        var likeNum: Int64? { KakaRemoteClient.userID(field("likeNum")) }
        var followFlag: Int64? { KakaRemoteClient.userID(field("followFlag")) }
        var createTime: Any? { field("createTime") }
        var commentNum: Int64? { KakaRemoteClient.userID(field("commentNum")) }
        var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
        var appId: String? { field("appId") as? String }
        var friendsCircleType: Int64? { KakaRemoteClient.userID(field("friendsCircleType")) }
        struct AgoraLiveSimpleVOValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var yxRoomId: String? { field("yxRoomId") as? String }
            var agoraChannelId: String? { field("agoraChannelId") as? String }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var liveDescribe: String? { field("liveDescribe") as? String }
            var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
        }
        var agoraLiveSimpleVO: AgoraLiveSimpleVOValue? { field("agoraLiveSimpleVO").map { AgoraLiveSimpleVOValue(raw: $0) } }
        var isNewOffical: Int64? { KakaRemoteClient.userID(field("isNewOffical")) }
        var top: Int64? { KakaRemoteClient.userID(field("top")) }
        var visiable: Int64? { KakaRemoteClient.userID(field("visiable")) }
        var officalTop: Int64? { KakaRemoteClient.userID(field("officalTop")) }
        var title: String? { field("title") as? String }
        var isAdmin: Int64? { KakaRemoteClient.userID(field("isAdmin")) }
        var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
    }
    func momentsDetail(id: Int64) async throws -> MomentsDetailResult {
        try await execute(.momentsDetail(id: id))
    }

    struct MomentsDeleteResult: KakaV2Payload {
        let raw: Any
        var success: Bool? { field("success") as? Bool }
    }
    func momentsDelete(id: Int64) async throws -> MomentsDeleteResult {
        try await execute(.momentsDelete(id: id))
    }

    struct PartyRoomLanguageListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var languageName: String? { field("languageName") as? String }
            var languageCode: String? { field("languageCode") as? String }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomLanguageList() async throws -> PartyRoomLanguageListResult {
        try await execute(.partyRoomLanguageList())
    }

    struct PartyRoomGetRoomTypeListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var code: String? { field("code") as? String }
            var tagImage: String? { field("tagImage") as? String }
            var tagColor: String? { field("tagColor") as? String }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var sortWeight: Int64? { KakaRemoteClient.userID(field("sortWeight")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomGetRoomTypeList() async throws -> PartyRoomGetRoomTypeListResult {
        try await execute(.partyRoomGetRoomTypeList())
    }

    struct PartyRoomGetRoomTempListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var roomTempId: Int64? { KakaRemoteClient.userID(field("roomTempId")) }
            var imgUrl: String? { field("imgUrl") as? String }
            var voiceNum: Int64? { KakaRemoteClient.userID(field("voiceNum")) }
            var videoNum: Int64? { KakaRemoteClient.userID(field("videoNum")) }
            var totalSeatNum: Int64? { KakaRemoteClient.userID(field("totalSeatNum")) }
            var createRoomLevel: Int64? { KakaRemoteClient.userID(field("createRoomLevel")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomGetRoomTempList(type: Int) async throws -> PartyRoomGetRoomTempListResult {
        try await execute(.partyRoomGetRoomTempList(type: type))
    }

    func partyRoomGetPartyBaseConfig() async throws -> Acknowledgement {
        try await execute(.partyRoomGetPartyBaseConfig())
    }

    struct PartyRoomGetCreateRoomConditionsResult: KakaV2Payload {
        let raw: Any
        var createRoomLevel: Int64? { KakaRemoteClient.userID(field("createRoomLevel")) }
        var canCreateRoom: Bool? { field("canCreateRoom") as? Bool }
        var isWithlist: Bool? { field("isWithlist") as? Bool }
    }
    func partyRoomGetCreateRoomConditions() async throws -> PartyRoomGetCreateRoomConditionsResult {
        try await execute(.partyRoomGetCreateRoomConditions())
    }

    struct PartyRoomGetQuickPhrasesResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var content: String? { field("content") as? String }
            var msgType: Int64? { KakaRemoteClient.userID(field("msgType")) }
            var orderNum: Int64? { KakaRemoteClient.userID(field("orderNum")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomGetQuickPhrases(audienceType: Int? = nil) async throws -> PartyRoomGetQuickPhrasesResult {
        try await execute(.partyRoomGetQuickPhrases(audienceType: audienceType))
    }

    struct PartyBulletConfigResult: KakaV2Payload {
        let raw: Any
        var enabled: Bool? { field("enabled") as? Bool }
        var roomPrice: Decimal? { decimalField("roomPrice") }
        var countryPrice: Decimal? { decimalField("countryPrice") }
        var globalPrice: Decimal? { decimalField("globalPrice") }
        var roomMaxTextLength: Int64? { KakaRemoteClient.userID(field("roomMaxTextLength")) }
        var countryMaxTextLength: Int64? { KakaRemoteClient.userID(field("countryMaxTextLength")) }
        var globalMaxTextLength: Int64? { KakaRemoteClient.userID(field("globalMaxTextLength")) }
        var showDurationSeconds: Int64? { KakaRemoteClient.userID(field("showDurationSeconds")) }
        var roomShowDurationSeconds: Int64? { KakaRemoteClient.userID(field("roomShowDurationSeconds")) }
        var countryShowDurationSeconds: Int64? { KakaRemoteClient.userID(field("countryShowDurationSeconds")) }
        var globalShowDurationSeconds: Int64? { KakaRemoteClient.userID(field("globalShowDurationSeconds")) }
        var roomEnabled: Bool? { field("roomEnabled") as? Bool }
        var countryEnabled: Bool? { field("countryEnabled") as? Bool }
        var globalEnabled: Bool? { field("globalEnabled") as? Bool }
        var roomPlusOneEnabled: Bool? { field("roomPlusOneEnabled") as? Bool }
        var countryPlusOneEnabled: Bool? { field("countryPlusOneEnabled") as? Bool }
        var globalPlusOneEnabled: Bool? { field("globalPlusOneEnabled") as? Bool }
        var sendFreqWindowSeconds: Int64? { KakaRemoteClient.userID(field("sendFreqWindowSeconds")) }
        var muteDurationSeconds: Int64? { KakaRemoteClient.userID(field("muteDurationSeconds")) }
    }
    func partyBulletConfig() async throws -> PartyBulletConfigResult {
        try await execute(.partyBulletConfig())
    }

    struct PartyRoomGetAnnouncementResult: KakaV2Payload {
        let raw: Any
        var announcement: String? { field("announcement") as? String }
    }
    func partyRoomGetAnnouncement(roomId: Int64) async throws -> PartyRoomGetAnnouncementResult {
        try await execute(.partyRoomGetAnnouncement(roomId: roomId))
    }

    struct PartySeatListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            var seatIndex: Int64? { KakaRemoteClient.userID(field("seatIndex")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var seatType: Int64? { KakaRemoteClient.userID(field("seatType")) }
            var isOccupied: Int64? { KakaRemoteClient.userID(field("isOccupied")) }
            var cameraEnabled: Int64? { KakaRemoteClient.userID(field("cameraEnabled")) }
            var microphoneEnabled: Int64? { KakaRemoteClient.userID(field("microphoneEnabled")) }
            var roomRoleType: Int64? { KakaRemoteClient.userID(field("roomRoleType")) }
            var giftValueCount: Decimal? { decimalField("giftValueCount") }
            var headFrame: String? { field("headFrame") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var seatCameraEnabled: Int64? { KakaRemoteClient.userID(field("seatCameraEnabled")) }
            var seatMicrophoneEnabled: Int64? { KakaRemoteClient.userID(field("seatMicrophoneEnabled")) }
            var lockFlag: Int64? { KakaRemoteClient.userID(field("lockFlag")) }
            var roomTempId: Int64? { KakaRemoteClient.userID(field("roomTempId")) }
            var isHostSeat: Int64? { KakaRemoteClient.userID(field("isHostSeat")) }
            var isPlatformAdmin: Int64? { KakaRemoteClient.userID(field("isPlatformAdmin")) }
            var showBubble: Bool? { field("showBubble") as? Bool }
            struct AnchorTaskRewardExtValue: KakaV2Payload {
                let raw: Any
                var vfxUrl: String? { field("vfxUrl") as? String }
                var icon: String? { field("icon") as? String }
                var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
                var bgImgId: Int64? { KakaRemoteClient.userID(field("bgImgId")) }
            }
            var anchorTaskRewardExt: AnchorTaskRewardExtValue? { field("anchorTaskRewardExt").map { AnchorTaskRewardExtValue(raw: $0) } }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partySeatList(roomId: Int64) async throws -> PartySeatListResult {
        try await execute(.partySeatList(roomId: roomId))
    }

    struct PartySeatGetQueueSeatListResult: KakaV2Payload {
        let raw: Any
        struct RecordsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var vip: Bool? { field("vip") as? Bool }
            var avatar: String? { field("avatar") as? String }
            var headFrameSmallImg: String? { field("headFrameSmallImg") as? String }
            var headFrame: String? { field("headFrame") as? String }
            var seatIndex: Int64? { KakaRemoteClient.userID(field("seatIndex")) }
            var seatType: Int64? { KakaRemoteClient.userID(field("seatType")) }
            var queueIndex: Int64? { KakaRemoteClient.userID(field("queueIndex")) }
            var levelName: String? { field("levelName") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var canOnHostSeat: Bool? { field("canOnHostSeat") as? Bool }
        }
        var records: [RecordsValue]? { (field("records") as? [Any])?.map { RecordsValue(raw: $0) } }
        var totalNum: Int64? { KakaRemoteClient.userID(field("totalNum")) }
        var myIndex: Int64? { KakaRemoteClient.userID(field("myIndex")) }
    }
    func partySeatGetQueueSeatList(roomId: Int64, pageSize: Int? = nil, offset: Int64? = nil) async throws -> PartySeatGetQueueSeatListResult {
        try await execute(.partySeatGetQueueSeatList(roomId: roomId, pageSize: pageSize, offset: offset))
    }

    struct PartyMusicListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var songName: String? { field("songName") as? String }
            var musicUrl: String? { field("musicUrl") as? String }
            var durationSeconds: Int64? { KakaRemoteClient.userID(field("durationSeconds")) }
            var sortWeight: Int64? { KakaRemoteClient.userID(field("sortWeight")) }
            var like: Bool? { field("like") as? Bool }
            var musicType: Int64? { KakaRemoteClient.userID(field("musicType")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyMusicList(musicType: Int, pageSize: Int? = nil, offset: Int64? = nil) async throws -> PartyMusicListResult {
        try await execute(.partyMusicList(musicType: musicType, pageSize: pageSize, offset: offset))
    }

    struct PartyMusicSettingsResult: KakaV2Payload {
        let raw: Any
        var id: Int64? { KakaRemoteClient.userID(field("id")) }
        var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
        var currentSongId: Int64? { KakaRemoteClient.userID(field("currentSongId")) }
        var songName: String? { field("songName") as? String }
        var musicType: Int64? { KakaRemoteClient.userID(field("musicType")) }
        var currentPlayPosition: Int64? { KakaRemoteClient.userID(field("currentPlayPosition")) }
        var playStatus: Int64? { KakaRemoteClient.userID(field("playStatus")) }
        var volume: Int64? { KakaRemoteClient.userID(field("volume")) }
        var playMode: Int64? { KakaRemoteClient.userID(field("playMode")) }
        var isEnabled: Int64? { KakaRemoteClient.userID(field("isEnabled")) }
        var isMuted: Int64? { KakaRemoteClient.userID(field("isMuted")) }
        var createTime: String? { field("createTime") as? String }
        var updateTime: String? { field("updateTime") as? String }
        var agoraPlayerId: String? { field("agoraPlayerId") as? String }
        var lastOperatorId: Int64? { KakaRemoteClient.userID(field("lastOperatorId")) }
    }
    func partyMusicSettings(roomId: Int64) async throws -> PartyMusicSettingsResult {
        try await execute(.partyMusicSettings(roomId: roomId))
    }

    struct PartyRoomRankGetCharmRanksResult: KakaV2Payload {
        let raw: Any
        struct RankListValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var rankIndex: Int64? { KakaRemoteClient.userID(field("rankIndex")) }
            var rankValue: Int64? { KakaRemoteClient.userID(field("rankValue")) }
            var levelName: String? { field("levelName") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var isVip: Bool? { field("isVip") as? Bool }
            var countryId: String? { field("countryId") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var isFollow: Bool? { field("isFollow") as? Bool }
            var headFrame: String? { field("headFrame") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
            struct RewardConfigValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
                var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
                var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
                var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
                var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
                var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
                var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
                var itemSmallImg: String? { field("itemSmallImg") as? String }
            }
            var rewardConfig: [RewardConfigValue]? { (field("rewardConfig") as? [Any])?.map { RewardConfigValue(raw: $0) } }
        }
        var rankList: [RankListValue]? { (field("rankList") as? [Any])?.map { RankListValue(raw: $0) } }
        struct MyRankValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var rankIndex: Int64? { KakaRemoteClient.userID(field("rankIndex")) }
            var rankValue: Int64? { KakaRemoteClient.userID(field("rankValue")) }
            var levelName: String? { field("levelName") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var isVip: Bool? { field("isVip") as? Bool }
            var countryId: String? { field("countryId") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var isFollow: Bool? { field("isFollow") as? Bool }
            var headFrame: String? { field("headFrame") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
            struct RewardConfigValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
                var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
                var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
                var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
                var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
                var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
                var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
                var itemSmallImg: String? { field("itemSmallImg") as? String }
            }
            var rewardConfig: [RewardConfigValue]? { (field("rewardConfig") as? [Any])?.map { RewardConfigValue(raw: $0) } }
        }
        var myRank: MyRankValue? { field("myRank").map { MyRankValue(raw: $0) } }
        var duration: Int64? { KakaRemoteClient.userID(field("duration")) }
        struct RewardConfigsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
            var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
            var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
            var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
            var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
            var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
            var itemSmallImg: String? { field("itemSmallImg") as? String }
        }
        var rewardConfigs: [RewardConfigsValue]? { (field("rewardConfigs") as? [Any])?.map { RewardConfigsValue(raw: $0) } }
    }
    func partyRoomRankGetCharmRanks(rankType: String) async throws -> PartyRoomRankGetCharmRanksResult {
        try await execute(.partyRoomRankGetCharmRanks(rankType: rankType))
    }

    struct PartyRoomRankGetUserRichRanksResult: KakaV2Payload {
        let raw: Any
        struct RankListValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var rankIndex: Int64? { KakaRemoteClient.userID(field("rankIndex")) }
            var rankValue: Int64? { KakaRemoteClient.userID(field("rankValue")) }
            var levelName: String? { field("levelName") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var isVip: Bool? { field("isVip") as? Bool }
            var countryId: String? { field("countryId") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var isFollow: Bool? { field("isFollow") as? Bool }
            var headFrame: String? { field("headFrame") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
            struct RewardConfigValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
                var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
                var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
                var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
                var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
                var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
                var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
                var itemSmallImg: String? { field("itemSmallImg") as? String }
            }
            var rewardConfig: [RewardConfigValue]? { (field("rewardConfig") as? [Any])?.map { RewardConfigValue(raw: $0) } }
        }
        var rankList: [RankListValue]? { (field("rankList") as? [Any])?.map { RankListValue(raw: $0) } }
        struct MyRankValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var rankIndex: Int64? { KakaRemoteClient.userID(field("rankIndex")) }
            var rankValue: Int64? { KakaRemoteClient.userID(field("rankValue")) }
            var levelName: String? { field("levelName") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var isVip: Bool? { field("isVip") as? Bool }
            var countryId: String? { field("countryId") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var isFollow: Bool? { field("isFollow") as? Bool }
            var headFrame: String? { field("headFrame") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
            struct RewardConfigValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
                var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
                var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
                var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
                var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
                var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
                var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
                var itemSmallImg: String? { field("itemSmallImg") as? String }
            }
            var rewardConfig: [RewardConfigValue]? { (field("rewardConfig") as? [Any])?.map { RewardConfigValue(raw: $0) } }
        }
        var myRank: MyRankValue? { field("myRank").map { MyRankValue(raw: $0) } }
        var duration: Int64? { KakaRemoteClient.userID(field("duration")) }
        struct RewardConfigsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
            var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
            var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
            var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
            var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
            var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
            var itemSmallImg: String? { field("itemSmallImg") as? String }
        }
        var rewardConfigs: [RewardConfigsValue]? { (field("rewardConfigs") as? [Any])?.map { RewardConfigsValue(raw: $0) } }
    }
    func partyRoomRankGetUserRichRanks(rankType: String) async throws -> PartyRoomRankGetUserRichRanksResult {
        try await execute(.partyRoomRankGetUserRichRanks(rankType: rankType))
    }

    struct PartyRoomRankGetPartyRichRanksResult: KakaV2Payload {
        let raw: Any
        struct RankListValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var rankIndex: Int64? { KakaRemoteClient.userID(field("rankIndex")) }
            var rankValue: Int64? { KakaRemoteClient.userID(field("rankValue")) }
            var levelName: String? { field("levelName") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var isVip: Bool? { field("isVip") as? Bool }
            var countryId: String? { field("countryId") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var isFollow: Bool? { field("isFollow") as? Bool }
            var headFrame: String? { field("headFrame") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
            struct RewardConfigValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
                var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
                var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
                var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
                var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
                var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
                var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
                var itemSmallImg: String? { field("itemSmallImg") as? String }
            }
            var rewardConfig: [RewardConfigValue]? { (field("rewardConfig") as? [Any])?.map { RewardConfigValue(raw: $0) } }
        }
        var rankList: [RankListValue]? { (field("rankList") as? [Any])?.map { RankListValue(raw: $0) } }
        struct MyRankValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var rankIndex: Int64? { KakaRemoteClient.userID(field("rankIndex")) }
            var rankValue: Int64? { KakaRemoteClient.userID(field("rankValue")) }
            var levelName: String? { field("levelName") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var isVip: Bool? { field("isVip") as? Bool }
            var countryId: String? { field("countryId") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var isFollow: Bool? { field("isFollow") as? Bool }
            var headFrame: String? { field("headFrame") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
            struct RewardConfigValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
                var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
                var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
                var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
                var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
                var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
                var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
                var itemSmallImg: String? { field("itemSmallImg") as? String }
            }
            var rewardConfig: [RewardConfigValue]? { (field("rewardConfig") as? [Any])?.map { RewardConfigValue(raw: $0) } }
        }
        var myRank: MyRankValue? { field("myRank").map { MyRankValue(raw: $0) } }
        var duration: Int64? { KakaRemoteClient.userID(field("duration")) }
        struct RewardConfigsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
            var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
            var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
            var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
            var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
            var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
            var itemSmallImg: String? { field("itemSmallImg") as? String }
        }
        var rewardConfigs: [RewardConfigsValue]? { (field("rewardConfigs") as? [Any])?.map { RewardConfigsValue(raw: $0) } }
    }
    func partyRoomRankGetPartyRichRanks(rankType: String, periodType: String? = nil) async throws -> PartyRoomRankGetPartyRichRanksResult {
        try await execute(.partyRoomRankGetPartyRichRanks(rankType: rankType, periodType: periodType))
    }

    struct PartyRoomRankGetContributionRanksResult: KakaV2Payload {
        let raw: Any
        struct RankListValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var rankIndex: Int64? { KakaRemoteClient.userID(field("rankIndex")) }
            var rankValue: Int64? { KakaRemoteClient.userID(field("rankValue")) }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var headFrame: String? { field("headFrame") as? String }
            var isVip: Bool? { field("isVip") as? Bool }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
        }
        var rankList: [RankListValue]? { (field("rankList") as? [Any])?.map { RankListValue(raw: $0) } }
        struct MyRankValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var rankIndex: Int64? { KakaRemoteClient.userID(field("rankIndex")) }
            var rankValue: Int64? { KakaRemoteClient.userID(field("rankValue")) }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var headFrame: String? { field("headFrame") as? String }
            var isVip: Bool? { field("isVip") as? Bool }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
        }
        var myRank: MyRankValue? { field("myRank").map { MyRankValue(raw: $0) } }
        var duration: Int64? { KakaRemoteClient.userID(field("duration")) }
        struct RewardConfigsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
            var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
            var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
            var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
            var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
            var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
            var itemSmallImg: String? { field("itemSmallImg") as? String }
        }
        var rewardConfigs: [RewardConfigsValue]? { (field("rewardConfigs") as? [Any])?.map { RewardConfigsValue(raw: $0) } }
    }
    func partyRoomRankGetContributionRanks(rankType: String, roomId: Int64, periodType: String? = nil) async throws -> PartyRoomRankGetContributionRanksResult {
        try await execute(.partyRoomRankGetContributionRanks(rankType: rankType, roomId: roomId, periodType: periodType))
    }

    struct PartyRoomRankGetTop3RanksAvatarResult: KakaV2Payload {
        let raw: Any
        var partyRichTop3Avatar: [String]? { field("partyRichTop3Avatar") as? [String] }
        var roomTop3Avatar: [String]? { field("roomTop3Avatar") as? [String] }
        var familyTop3Avatar: [String]? { field("familyTop3Avatar") as? [String] }
    }
    func partyRoomRankGetTop3RanksAvatar() async throws -> PartyRoomRankGetTop3RanksAvatarResult {
        try await execute(.partyRoomRankGetTop3RanksAvatar())
    }

    struct PartyRoomRankGetRoomRanksResult: KakaV2Payload {
        let raw: Any
        struct RankListValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var rankIndex: Int64? { KakaRemoteClient.userID(field("rankIndex")) }
            var rankValue: Int64? { KakaRemoteClient.userID(field("rankValue")) }
            var levelName: String? { field("levelName") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var isVip: Bool? { field("isVip") as? Bool }
            var countryId: String? { field("countryId") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var isFollow: Bool? { field("isFollow") as? Bool }
            var headFrame: String? { field("headFrame") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
            struct RewardConfigValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
                var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
                var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
                var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
                var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
                var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
                var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
                var itemSmallImg: String? { field("itemSmallImg") as? String }
            }
            var rewardConfig: [RewardConfigValue]? { (field("rewardConfig") as? [Any])?.map { RewardConfigValue(raw: $0) } }
        }
        var rankList: [RankListValue]? { (field("rankList") as? [Any])?.map { RankListValue(raw: $0) } }
        struct MyRankValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var rankIndex: Int64? { KakaRemoteClient.userID(field("rankIndex")) }
            var rankValue: Int64? { KakaRemoteClient.userID(field("rankValue")) }
            var levelName: String? { field("levelName") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var isVip: Bool? { field("isVip") as? Bool }
            var countryId: String? { field("countryId") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var isFollow: Bool? { field("isFollow") as? Bool }
            var headFrame: String? { field("headFrame") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
            struct RewardConfigValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
                var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
                var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
                var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
                var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
                var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
                var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
                var itemSmallImg: String? { field("itemSmallImg") as? String }
            }
            var rewardConfig: [RewardConfigValue]? { (field("rewardConfig") as? [Any])?.map { RewardConfigValue(raw: $0) } }
        }
        var myRank: MyRankValue? { field("myRank").map { MyRankValue(raw: $0) } }
        var duration: Int64? { KakaRemoteClient.userID(field("duration")) }
        struct RewardConfigsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
            var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
            var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
            var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
            var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
            var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
            var itemSmallImg: String? { field("itemSmallImg") as? String }
        }
        var rewardConfigs: [RewardConfigsValue]? { (field("rewardConfigs") as? [Any])?.map { RewardConfigsValue(raw: $0) } }
    }
    func partyRoomRankGetRoomRanks(rankType: String, periodType: String? = nil) async throws -> PartyRoomRankGetRoomRanksResult {
        try await execute(.partyRoomRankGetRoomRanks(rankType: rankType, periodType: periodType))
    }

    struct PartyRoomRankGetHonorRanksResult: KakaV2Payload {
        let raw: Any
        struct RankListValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var rankIndex: Int64? { KakaRemoteClient.userID(field("rankIndex")) }
            var rankValue: Int64? { KakaRemoteClient.userID(field("rankValue")) }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var headFrame: String? { field("headFrame") as? String }
            var isVip: Bool? { field("isVip") as? Bool }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
        }
        var rankList: [RankListValue]? { (field("rankList") as? [Any])?.map { RankListValue(raw: $0) } }
        struct MyRankValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var rankIndex: Int64? { KakaRemoteClient.userID(field("rankIndex")) }
            var rankValue: Int64? { KakaRemoteClient.userID(field("rankValue")) }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var headFrame: String? { field("headFrame") as? String }
            var isVip: Bool? { field("isVip") as? Bool }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
        }
        var myRank: MyRankValue? { field("myRank").map { MyRankValue(raw: $0) } }
        var duration: Int64? { KakaRemoteClient.userID(field("duration")) }
        struct RewardConfigsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var rankingPosition: Int64? { KakaRemoteClient.userID(field("rankingPosition")) }
            var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
            var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
            var threshold: Int64? { KakaRemoteClient.userID(field("threshold")) }
            var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
            var validityPeriod: Int64? { KakaRemoteClient.userID(field("validityPeriod")) }
            var itemSmallImg: String? { field("itemSmallImg") as? String }
        }
        var rewardConfigs: [RewardConfigsValue]? { (field("rewardConfigs") as? [Any])?.map { RewardConfigsValue(raw: $0) } }
    }
    func partyRoomRankGetHonorRanks(rankType: String, roomId: Int64, periodType: String? = nil) async throws -> PartyRoomRankGetHonorRanksResult {
        try await execute(.partyRoomRankGetHonorRanks(rankType: rankType, roomId: roomId, periodType: periodType))
    }

    struct PartyRoomListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var ownerId: Int64? { KakaRemoteClient.userID(field("ownerId")) }
            var roomName: String? { field("roomName") as? String }
            var roomAvatar: String? { field("roomAvatar") as? String }
            var greetingMessage: String? { field("greetingMessage") as? String }
            var roomLanguage: String? { field("roomLanguage") as? String }
            var heatValue: Int64? { KakaRemoteClient.userID(field("heatValue")) }
            var roomStatus: Int64? { KakaRemoteClient.userID(field("roomStatus")) }
            var lockFlag: Int64? { KakaRemoteClient.userID(field("lockFlag")) }
            var yxRoomId: String? { field("yxRoomId") as? String }
            var agoraChannelId: String? { field("agoraChannelId") as? String }
            struct OnlineUserListValue: KakaV2Payload {
                let raw: Any
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var avatar: String? { field("avatar") as? String }
                var nickname: String? { field("nickname") as? String }
            }
            var onlineUserList: [OnlineUserListValue]? { (field("onlineUserList") as? [Any])?.map { OnlineUserListValue(raw: $0) } }
            var score: Int64? { KakaRemoteClient.userID(field("score")) }
            var createTime: String? { field("createTime") as? String }
            var needPassword: Bool? { field("needPassword") as? Bool }
            var snapshotId: String? { field("snapshotId") as? String }
            var roomTempId: Int64? { KakaRemoteClient.userID(field("roomTempId")) }
            var roomTempType: Int64? { KakaRemoteClient.userID(field("roomTempType")) }
            var roomType: String? { field("roomType") as? String }
            struct RoomTypeConfigValue: KakaV2Payload {
                let raw: Any
                var code: String? { field("code") as? String }
                var tagImage: String? { field("tagImage") as? String }
                var tagColor: String? { field("tagColor") as? String }
                var status: Int64? { KakaRemoteClient.userID(field("status")) }
                var sortWeight: Int64? { KakaRemoteClient.userID(field("sortWeight")) }
            }
            var roomTypeConfig: RoomTypeConfigValue? { field("roomTypeConfig").map { RoomTypeConfigValue(raw: $0) } }
            var rangIndex: Int64? { KakaRemoteClient.userID(field("rangIndex")) }
            var showChest: Bool? { field("showChest") as? Bool }
            var gemsTotal: Decimal? { decimalField("gemsTotal") }
            var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
            var pkId: String? { field("pkId") as? String }
            var superWinnerStatus: Int64? { KakaRemoteClient.userID(field("superWinnerStatus")) }
            var rocketVisible: Bool? { field("rocketVisible") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomList(pageSize: Int? = nil, offset: Int64? = nil, languageCode: String? = nil, snapshotId: String? = nil, queryParam: String? = nil, version: String? = nil) async throws -> PartyRoomListResult {
        try await execute(.partyRoomList(pageSize: pageSize, offset: offset, languageCode: languageCode, snapshotId: snapshotId, queryParam: queryParam, version: version))
    }

    struct PartyRoomRecentListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var ownerId: Int64? { KakaRemoteClient.userID(field("ownerId")) }
            var roomName: String? { field("roomName") as? String }
            var roomAvatar: String? { field("roomAvatar") as? String }
            var greetingMessage: String? { field("greetingMessage") as? String }
            var roomLanguage: String? { field("roomLanguage") as? String }
            var heatValue: Int64? { KakaRemoteClient.userID(field("heatValue")) }
            var roomStatus: Int64? { KakaRemoteClient.userID(field("roomStatus")) }
            var lockFlag: Int64? { KakaRemoteClient.userID(field("lockFlag")) }
            var yxRoomId: String? { field("yxRoomId") as? String }
            var agoraChannelId: String? { field("agoraChannelId") as? String }
            struct OnlineUserListValue: KakaV2Payload {
                let raw: Any
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var avatar: String? { field("avatar") as? String }
                var nickname: String? { field("nickname") as? String }
            }
            var onlineUserList: [OnlineUserListValue]? { (field("onlineUserList") as? [Any])?.map { OnlineUserListValue(raw: $0) } }
            var score: Int64? { KakaRemoteClient.userID(field("score")) }
            var createTime: String? { field("createTime") as? String }
            var needPassword: Bool? { field("needPassword") as? Bool }
            var snapshotId: String? { field("snapshotId") as? String }
            var roomTempId: Int64? { KakaRemoteClient.userID(field("roomTempId")) }
            var roomTempType: Int64? { KakaRemoteClient.userID(field("roomTempType")) }
            var roomType: String? { field("roomType") as? String }
            struct RoomTypeConfigValue: KakaV2Payload {
                let raw: Any
                var code: String? { field("code") as? String }
                var tagImage: String? { field("tagImage") as? String }
                var tagColor: String? { field("tagColor") as? String }
                var status: Int64? { KakaRemoteClient.userID(field("status")) }
                var sortWeight: Int64? { KakaRemoteClient.userID(field("sortWeight")) }
            }
            var roomTypeConfig: RoomTypeConfigValue? { field("roomTypeConfig").map { RoomTypeConfigValue(raw: $0) } }
            var rangIndex: Int64? { KakaRemoteClient.userID(field("rangIndex")) }
            var showChest: Bool? { field("showChest") as? Bool }
            var gemsTotal: Decimal? { decimalField("gemsTotal") }
            var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
            var pkId: String? { field("pkId") as? String }
            var superWinnerStatus: Int64? { KakaRemoteClient.userID(field("superWinnerStatus")) }
            var rocketVisible: Bool? { field("rocketVisible") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomRecentList(pageSize: Int? = nil, offset: Int64? = nil) async throws -> PartyRoomRecentListResult {
        try await execute(.partyRoomRecentList(pageSize: pageSize, offset: offset))
    }

    struct PartyRoomFollowedListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var ownerId: Int64? { KakaRemoteClient.userID(field("ownerId")) }
            var roomName: String? { field("roomName") as? String }
            var roomAvatar: String? { field("roomAvatar") as? String }
            var greetingMessage: String? { field("greetingMessage") as? String }
            var roomLanguage: String? { field("roomLanguage") as? String }
            var heatValue: Int64? { KakaRemoteClient.userID(field("heatValue")) }
            var roomStatus: Int64? { KakaRemoteClient.userID(field("roomStatus")) }
            var lockFlag: Int64? { KakaRemoteClient.userID(field("lockFlag")) }
            var yxRoomId: String? { field("yxRoomId") as? String }
            var agoraChannelId: String? { field("agoraChannelId") as? String }
            struct OnlineUserListValue: KakaV2Payload {
                let raw: Any
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var avatar: String? { field("avatar") as? String }
                var nickname: String? { field("nickname") as? String }
            }
            var onlineUserList: [OnlineUserListValue]? { (field("onlineUserList") as? [Any])?.map { OnlineUserListValue(raw: $0) } }
            var score: Int64? { KakaRemoteClient.userID(field("score")) }
            var createTime: String? { field("createTime") as? String }
            var needPassword: Bool? { field("needPassword") as? Bool }
            var snapshotId: String? { field("snapshotId") as? String }
            var roomTempId: Int64? { KakaRemoteClient.userID(field("roomTempId")) }
            var roomTempType: Int64? { KakaRemoteClient.userID(field("roomTempType")) }
            var roomType: String? { field("roomType") as? String }
            struct RoomTypeConfigValue: KakaV2Payload {
                let raw: Any
                var code: String? { field("code") as? String }
                var tagImage: String? { field("tagImage") as? String }
                var tagColor: String? { field("tagColor") as? String }
                var status: Int64? { KakaRemoteClient.userID(field("status")) }
                var sortWeight: Int64? { KakaRemoteClient.userID(field("sortWeight")) }
            }
            var roomTypeConfig: RoomTypeConfigValue? { field("roomTypeConfig").map { RoomTypeConfigValue(raw: $0) } }
            var rangIndex: Int64? { KakaRemoteClient.userID(field("rangIndex")) }
            var showChest: Bool? { field("showChest") as? Bool }
            var gemsTotal: Decimal? { decimalField("gemsTotal") }
            var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
            var pkId: String? { field("pkId") as? String }
            var superWinnerStatus: Int64? { KakaRemoteClient.userID(field("superWinnerStatus")) }
            var rocketVisible: Bool? { field("rocketVisible") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomFollowedList(pageSize: Int? = nil, offset: Int64? = nil) async throws -> PartyRoomFollowedListResult {
        try await execute(.partyRoomFollowedList(pageSize: pageSize, offset: offset))
    }

    struct PartyRoomGetMyRoomAndFamilyInfoResult: KakaV2Payload {
        let raw: Any
        struct MyRoomValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var ownerId: Int64? { KakaRemoteClient.userID(field("ownerId")) }
            var roomName: String? { field("roomName") as? String }
            var roomAvatar: String? { field("roomAvatar") as? String }
            var greetingMessage: String? { field("greetingMessage") as? String }
            var roomLanguage: String? { field("roomLanguage") as? String }
            var heatValue: Int64? { KakaRemoteClient.userID(field("heatValue")) }
            var roomStatus: Int64? { KakaRemoteClient.userID(field("roomStatus")) }
            var lockFlag: Int64? { KakaRemoteClient.userID(field("lockFlag")) }
            var yxRoomId: String? { field("yxRoomId") as? String }
            var agoraChannelId: String? { field("agoraChannelId") as? String }
            struct OnlineUserListValue: KakaV2Payload {
                let raw: Any
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var avatar: String? { field("avatar") as? String }
                var nickname: String? { field("nickname") as? String }
            }
            var onlineUserList: [OnlineUserListValue]? { (field("onlineUserList") as? [Any])?.map { OnlineUserListValue(raw: $0) } }
            var score: Int64? { KakaRemoteClient.userID(field("score")) }
            var createTime: String? { field("createTime") as? String }
            var needPassword: Bool? { field("needPassword") as? Bool }
            var snapshotId: String? { field("snapshotId") as? String }
            var roomTempId: Int64? { KakaRemoteClient.userID(field("roomTempId")) }
            var roomTempType: Int64? { KakaRemoteClient.userID(field("roomTempType")) }
            var roomType: String? { field("roomType") as? String }
            struct RoomTypeConfigValue: KakaV2Payload {
                let raw: Any
                var code: String? { field("code") as? String }
                var tagImage: String? { field("tagImage") as? String }
                var tagColor: String? { field("tagColor") as? String }
                var status: Int64? { KakaRemoteClient.userID(field("status")) }
                var sortWeight: Int64? { KakaRemoteClient.userID(field("sortWeight")) }
            }
            var roomTypeConfig: RoomTypeConfigValue? { field("roomTypeConfig").map { RoomTypeConfigValue(raw: $0) } }
            var rangIndex: Int64? { KakaRemoteClient.userID(field("rangIndex")) }
            var showChest: Bool? { field("showChest") as? Bool }
            var gemsTotal: Decimal? { decimalField("gemsTotal") }
            var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
            var pkId: String? { field("pkId") as? String }
            var superWinnerStatus: Int64? { KakaRemoteClient.userID(field("superWinnerStatus")) }
            var rocketVisible: Bool? { field("rocketVisible") as? Bool }
        }
        var myRoom: MyRoomValue? { field("myRoom").map { MyRoomValue(raw: $0) } }
    }
    func partyRoomGetMyRoomAndFamilyInfo() async throws -> PartyRoomGetMyRoomAndFamilyInfoResult {
        try await execute(.partyRoomGetMyRoomAndFamilyInfo())
    }

    struct PartyRoomTop1RoomIdResult: KakaV2Payload {
        let raw: Any
        var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
    }
    func partyRoomTop1RoomId() async throws -> PartyRoomTop1RoomIdResult {
        try await execute(.partyRoomTop1RoomId())
    }

    struct PartyRoomGetUserTaskPopInfoResult: KakaV2Payload {
        let raw: Any
        var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
        var img: String? { field("img") as? String }
        var duration: Int64? { KakaRemoteClient.userID(field("duration")) }
        var rewardDiamonds: Int64? { KakaRemoteClient.userID(field("rewardDiamonds")) }
        var top3Room: Bool? { field("top3Room") as? Bool }
        var seatTime: Int64? { KakaRemoteClient.userID(field("seatTime")) }
    }
    func partyRoomGetUserTaskPopInfo(roomId: Int64) async throws -> PartyRoomGetUserTaskPopInfoResult {
        try await execute(.partyRoomGetUserTaskPopInfo(roomId: roomId))
    }

    struct PartyRoomHomeBannerListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var picUrl: String? { field("picUrl") as? String }
            var clickType: Int64? { KakaRemoteClient.userID(field("clickType")) }
            var directUrl: String? { field("directUrl") as? String }
            var homeOrder: Int64? { KakaRemoteClient.userID(field("homeOrder")) }
            var partyRoomOrder: Int64? { KakaRemoteClient.userID(field("partyRoomOrder")) }
            var activityFlamePic: String? { field("activityFlamePic") as? String }
            var flameStartTime: String? { field("flameStartTime") as? String }
            var flameEndTime: String? { field("flameEndTime") as? String }
            var bannerStartTime: String? { field("bannerStartTime") as? String }
            var bannerEndTime: String? { field("bannerEndTime") as? String }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
            var gameId: String? { field("gameId") as? String }
            var gameName: String? { field("gameName") as? String }
            var gameLink: String? { field("gameLink") as? String }
            var gameType: String? { field("gameType") as? String }
            var gameIcon: String? { field("gameIcon") as? String }
            var listPageIcon: String? { field("listPageIcon") as? String }
            var floatWindowIcon: String? { field("floatWindowIcon") as? String }
            var partyIcon: String? { field("partyIcon") as? String }
            var loadingIcon: String? { field("loadingIcon") as? String }
            var appIds: String? { field("appIds") as? String }
            var exposurePosition: String? { field("exposurePosition") as? String }
            var priority: Int64? { KakaRemoteClient.userID(field("priority")) }
            var isNew: Int64? { KakaRemoteClient.userID(field("isNew")) }
            var isRecommend: Int64? { KakaRemoteClient.userID(field("isRecommend")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomHomeBannerList() async throws -> PartyRoomHomeBannerListResult {
        try await execute(.partyRoomHomeBannerList())
    }

    struct PartyRoomGetViewersResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var roomRoleType: Int64? { KakaRemoteClient.userID(field("roomRoleType")) }
            var score: Int64? { KakaRemoteClient.userID(field("score")) }
            var inviteeRoomContribution: Int64? { KakaRemoteClient.userID(field("inviteeRoomContribution")) }
            var headFrame: String? { field("headFrame") as? String }
            var levelName: String? { field("levelName") as? String }
            var isVip: Bool? { field("isVip") as? Bool }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var isOnSeat: Bool? { field("isOnSeat") as? Bool }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
            var isPlatformAdmin: Bool? { field("isPlatformAdmin") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomGetViewers(roomId: Int64, pageSize: Int? = nil, offset: Int64? = nil, type: Int? = nil) async throws -> PartyRoomGetViewersResult {
        try await execute(.partyRoomGetViewers(roomId: roomId, pageSize: pageSize, offset: offset, type: type))
    }

    struct PartyRoomGetRecommendInviteListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var roomRoleType: Int64? { KakaRemoteClient.userID(field("roomRoleType")) }
            var score: Int64? { KakaRemoteClient.userID(field("score")) }
            var inviteeRoomContribution: Int64? { KakaRemoteClient.userID(field("inviteeRoomContribution")) }
            var headFrame: String? { field("headFrame") as? String }
            var levelName: String? { field("levelName") as? String }
            var isVip: Bool? { field("isVip") as? Bool }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var isOnSeat: Bool? { field("isOnSeat") as? Bool }
            struct MedalsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var medalName: String? { field("medalName") as? String }
                var fontColor: String? { field("fontColor") as? String }
                var medalImageUrl: String? { field("medalImageUrl") as? String }
                var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            }
            var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
            var isPlatformAdmin: Bool? { field("isPlatformAdmin") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomGetRecommendInviteList(roomId: Int64, pageSize: Int? = nil, offset: Int64? = nil, isHostSeat: Int? = nil) async throws -> PartyRoomGetRecommendInviteListResult {
        try await execute(.partyRoomGetRecommendInviteList(roomId: roomId, pageSize: pageSize, offset: offset, isHostSeat: isHostSeat))
    }

    struct PartyRoomGetRoomInfoCardResult: KakaV2Payload {
        let raw: Any
        var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
        var avatar: String? { field("avatar") as? String }
        var nickname: String? { field("nickname") as? String }
        var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
        var levelName: String? { field("levelName") as? String }
        var age: Int64? { KakaRemoteClient.userID(field("age")) }
        var countryName: String? { field("countryName") as? String }
        var followCount: Int64? { KakaRemoteClient.userID(field("followCount")) }
        var beFollowCount: Int64? { KakaRemoteClient.userID(field("beFollowCount")) }
        var followFlag: Bool? { field("followFlag") as? Bool }
        var onlineGroupStatus: Int64? { KakaRemoteClient.userID(field("onlineGroupStatus")) }
        struct MedalsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var medalName: String? { field("medalName") as? String }
            var fontColor: String? { field("fontColor") as? String }
            var medalImageUrl: String? { field("medalImageUrl") as? String }
            var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
        }
        var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
        var yxAccid: String? { field("yxAccid") as? String }
        var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
        var icon: String? { field("icon") as? String }
        var roomRoleType: Int64? { KakaRemoteClient.userID(field("roomRoleType")) }
        var isPlatformAdmin: Bool? { field("isPlatformAdmin") as? Bool }
        var cardFrame: String? { field("cardFrame") as? String }
        var cardFrameAnchor: String? { field("cardFrameAnchor") as? String }
        struct ClubValue: KakaV2Payload {
            let raw: Any
            var clubId: Int64? { KakaRemoteClient.userID(field("clubId")) }
            var ownerUserId: Int64? { KakaRemoteClient.userID(field("ownerUserId")) }
            var name: String? { field("name") as? String }
            var avatar: String? { field("avatar") as? String }
            var userLevelReq: Int64? { KakaRemoteClient.userID(field("userLevelReq")) }
            var anchorCount: Int64? { KakaRemoteClient.userID(field("anchorCount")) }
            var anchorLimit: Int64? { KakaRemoteClient.userID(field("anchorLimit")) }
            var userCount: Int64? { KakaRemoteClient.userID(field("userCount")) }
            var userLimit: Int64? { KakaRemoteClient.userID(field("userLimit")) }
            var memberCount: Int64? { KakaRemoteClient.userID(field("memberCount")) }
            var top5MemberAvatars: [String]? { field("top5MemberAvatars") as? [String] }
            var viewerJoinStatus: String? { field("viewerJoinStatus") as? String }
            var viewerRole: String? { field("viewerRole") as? String }
            var viewerGlobalAdmin: Bool? { field("viewerGlobalAdmin") as? Bool }
            var full: Bool? { field("full") as? Bool }
            var imTeamId: String? { field("imTeamId") as? String }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
            var topic: String? { field("topic") as? String }
        }
        var club: ClubValue? { field("club").map { ClubValue(raw: $0) } }
        var viewerInClub: Bool? { field("viewerInClub") as? Bool }
        var inOwnerClub: Bool? { field("inOwnerClub") as? Bool }
    }
    func partyRoomGetRoomInfoCard(userId: Int64, roomId: Int64? = nil) async throws -> PartyRoomGetRoomInfoCardResult {
        try await execute(.partyRoomGetRoomInfoCard(userId: userId, roomId: roomId))
    }

    struct PartyRoomGetFollowInfoListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var levelName: String? { field("levelName") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var icon: String? { field("icon") as? String }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomGetFollowInfoList(followType: Int? = nil, pageIndex: Int? = nil, pageSize: Int? = nil) async throws -> PartyRoomGetFollowInfoListResult {
        try await execute(.partyRoomGetFollowInfoList(followType: followType, pageIndex: pageIndex, pageSize: pageSize))
    }

    struct PartyRoomGetKickOutBlacklistResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var vip: Bool? { field("vip") as? Bool }
            var levelName: String? { field("levelName") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var avatar: String? { field("avatar") as? String }
            var headFrameSmallImg: String? { field("headFrameSmallImg") as? String }
            var headFrame: String? { field("headFrame") as? String }
            var duration: Int64? { KakaRemoteClient.userID(field("duration")) }
            var banType: Int64? { KakaRemoteClient.userID(field("banType")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomGetKickOutBlacklist(roomId: Int64) async throws -> PartyRoomGetKickOutBlacklistResult {
        try await execute(.partyRoomGetKickOutBlacklist(roomId: roomId))
    }

    struct PartyRoomGetPartyRoomEmojisResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var classType: String? { field("classType") as? String }
            var coverImage: String? { field("coverImage") as? String }
            struct EmojisListValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var gifImage: String? { field("gifImage") as? String }
                var minImage: String? { field("minImage") as? String }
                var classType: String? { field("classType") as? String }
                var playType: String? { field("playType") as? String }
                struct ResultImagesValue: KakaV2Payload {
                    let raw: Any
                    var key: String? { field("key") as? String }
                    var image: String? { field("image") as? String }
                }
                var resultImages: [ResultImagesValue]? { (field("resultImages") as? [Any])?.map { ResultImagesValue(raw: $0) } }
            }
            var emojisList: [EmojisListValue]? { (field("emojisList") as? [Any])?.map { EmojisListValue(raw: $0) } }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomGetPartyRoomEmojis() async throws -> PartyRoomGetPartyRoomEmojisResult {
        try await execute(.partyRoomGetPartyRoomEmojis())
    }

    struct PartyRoomGetBgImagesResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var imgUrl: String? { field("imgUrl") as? String }
            var bigImgUrl: String? { field("bigImgUrl") as? String }
            var bgImgName: String? { field("bgImgName") as? String }
            var sortWeight: Int64? { KakaRemoteClient.userID(field("sortWeight")) }
            var issueType: Int64? { KakaRemoteClient.userID(field("issueType")) }
            var showType: Int64? { KakaRemoteClient.userID(field("showType")) }
            var vaild: Int64? { KakaRemoteClient.userID(field("vaild")) }
            var score: Int64? { KakaRemoteClient.userID(field("score")) }
            var duration: Int64? { KakaRemoteClient.userID(field("duration")) }
            var source: Int64? { KakaRemoteClient.userID(field("source")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomGetBgImages(pageSize: Int? = nil, offset: Int64? = nil) async throws -> PartyRoomGetBgImagesResult {
        try await execute(.partyRoomGetBgImages(pageSize: pageSize, offset: offset))
    }

    struct PartyRoomV2GetBgImagesResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var imgUrl: String? { field("imgUrl") as? String }
            var bigImgUrl: String? { field("bigImgUrl") as? String }
            var bgImgName: String? { field("bgImgName") as? String }
            var sortWeight: Int64? { KakaRemoteClient.userID(field("sortWeight")) }
            var issueType: Int64? { KakaRemoteClient.userID(field("issueType")) }
            var showType: Int64? { KakaRemoteClient.userID(field("showType")) }
            var vaild: Int64? { KakaRemoteClient.userID(field("vaild")) }
            var score: Int64? { KakaRemoteClient.userID(field("score")) }
            var duration: Int64? { KakaRemoteClient.userID(field("duration")) }
            var source: Int64? { KakaRemoteClient.userID(field("source")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyRoomV2GetBgImages() async throws -> PartyRoomV2GetBgImagesResult {
        try await execute(.partyRoomV2GetBgImages())
    }

    struct PartyRoomGetRoomBgImageResult: KakaV2Payload {
        let raw: Any
        var id: Int64? { KakaRemoteClient.userID(field("id")) }
        var imgUrl: String? { field("imgUrl") as? String }
        var bigImgUrl: String? { field("bigImgUrl") as? String }
        var bgImgName: String? { field("bgImgName") as? String }
        var sortWeight: Int64? { KakaRemoteClient.userID(field("sortWeight")) }
        var issueType: Int64? { KakaRemoteClient.userID(field("issueType")) }
        var showType: Int64? { KakaRemoteClient.userID(field("showType")) }
        var vaild: Int64? { KakaRemoteClient.userID(field("vaild")) }
        var score: Int64? { KakaRemoteClient.userID(field("score")) }
        var duration: Int64? { KakaRemoteClient.userID(field("duration")) }
        var source: Int64? { KakaRemoteClient.userID(field("source")) }
    }
    func partyRoomGetRoomBgImage(roomId: Int64) async throws -> PartyRoomGetRoomBgImageResult {
        try await execute(.partyRoomGetRoomBgImage(roomId: roomId))
    }

    struct ItemPageResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var shopConfigId: Int64? { KakaRemoteClient.userID(field("shopConfigId")) }
            var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var itemName: String? { field("itemName") as? String }
            var itemWeight: Int64? { KakaRemoteClient.userID(field("itemWeight")) }
            var itemSmallImg: String? { field("itemSmallImg") as? String }
            var itemImg: String? { field("itemImg") as? String }
            var expireTime: Int64? { KakaRemoteClient.userID(field("expireTime")) }
            var itemType: Int64? { KakaRemoteClient.userID(field("itemType")) }
            var guardianLevel: Int64? { KakaRemoteClient.userID(field("guardianLevel")) }
            var userLevel: Int64? { KakaRemoteClient.userID(field("userLevel")) }
            var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            var isFromBag: Int64? { KakaRemoteClient.userID(field("isFromBag")) }
            var isNew: Bool? { field("isNew") as? Bool }
            var isExpiring: Bool? { field("isExpiring") as? Bool }
            struct SkuListValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var price: Decimal? { decimalField("price") }
                var validDays: Decimal? { decimalField("validDays") }
                var hotSale: Int64? { KakaRemoteClient.userID(field("hotSale")) }
            }
            var skuList: [SkuListValue]? { (field("skuList") as? [Any])?.map { SkuListValue(raw: $0) } }
            var remainSeconds: Int64? { KakaRemoteClient.userID(field("remainSeconds")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func itemPage(type: Int? = nil, pageIndex: Int? = nil, pageSize: Int? = nil, needTotalCount: Bool? = nil) async throws -> ItemPageResult {
        try await execute(.itemPage(type: type, pageIndex: pageIndex, pageSize: pageSize, needTotalCount: needTotalCount))
    }

    struct ItemRedDotResult: KakaV2Payload {
        let raw: Any
        var hasNew: Bool? { field("hasNew") as? Bool }
        var hasExpiring: Bool? { field("hasExpiring") as? Bool }
    }
    func itemRedDot() async throws -> ItemRedDotResult {
        try await execute(.itemRedDot())
    }

    struct ItemShopDetailResult: KakaV2Payload {
        let raw: Any
        var id: Int64? { KakaRemoteClient.userID(field("id")) }
        var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
        var itemName: String? { field("itemName") as? String }
        var itemType: Int64? { KakaRemoteClient.userID(field("itemType")) }
        var userLevel: Int64? { KakaRemoteClient.userID(field("userLevel")) }
        var itemSmallImg: String? { field("itemSmallImg") as? String }
        var itemMirrorSmallImg: String? { field("itemMirrorSmallImg") as? String }
        var itemAnchorSmallImg: String? { field("itemAnchorSmallImg") as? String }
        var itemImg: String? { field("itemImg") as? String }
        var effectDurationTier: Int64? { KakaRemoteClient.userID(field("effectDurationTier")) }
        var price: Decimal? { decimalField("price") }
        var validDays: Int64? { KakaRemoteClient.userID(field("validDays")) }
        var sortOrder: Int64? { KakaRemoteClient.userID(field("sortOrder")) }
        var itemWeight: Int64? { KakaRemoteClient.userID(field("itemWeight")) }
        var itemDesc: String? { field("itemDesc") as? String }
    }
    func itemShopDetail(shopConfigId: Int64? = nil) async throws -> ItemShopDetailResult {
        try await execute(.itemShopDetail(shopConfigId: shopConfigId))
    }

    struct ItemShopGetItemResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var price: Decimal? { decimalField("price") }
            var validDays: Decimal? { decimalField("validDays") }
            var hotSale: Int64? { KakaRemoteClient.userID(field("hotSale")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func itemShopGetItem(shopConfigId: Int64? = nil) async throws -> ItemShopGetItemResult {
        try await execute(.itemShopGetItem(shopConfigId: shopConfigId))
    }

    struct ActivityGetActivityByIdResult: KakaV2Payload {
        let raw: Any
        var id: Int64? { KakaRemoteClient.userID(field("id")) }
        var activityName: String? { field("activityName") as? String }
        var activityRule: String? { field("activityRule") as? String }
        var banner: String? { field("banner") as? String }
        var status: String? { field("status") as? String }
        var startCountdown: Int64? { KakaRemoteClient.userID(field("startCountdown")) }
        var endCountdown: Int64? { KakaRemoteClient.userID(field("endCountdown")) }
        var backgroundImage: String? { field("backgroundImage") as? String }
        var valid: Int64? { KakaRemoteClient.userID(field("valid")) }
        var startTime: String? { field("startTime") as? String }
        struct SubActivityListValue: KakaV2Payload {
            let raw: Any
            var id: String? { field("id") as? String }
            var activityId: String? { field("activityId") as? String }
            var subActivityName: String? { field("subActivityName") as? String }
            var subActivityNo: String? { field("subActivityNo") as? String }
            struct GiftsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
                var giftName: String? { field("giftName") as? String }
                var giftSmallImg: String? { field("giftSmallImg") as? String }
                var giftImg: String? { field("giftImg") as? String }
                var appId: String? { field("appId") as? String }
                var vaild: Int64? { KakaRemoteClient.userID(field("vaild")) }
                var createTime: String? { field("createTime") as? String }
                var updateTime: String? { field("updateTime") as? String }
                var userLevel: Int64? { KakaRemoteClient.userID(field("userLevel")) }
                var weight: Int64? { KakaRemoteClient.userID(field("weight")) }
                var giftTypeV2: Int64? { KakaRemoteClient.userID(field("giftTypeV2")) }
                var giftDisplayScene: String? { field("giftDisplayScene") as? String }
                var isOpenBatch: Int64? { KakaRemoteClient.userID(field("isOpenBatch")) }
                var batchTriggerNum: Int64? { KakaRemoteClient.userID(field("batchTriggerNum")) }
                var batchBannerUrl: String? { field("batchBannerUrl") as? String }
                var giftRackBannerUrl: String? { field("giftRackBannerUrl") as? String }
                var bannerUrl: String? { field("bannerUrl") as? String }
            }
            var gifts: [GiftsValue]? { (field("gifts") as? [Any])?.map { GiftsValue(raw: $0) } }
            var status: String? { field("status") as? String }
            var startCountdown: Int64? { KakaRemoteClient.userID(field("startCountdown")) }
            var endCountdown: Int64? { KakaRemoteClient.userID(field("endCountdown")) }
            var activityType: Int64? { KakaRemoteClient.userID(field("activityType")) }
            var statisticalRange: String? { field("statisticalRange") as? String }
            var statisticalType: Int64? { KakaRemoteClient.userID(field("statisticalType")) }
            var subStartTime: String? { field("subStartTime") as? String }
            var subEndTime: String? { field("subEndTime") as? String }
            var basicPoints: Int64? { KakaRemoteClient.userID(field("basicPoints")) }
            var basicGiftMultiplier: Decimal? { decimalField("basicGiftMultiplier") }
            var basicGiftEffectiveIds: String? { field("basicGiftEffectiveIds") as? String }
            var specifiedGiftMultiplier: Decimal? { decimalField("specifiedGiftMultiplier") }
            var specifiedGiftIds: String? { field("specifiedGiftIds") as? String }
            var bonusMultiplier: Decimal? { decimalField("bonusMultiplier") }
            var doublingStartTime: String? { field("doublingStartTime") as? String }
            var doublingEndTime: String? { field("doublingEndTime") as? String }
            var doublingStartDate: String? { field("doublingStartDate") as? String }
            var doublingEndDate: String? { field("doublingEndDate") as? String }
        }
        var subActivityList: [SubActivityListValue]? { (field("subActivityList") as? [Any])?.map { SubActivityListValue(raw: $0) } }
        struct ActivityConfigListValue: KakaV2Payload {
            let raw: Any
            var id: String? { field("id") as? String }
            var activityId: String? { field("activityId") as? String }
            var configType: String? { field("configType") as? String }
            var configKey: String? { field("configKey") as? String }
            var configValue: String? { field("configValue") as? String }
            var subActivityId: String? { field("subActivityId") as? String }
        }
        var activityConfigList: [ActivityConfigListValue]? { (field("activityConfigList") as? [Any])?.map { ActivityConfigListValue(raw: $0) } }
        var endTime: String? { field("endTime") as? String }
    }
    func activityGetActivityById(id: Int64? = nil) async throws -> ActivityGetActivityByIdResult {
        try await execute(.activityGetActivityById(id: id))
    }

    struct LeaderboardGetRealTimeRankingResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var subActivityId: String? { field("subActivityId") as? String }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var statValue: Decimal? { decimalField("statValue") }
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var levelName: String? { field("levelName") as? String }
            var vip: Int64? { KakaRemoteClient.userID(field("vip")) }
            struct ExtraParamsValue: KakaV2Payload {
                let raw: Any
                var diffScore: Decimal? { decimalField("diffScore") }
                struct UserRankListValue: KakaV2Payload {
                    let raw: Any
                    var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                    var statValue: Decimal? { decimalField("statValue") }
                    var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
                    var nickname: String? { field("nickname") as? String }
                    var avatar: String? { field("avatar") as? String }
                    var level: Int64? { KakaRemoteClient.userID(field("level")) }
                    var levelName: String? { field("levelName") as? String }
                    var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
                    var vip: Int64? { KakaRemoteClient.userID(field("vip")) }
                }
                var userRankList: [UserRankListValue]? { (field("userRankList") as? [Any])?.map { UserRankListValue(raw: $0) } }
            }
            var extraParams: ExtraParamsValue? { field("extraParams").map { ExtraParamsValue(raw: $0) } }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func leaderboardGetRealTimeRanking(subActivityId: Int64) async throws -> LeaderboardGetRealTimeRankingResult {
        try await execute(.leaderboardGetRealTimeRanking(subActivityId: subActivityId))
    }

    struct LeaderboardGetUserRankingResult: KakaV2Payload {
        let raw: Any
        var subActivityId: String? { field("subActivityId") as? String }
        var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
        var statValue: Decimal? { decimalField("statValue") }
        var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
        var nickname: String? { field("nickname") as? String }
        var avatar: String? { field("avatar") as? String }
        var level: Int64? { KakaRemoteClient.userID(field("level")) }
        var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
        var levelName: String? { field("levelName") as? String }
        var vip: Int64? { KakaRemoteClient.userID(field("vip")) }
        struct ExtraParamsValue: KakaV2Payload {
            let raw: Any
            var diffScore: Decimal? { decimalField("diffScore") }
            struct UserRankListValue: KakaV2Payload {
                let raw: Any
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var statValue: Decimal? { decimalField("statValue") }
                var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
                var nickname: String? { field("nickname") as? String }
                var avatar: String? { field("avatar") as? String }
                var level: Int64? { KakaRemoteClient.userID(field("level")) }
                var levelName: String? { field("levelName") as? String }
                var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
                var vip: Int64? { KakaRemoteClient.userID(field("vip")) }
            }
            var userRankList: [UserRankListValue]? { (field("userRankList") as? [Any])?.map { UserRankListValue(raw: $0) } }
        }
        var extraParams: ExtraParamsValue? { field("extraParams").map { ExtraParamsValue(raw: $0) } }
    }
    func leaderboardGetUserRanking(subActivityId: Int64? = nil) async throws -> LeaderboardGetUserRankingResult {
        try await execute(.leaderboardGetUserRanking(subActivityId: subActivityId))
    }

    struct WeeklyStarGiftRackResult: KakaV2Payload {
        let raw: Any
        var weekStartTime: String? { field("weekStartTime") as? String }
        var weekEndTime: String? { field("weekEndTime") as? String }
        struct ItemsValue: KakaV2Payload {
            let raw: Any
            var subActivityId: Int64? { KakaRemoteClient.userID(field("subActivityId")) }
            var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
            struct TopUserValue: KakaV2Payload {
                let raw: Any
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var nickname: String? { field("nickname") as? String }
                var avatar: String? { field("avatar") as? String }
            }
            var topUser: TopUserValue? { field("topUser").map { TopUserValue(raw: $0) } }
            var topGiftCount: Int64? { KakaRemoteClient.userID(field("topGiftCount")) }
            var myGiftCount: Int64? { KakaRemoteClient.userID(field("myGiftCount")) }
            var currentUserTop: Bool? { field("currentUserTop") as? Bool }
            var remainingGiftCount: Int64? { KakaRemoteClient.userID(field("remainingGiftCount")) }
        }
        var items: [ItemsValue]? { (field("items") as? [Any])?.map { ItemsValue(raw: $0) } }
    }
    func weeklyStarGiftRack() async throws -> WeeklyStarGiftRackResult {
        try await execute(.weeklyStarGiftRack())
    }

    struct PartyUserGetResult: KakaV2Payload {
        let raw: Any
        var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
        var yxAccid: String? { field("yxAccid") as? String }
        var nickname: String? { field("nickname") as? String }
        var avatar: String? { field("avatar") as? String }
        var levelName: String? { field("levelName") as? String }
        var isVip: Bool? { field("isVip") as? Bool }
        var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
        var headFrame: String? { field("headFrame") as? String }
        var headFrameSmallImg: String? { field("headFrameSmallImg") as? String }
        struct MedalsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var medalName: String? { field("medalName") as? String }
            var fontColor: String? { field("fontColor") as? String }
            var medalImageUrl: String? { field("medalImageUrl") as? String }
            var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
        }
        var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
        var isPlatformAdmin: Bool? { field("isPlatformAdmin") as? Bool }
    }
    func partyUserGet(userId: Int64) async throws -> PartyUserGetResult {
        try await execute(.partyUserGet(userId: userId))
    }

    struct PartyUserPrivilegeListResult: KakaV2Payload {
        let raw: Any
        var isSelf: Bool? { field("isSelf") as? Bool }
        var type: Int64? { KakaRemoteClient.userID(field("type")) }
        struct ListValue: KakaV2Payload {
            let raw: Any
            var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
            var bagId: Int64? { KakaRemoteClient.userID(field("bagId")) }
            var shopConfigId: Int64? { KakaRemoteClient.userID(field("shopConfigId")) }
            var name: String? { field("name") as? String }
            var img: String? { field("img") as? String }
            var previewImg: String? { field("previewImg") as? String }
            var isObtained: Bool? { field("isObtained") as? Bool }
            var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            var remainTime: Int64? { KakaRemoteClient.userID(field("remainTime")) }
            var minSkuPrice: Decimal? { decimalField("minSkuPrice") }
        }
        var list: [ListValue]? { (field("list") as? [Any])?.map { ListValue(raw: $0) } }
    }
    func partyUserPrivilegeList(targetUserId: Int64, type: Int) async throws -> PartyUserPrivilegeListResult {
        try await execute(.partyUserPrivilegeList(targetUserId: targetUserId, type: type))
    }

    struct PartyUserVehicleCardResult: KakaV2Payload {
        let raw: Any
        var hasVehicle: Bool? { field("hasVehicle") as? Bool }
        var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
        var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
        var bagId: Int64? { KakaRemoteClient.userID(field("bagId")) }
        var shopConfigId: Int64? { KakaRemoteClient.userID(field("shopConfigId")) }
        var name: String? { field("name") as? String }
        var previewUrl: String? { field("previewUrl") as? String }
        var img: String? { field("img") as? String }
        var remainTime: Int64? { KakaRemoteClient.userID(field("remainTime")) }
        var viewerHasSameVehicle: Bool? { field("viewerHasSameVehicle") as? Bool }
    }
    func partyUserVehicleCard(targetUserId: Int64) async throws -> PartyUserVehicleCardResult {
        try await execute(.partyUserVehicleCard(targetUserId: targetUserId))
    }

    struct GemExchangeRecordResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var costNum: Decimal? { decimalField("costNum") }
            var remark: String? { field("remark") as? String }
            var flowScene: String? { field("flowScene") as? String }
            var createTime: Int64? { KakaRemoteClient.userID(field("createTime")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func gemExchangeRecord(pageIndex: Int? = nil, pageSize: Int? = nil, offset: Int64? = nil) async throws -> GemExchangeRecordResult {
        try await execute(.gemExchangeRecord(pageIndex: pageIndex, pageSize: pageSize, offset: offset))
    }

    struct PartyGiftGetPartyRoomGiftResult: KakaV2Payload {
        let raw: Any
        struct GiftInfoDtoListValue: KakaV2Payload {
            let raw: Any
            var tabName: String? { field("tabName") as? String }
            struct GiftVoListValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var name: String? { field("name") as? String }
                var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
                var giftSmallImg: String? { field("giftSmallImg") as? String }
                var giftImg: String? { field("giftImg") as? String }
                var giftEffectType: Int64? { KakaRemoteClient.userID(field("giftEffectType")) }
                var giftProjectileImg: String? { field("giftProjectileImg") as? String }
                var giftHitSvga: String? { field("giftHitSvga") as? String }
                var vaild: Int64? { KakaRemoteClient.userID(field("vaild")) }
                var category: String? { field("category") as? String }
                var unlock: String? { field("unlock") as? String }
                var level: Int64? { KakaRemoteClient.userID(field("level")) }
                var weight: Int64? { KakaRemoteClient.userID(field("weight")) }
                var giftTypeV2: Int64? { KakaRemoteClient.userID(field("giftTypeV2")) }
                var giftShowRang: String? { field("giftShowRang") as? String }
                var giftDisplayScene: String? { field("giftDisplayScene") as? String }
                var isOpenBatch: Int64? { KakaRemoteClient.userID(field("isOpenBatch")) }
                var batchTriggerNum: Int64? { KakaRemoteClient.userID(field("batchTriggerNum")) }
                var batchBannerUrl: String? { field("batchBannerUrl") as? String }
                var giftRackBannerUrl: String? { field("giftRackBannerUrl") as? String }
                var giftRackJumpUrl: String? { field("giftRackJumpUrl") as? String }
                var giftRackBannerShowType: Int64? { KakaRemoteClient.userID(field("giftRackBannerShowType")) }
                var bannerUrl: String? { field("bannerUrl") as? String }
                var tempId: Int64? { KakaRemoteClient.userID(field("tempId")) }
                var badgeCode: String? { field("badgeCode") as? String }
                var badgeImageUrl: String? { field("badgeImageUrl") as? String }
                var mysteryBoxConfigId: Int64? { KakaRemoteClient.userID(field("mysteryBoxConfigId")) }
                var giftGrowthValue: Decimal? { decimalField("giftGrowthValue") }
            }
            var giftVoList: [GiftVoListValue]? { (field("giftVoList") as? [Any])?.map { GiftVoListValue(raw: $0) } }
        }
        var giftInfoDtoList: [GiftInfoDtoListValue]? { (field("giftInfoDtoList") as? [Any])?.map { GiftInfoDtoListValue(raw: $0) } }
        var userDiamond: Decimal? { decimalField("userDiamond") }
        var sendGiftConfig: [Any]? { field("sendGiftConfig") as? [Any] }
        struct TabsValue: KakaV2Payload {
            let raw: Any
            var tabCode: String? { field("tabCode") as? String }
            var tabName: String? { field("tabName") as? String }
            var tabSort: Int64? { KakaRemoteClient.userID(field("tabSort")) }
            var isDefault: Bool? { field("isDefault") as? Bool }
            struct GiftsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var name: String? { field("name") as? String }
                var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
                var giftSmallImg: String? { field("giftSmallImg") as? String }
                var giftImg: String? { field("giftImg") as? String }
                var giftEffectType: Int64? { KakaRemoteClient.userID(field("giftEffectType")) }
                var giftProjectileImg: String? { field("giftProjectileImg") as? String }
                var giftHitSvga: String? { field("giftHitSvga") as? String }
                var vaild: Int64? { KakaRemoteClient.userID(field("vaild")) }
                var category: String? { field("category") as? String }
                var unlock: String? { field("unlock") as? String }
                var level: Int64? { KakaRemoteClient.userID(field("level")) }
                var weight: Int64? { KakaRemoteClient.userID(field("weight")) }
                var giftTypeV2: Int64? { KakaRemoteClient.userID(field("giftTypeV2")) }
                var giftShowRang: String? { field("giftShowRang") as? String }
                var giftDisplayScene: String? { field("giftDisplayScene") as? String }
                var isOpenBatch: Int64? { KakaRemoteClient.userID(field("isOpenBatch")) }
                var batchTriggerNum: Int64? { KakaRemoteClient.userID(field("batchTriggerNum")) }
                var batchBannerUrl: String? { field("batchBannerUrl") as? String }
                var giftRackBannerUrl: String? { field("giftRackBannerUrl") as? String }
                var giftRackJumpUrl: String? { field("giftRackJumpUrl") as? String }
                var giftRackBannerShowType: Int64? { KakaRemoteClient.userID(field("giftRackBannerShowType")) }
                var bannerUrl: String? { field("bannerUrl") as? String }
                var tempId: Int64? { KakaRemoteClient.userID(field("tempId")) }
                var badgeCode: String? { field("badgeCode") as? String }
                var badgeImageUrl: String? { field("badgeImageUrl") as? String }
                var mysteryBoxConfigId: Int64? { KakaRemoteClient.userID(field("mysteryBoxConfigId")) }
                var giftGrowthValue: Decimal? { decimalField("giftGrowthValue") }
            }
            var gifts: [GiftsValue]? { (field("gifts") as? [Any])?.map { GiftsValue(raw: $0) } }
        }
        var tabs: [TabsValue]? { (field("tabs") as? [Any])?.map { TabsValue(raw: $0) } }
        var apiVersion: Int64? { KakaRemoteClient.userID(field("apiVersion")) }
    }
    func partyGiftGetPartyRoomGift(showType: String? = nil, apiVersion: Int? = nil, roomId: Int64? = nil, showMysteryBox: Bool? = nil) async throws -> PartyGiftGetPartyRoomGiftResult {
        try await execute(.partyGiftGetPartyRoomGift(showType: showType, apiVersion: apiVersion, roomId: roomId, showMysteryBox: showMysteryBox))
    }

    struct PartyGiftQuickGiftListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var name: String? { field("name") as? String }
            var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
            var giftSmallImg: String? { field("giftSmallImg") as? String }
            var giftImg: String? { field("giftImg") as? String }
            var giftEffectType: Int64? { KakaRemoteClient.userID(field("giftEffectType")) }
            var giftProjectileImg: String? { field("giftProjectileImg") as? String }
            var giftHitSvga: String? { field("giftHitSvga") as? String }
            var vaild: Int64? { KakaRemoteClient.userID(field("vaild")) }
            var category: String? { field("category") as? String }
            var unlock: String? { field("unlock") as? String }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var weight: Int64? { KakaRemoteClient.userID(field("weight")) }
            var giftTypeV2: Int64? { KakaRemoteClient.userID(field("giftTypeV2")) }
            var giftShowRang: String? { field("giftShowRang") as? String }
            var giftDisplayScene: String? { field("giftDisplayScene") as? String }
            var isOpenBatch: Int64? { KakaRemoteClient.userID(field("isOpenBatch")) }
            var batchTriggerNum: Int64? { KakaRemoteClient.userID(field("batchTriggerNum")) }
            var batchBannerUrl: String? { field("batchBannerUrl") as? String }
            var giftRackBannerUrl: String? { field("giftRackBannerUrl") as? String }
            var giftRackJumpUrl: String? { field("giftRackJumpUrl") as? String }
            var giftRackBannerShowType: Int64? { KakaRemoteClient.userID(field("giftRackBannerShowType")) }
            var bannerUrl: String? { field("bannerUrl") as? String }
            var tempId: Int64? { KakaRemoteClient.userID(field("tempId")) }
            var badgeCode: String? { field("badgeCode") as? String }
            var badgeImageUrl: String? { field("badgeImageUrl") as? String }
            var mysteryBoxConfigId: Int64? { KakaRemoteClient.userID(field("mysteryBoxConfigId")) }
            var giftGrowthValue: Decimal? { decimalField("giftGrowthValue") }
            var source: String? { field("source") as? String }
            var quantity: Int64? { KakaRemoteClient.userID(field("quantity")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyGiftQuickGiftList(roomId: Int64? = nil) async throws -> PartyGiftQuickGiftListResult {
        try await execute(.partyGiftQuickGiftList(roomId: roomId))
    }

    struct PartyEventCreateConfigResult: KakaV2Payload {
        let raw: Any
        struct RoomsValue: KakaV2Payload {
            let raw: Any
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            var roomName: String? { field("roomName") as? String }
            var roomAvatar: String? { field("roomAvatar") as? String }
        }
        var rooms: [RoomsValue]? { (field("rooms") as? [Any])?.map { RoomsValue(raw: $0) } }
        var maxDurationHours: Int64? { KakaRemoteClient.userID(field("maxDurationHours")) }
        var remindMinutes: Int64? { KakaRemoteClient.userID(field("remindMinutes")) }
    }
    func partyEventCreateConfig() async throws -> PartyEventCreateConfigResult {
        try await execute(.partyEventCreateConfig())
    }

    struct PartyEventDetailResult: KakaV2Payload {
        let raw: Any
        var eventId: Int64? { KakaRemoteClient.userID(field("eventId")) }
        var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
        var nickname: String? { field("nickname") as? String }
        var avatar: String? { field("avatar") as? String }
        var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
        var yxAccid: String? { field("yxAccid") as? String }
        var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
        var title: String? { field("title") as? String }
        var description: String? { field("description") as? String }
        var coverUrl: String? { field("coverUrl") as? String }
        var startTimeMs: Int64? { KakaRemoteClient.userID(field("startTimeMs")) }
        var endTimeMs: Int64? { KakaRemoteClient.userID(field("endTimeMs")) }
        var reviewStatus: Int64? { KakaRemoteClient.userID(field("reviewStatus")) }
        var status: String? { field("status") as? String }
        var subscribeCount: Int64? { KakaRemoteClient.userID(field("subscribeCount")) }
        var subscribed: Bool? { field("subscribed") as? Bool }
        var owner: Bool? { field("owner") as? Bool }
        struct SubscribersValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var levelName: String? { field("levelName") as? String }
            var isVip: Bool? { field("isVip") as? Bool }
        }
        var subscribers: [SubscribersValue]? { (field("subscribers") as? [Any])?.map { SubscribersValue(raw: $0) } }
        var creatorFollowed: Bool? { field("creatorFollowed") as? Bool }
        var creatorLevel: Int64? { KakaRemoteClient.userID(field("creatorLevel")) }
        var creatorLevelName: String? { field("creatorLevelName") as? String }
        var creatorIsVip: Bool? { field("creatorIsVip") as? Bool }
    }
    func partyEventDetail(eventId: Int64) async throws -> PartyEventDetailResult {
        try await execute(.partyEventDetail(eventId: eventId))
    }

    struct PartyEventListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var eventId: Int64? { KakaRemoteClient.userID(field("eventId")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
            var title: String? { field("title") as? String }
            var description: String? { field("description") as? String }
            var coverUrl: String? { field("coverUrl") as? String }
            var startTimeMs: Int64? { KakaRemoteClient.userID(field("startTimeMs")) }
            var endTimeMs: Int64? { KakaRemoteClient.userID(field("endTimeMs")) }
            var reviewStatus: Int64? { KakaRemoteClient.userID(field("reviewStatus")) }
            var status: String? { field("status") as? String }
            var subscribeCount: Int64? { KakaRemoteClient.userID(field("subscribeCount")) }
            var subscribed: Bool? { field("subscribed") as? Bool }
            var owner: Bool? { field("owner") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyEventList(page: Int? = nil, size: Int? = nil) async throws -> PartyEventListResult {
        try await execute(.partyEventList(page: page, size: size))
    }

    struct PartyEventMyCreatedResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var eventId: Int64? { KakaRemoteClient.userID(field("eventId")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
            var title: String? { field("title") as? String }
            var description: String? { field("description") as? String }
            var coverUrl: String? { field("coverUrl") as? String }
            var startTimeMs: Int64? { KakaRemoteClient.userID(field("startTimeMs")) }
            var endTimeMs: Int64? { KakaRemoteClient.userID(field("endTimeMs")) }
            var reviewStatus: Int64? { KakaRemoteClient.userID(field("reviewStatus")) }
            var status: String? { field("status") as? String }
            var subscribeCount: Int64? { KakaRemoteClient.userID(field("subscribeCount")) }
            var subscribed: Bool? { field("subscribed") as? Bool }
            var owner: Bool? { field("owner") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyEventMyCreated(page: Int? = nil, size: Int? = nil) async throws -> PartyEventMyCreatedResult {
        try await execute(.partyEventMyCreated(page: page, size: size))
    }

    struct PartyEventMySubscribedResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var eventId: Int64? { KakaRemoteClient.userID(field("eventId")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
            var title: String? { field("title") as? String }
            var description: String? { field("description") as? String }
            var coverUrl: String? { field("coverUrl") as? String }
            var startTimeMs: Int64? { KakaRemoteClient.userID(field("startTimeMs")) }
            var endTimeMs: Int64? { KakaRemoteClient.userID(field("endTimeMs")) }
            var reviewStatus: Int64? { KakaRemoteClient.userID(field("reviewStatus")) }
            var status: String? { field("status") as? String }
            var subscribeCount: Int64? { KakaRemoteClient.userID(field("subscribeCount")) }
            var subscribed: Bool? { field("subscribed") as? Bool }
            var owner: Bool? { field("owner") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyEventMySubscribed(page: Int? = nil, size: Int? = nil) async throws -> PartyEventMySubscribedResult {
        try await execute(.partyEventMySubscribed(page: page, size: size))
    }

    struct VehicleWallResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
            var bagId: Int64? { KakaRemoteClient.userID(field("bagId")) }
            var shopConfigId: Int64? { KakaRemoteClient.userID(field("shopConfigId")) }
            var itemName: String? { field("itemName") as? String }
            var itemSmallImg: String? { field("itemSmallImg") as? String }
            var itemImg: String? { field("itemImg") as? String }
            var itemType: Int64? { KakaRemoteClient.userID(field("itemType")) }
            var itemWeight: Int64? { KakaRemoteClient.userID(field("itemWeight")) }
            var obtainedAt: String? { field("obtainedAt") as? String }
            var expireTime: Int64? { KakaRemoteClient.userID(field("expireTime")) }
            var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
            var isFromBag: Int64? { KakaRemoteClient.userID(field("isFromBag")) }
            var minSkuPrice: Decimal? { decimalField("minSkuPrice") }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func vehicleWall(userId: Int64) async throws -> VehicleWallResult {
        try await execute(.vehicleWall(userId: userId))
    }

    struct VehicleUnreadResult: KakaV2Payload {
        let raw: Any
        var hasUnread: Bool? { field("hasUnread") as? Bool }
    }
    func vehicleUnread() async throws -> VehicleUnreadResult {
        try await execute(.vehicleUnread())
    }

    struct ClubMyApplicationsResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var applicationId: Int64? { KakaRemoteClient.userID(field("applicationId")) }
            var clubId: Int64? { KakaRemoteClient.userID(field("clubId")) }
            var clubName: String? { field("clubName") as? String }
            var clubAvatar: String? { field("clubAvatar") as? String }
            var status: String? { field("status") as? String }
            var applyTime: String? { field("applyTime") as? String }
            var auditTime: String? { field("auditTime") as? String }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func clubMyApplications() async throws -> ClubMyApplicationsResult {
        try await execute(.clubMyApplications())
    }

    struct ClubTaskPanelResult: KakaV2Payload {
        let raw: Any
        var eligible: Bool? { field("eligible") as? Bool }
        var viewerRole: String? { field("viewerRole") as? String }
        struct TasksValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var taskType: String? { field("taskType") as? String }
            var taskId: Int64? { KakaRemoteClient.userID(field("taskId")) }
            var claimStatus: Int64? { KakaRemoteClient.userID(field("claimStatus")) }
            var taskName: String? { field("taskName") as? String }
            var taskDesc: String? { field("taskDesc") as? String }
            var attribution: String? { field("attribution") as? String }
            var taskCondition: String? { field("taskCondition") as? String }
            var targetMinutes: Int64? { KakaRemoteClient.userID(field("targetMinutes")) }
            var peopleCount: Int64? { KakaRemoteClient.userID(field("peopleCount")) }
            var onlineCount: Int64? { KakaRemoteClient.userID(field("onlineCount")) }
            var currentMinutes: Decimal? { decimalField("currentMinutes") }
            var status: String? { field("status") as? String }
            var statusCode: Int64? { KakaRemoteClient.userID(field("statusCode")) }
            var rewardType: Int64? { KakaRemoteClient.userID(field("rewardType")) }
            var rewardValue: Int64? { KakaRemoteClient.userID(field("rewardValue")) }
            var rewardPropId: Int64? { KakaRemoteClient.userID(field("rewardPropId")) }
            var rewardValidHours: Int64? { KakaRemoteClient.userID(field("rewardValidHours")) }
        }
        var tasks: [TasksValue]? { (field("tasks") as? [Any])?.map { TasksValue(raw: $0) } }
    }
    func clubTaskPanel(clubId: Int64? = nil, imTeamId: String? = nil) async throws -> ClubTaskPanelResult {
        try await execute(.clubTaskPanel(clubId: clubId, imTeamId: imTeamId))
    }

    struct ClubCardResult: KakaV2Payload {
        let raw: Any
        var clubId: Int64? { KakaRemoteClient.userID(field("clubId")) }
        var ownerUserId: Int64? { KakaRemoteClient.userID(field("ownerUserId")) }
        var name: String? { field("name") as? String }
        var avatar: String? { field("avatar") as? String }
        var userLevelReq: Int64? { KakaRemoteClient.userID(field("userLevelReq")) }
        var anchorCount: Int64? { KakaRemoteClient.userID(field("anchorCount")) }
        var anchorLimit: Int64? { KakaRemoteClient.userID(field("anchorLimit")) }
        var userCount: Int64? { KakaRemoteClient.userID(field("userCount")) }
        var userLimit: Int64? { KakaRemoteClient.userID(field("userLimit")) }
        var memberCount: Int64? { KakaRemoteClient.userID(field("memberCount")) }
        var top5MemberAvatars: [String]? { field("top5MemberAvatars") as? [String] }
        var viewerJoinStatus: String? { field("viewerJoinStatus") as? String }
        var viewerRole: String? { field("viewerRole") as? String }
        var viewerGlobalAdmin: Bool? { field("viewerGlobalAdmin") as? Bool }
        var full: Bool? { field("full") as? Bool }
        var imTeamId: String? { field("imTeamId") as? String }
        var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
        var topic: String? { field("topic") as? String }
    }
    func clubCard(clubId: Int64? = nil, imTeamId: String? = nil, ownerUserId: Int64? = nil) async throws -> ClubCardResult {
        try await execute(.clubCard(clubId: clubId, imTeamId: imTeamId, ownerUserId: ownerUserId))
    }

    struct ClubMembersResult: KakaV2Payload {
        let raw: Any
        struct ListValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var accid: String? { field("accid") as? String }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var clubRole: String? { field("clubRole") as? String }
            var level: String? { field("level") as? String }
        }
        var list: [ListValue]? { (field("list") as? [Any])?.map { ListValue(raw: $0) } }
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
    }
    func clubMembers(clubId: Int64? = nil, imTeamId: String? = nil, page: Int? = nil, size: Int? = nil) async throws -> ClubMembersResult {
        try await execute(.clubMembers(clubId: clubId, imTeamId: imTeamId, page: page, size: size))
    }

    struct ClubMemberCardResult: KakaV2Payload {
        let raw: Any
        var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
        var avatar: String? { field("avatar") as? String }
        var nickname: String? { field("nickname") as? String }
        var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
        var levelName: String? { field("levelName") as? String }
        var age: Int64? { KakaRemoteClient.userID(field("age")) }
        var countryName: String? { field("countryName") as? String }
        var followCount: Int64? { KakaRemoteClient.userID(field("followCount")) }
        var beFollowCount: Int64? { KakaRemoteClient.userID(field("beFollowCount")) }
        var followFlag: Bool? { field("followFlag") as? Bool }
        var onlineGroupStatus: Int64? { KakaRemoteClient.userID(field("onlineGroupStatus")) }
        var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
        var icon: String? { field("icon") as? String }
        var yxAccid: String? { field("yxAccid") as? String }
        struct MedalsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var medalName: String? { field("medalName") as? String }
            var fontColor: String? { field("fontColor") as? String }
            var medalImageUrl: String? { field("medalImageUrl") as? String }
            var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
        }
        var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
        var isPlatformAdmin: Bool? { field("isPlatformAdmin") as? Bool }
        var cardFrame: String? { field("cardFrame") as? String }
        var cardFrameAnchor: String? { field("cardFrameAnchor") as? String }
        var clubRole: String? { field("clubRole") as? String }
        var muted: Bool? { field("muted") as? Bool }
        var canMute: Bool? { field("canMute") as? Bool }
        var canKick: Bool? { field("canKick") as? Bool }
    }
    func clubMemberCard(userId: Int64? = nil, yxAccid: String? = nil, clubId: Int64? = nil, imTeamId: String? = nil) async throws -> ClubMemberCardResult {
        try await execute(.clubMemberCard(userId: userId, yxAccid: yxAccid, clubId: clubId, imTeamId: imTeamId))
    }

    func itemMarkRead() async throws -> Acknowledgement {
        try await execute(.itemMarkRead())
    }

    func vehicleMarkRead() async throws -> Acknowledgement {
        try await execute(.vehicleMarkRead())
    }

    func itemOps(type: Int, id: Int64) async throws -> Acknowledgement {
        try await execute(.itemOps(type: type, id: id))
    }

    func partyMusicLike(songId: Int64, type: Int, musicType: Int? = nil) async throws -> Acknowledgement {
        try await execute(.partyMusicLike(songId: songId, type: type, musicType: musicType))
    }

    func partyMusicRemoveLocalMusic(musicIdList: [Int64]) async throws -> Acknowledgement {
        try await execute(.partyMusicRemoveLocalMusic(musicIdList: musicIdList))
    }

    func partyRoomRemoveKickOutBlacklist(roomId: Int64, targetUserId: Int64) async throws -> Acknowledgement {
        try await execute(.partyRoomRemoveKickOutBlacklist(roomId: roomId, targetUserId: targetUserId))
    }

    func partyEventUnsubscribe(eventId: Int64) async throws -> Acknowledgement {
        try await execute(.partyEventUnsubscribe(eventId: eventId))
    }

    func partyUserWearMedal(medalIds: [Int64]? = nil, wearStatus: Int) async throws -> Acknowledgement {
        try await execute(.partyUserWearMedal(medalIds: medalIds, wearStatus: wearStatus))
    }

    func partyRoomEditAnnouncement(roomId: Int64, announcement: String? = nil) async throws -> Acknowledgement {
        try await execute(.partyRoomEditAnnouncement(roomId: roomId, announcement: announcement))
    }

    func partyRoomSetBgImages(roomId: Int64, bgImgId: Int64) async throws -> Acknowledgement {
        try await execute(.partyRoomSetBgImages(roomId: roomId, bgImgId: bgImgId))
    }

    func partyRoomInviteUserRoom(inviteYxAccIds: [String], roomId: Int64) async throws -> Acknowledgement {
        try await execute(.partyRoomInviteUserRoom(inviteYxAccIds: inviteYxAccIds, roomId: roomId))
    }

    func partyRoomOpenEffect(type: Int? = nil, roomId: Int64) async throws -> Acknowledgement {
        try await execute(.partyRoomOpenEffect(type: type, roomId: roomId))
    }

    struct MountQuickConfigResult: KakaV2Payload {
        let raw: Any
        var pushLimit: Int64? { KakaRemoteClient.userID(field("pushLimit")) }
        var perMountPushLimit: Int64? { KakaRemoteClient.userID(field("perMountPushLimit")) }
        var ownedMounts: [Any]? { field("ownedMounts") as? [Any] }
        struct WhitelistValue: KakaV2Payload {
            let raw: Any
            var mountId: Int64? { KakaRemoteClient.userID(field("mountId")) }
            var defaultTierDays: Int64? { KakaRemoteClient.userID(field("defaultTierDays")) }
            var mountStatus: Int64? { KakaRemoteClient.userID(field("mountStatus")) }
        }
        var whitelist: [WhitelistValue]? { (field("whitelist") as? [Any])?.map { WhitelistValue(raw: $0) } }
    }
    func mountQuickConfig(yxRoomId: String? = nil) async throws -> MountQuickConfigResult {
        try await execute(.mountQuickConfig(yxRoomId: yxRoomId))
    }

    func partyMsgDelete(roomId: Int64, msgIdServer: String, msgTimetag: Int64, fromAccid: String) async throws -> Acknowledgement {
        try await execute(.partyMsgDelete(roomId: roomId, msgIdServer: msgIdServer, msgTimetag: msgTimetag, fromAccid: fromAccid))
    }

    func partyEventShare(eventId: Int64, inviteYxAccIds: [String]) async throws -> Acknowledgement {
        try await execute(.partyEventShare(eventId: eventId, inviteYxAccIds: inviteYxAccIds))
    }

    struct PartyEventCreateResult: KakaV2Payload {
        let raw: Any
        var eventId: Int64? { KakaRemoteClient.userID(field("eventId")) }
    }
    func partyEventCreate(partyRoomId: Int64, title: String, description: String? = nil, coverUrl: String, startTimeMs: Int64, endTimeMs: Int64) async throws -> PartyEventCreateResult {
        try await execute(.partyEventCreate(partyRoomId: partyRoomId, title: title, description: description, coverUrl: coverUrl, startTimeMs: startTimeMs, endTimeMs: endTimeMs))
    }

    func partyEventEdit(eventId: Int64, title: String? = nil, description: String? = nil, coverUrl: String? = nil, startTimeMs: Int64? = nil, endTimeMs: Int64? = nil) async throws -> Acknowledgement {
        try await execute(.partyEventEdit(eventId: eventId, title: title, description: description, coverUrl: coverUrl, startTimeMs: startTimeMs, endTimeMs: endTimeMs))
    }

    func partyEventCancel(eventId: Int64) async throws -> Acknowledgement {
        try await execute(.partyEventCancel(eventId: eventId))
    }

    func partyEventSubscribe(eventId: Int64) async throws -> Acknowledgement {
        try await execute(.partyEventSubscribe(eventId: eventId))
    }

    func clubApply(clubId: Int64) async throws -> Acknowledgement {
        try await execute(.clubApply(clubId: clubId))
    }

    func clubExitRequest(clubId: Int64) async throws -> Acknowledgement {
        try await execute(.clubExitRequest(clubId: clubId))
    }

    struct PartyRoomCreateResult: KakaV2Payload {
        let raw: Any
        var id: Int64? { KakaRemoteClient.userID(field("id")) }
        var yxRoomId: String? { field("yxRoomId") as? String }
        var agoraChannelId: String? { field("agoraChannelId") as? String }
        var ownerId: Int64? { KakaRemoteClient.userID(field("ownerId")) }
        var roomName: String? { field("roomName") as? String }
        var roomAvatar: String? { field("roomAvatar") as? String }
        var password: String? { field("password") as? String }
        var countryId: String? { field("countryId") as? String }
        var greetingMessage: String? { field("greetingMessage") as? String }
        var announcement: String? { field("announcement") as? String }
        var roomLanguage: String? { field("roomLanguage") as? String }
        var roomType: String? { field("roomType") as? String }
        var heatValue: Int64? { KakaRemoteClient.userID(field("heatValue")) }
        var roomStatus: Int64? { KakaRemoteClient.userID(field("roomStatus")) }
        var lockFlag: Int64? { KakaRemoteClient.userID(field("lockFlag")) }
    }
    func partyRoomCreate(roomName: String, roomAvatar: String? = nil, greetingMessage: String, roomLanguage: String, roomTempId: Int64? = nil, roomType: String? = nil, bgImgId: Int64? = nil) async throws -> PartyRoomCreateResult {
        try await execute(.partyRoomCreate(roomName: roomName, roomAvatar: roomAvatar, greetingMessage: greetingMessage, roomLanguage: roomLanguage, roomTempId: roomTempId, roomType: roomType, bgImgId: bgImgId))
    }

    func partyRoomUpdateRoom(roomId: Int64, roomName: String? = nil, greetingMessage: String? = nil, roomLanguage: String? = nil, roomAvatar: String? = nil, roomType: String? = nil) async throws -> Acknowledgement {
        try await execute(.partyRoomUpdateRoom(roomId: roomId, roomName: roomName, greetingMessage: greetingMessage, roomLanguage: roomLanguage, roomAvatar: roomAvatar, roomType: roomType))
    }

    func partyRoomLockRoom(roomId: Int64, lockRoomFlag: Int, password: String? = nil) async throws -> Acknowledgement {
        try await execute(.partyRoomLockRoom(roomId: roomId, lockRoomFlag: lockRoomFlag, password: password))
    }

    func partyMusicPlay(songId: Int64? = nil, roomId: Int64, musicType: Int? = nil, playMode: Int? = nil, volume: Int? = nil, actionType: Int) async throws -> Acknowledgement {
        try await execute(.partyMusicPlay(songId: songId, roomId: roomId, musicType: musicType, playMode: playMode, volume: volume, actionType: actionType))
    }

    func partyMusicUpdate(roomId: Int64, songId: Int64? = nil, volume: Int? = nil, playMode: Int? = nil, playStatus: Int? = nil) async throws -> Acknowledgement {
        try await execute(.partyMusicUpdate(roomId: roomId, songId: songId, volume: volume, playMode: playMode, playStatus: playStatus))
    }

    func partyMusicEnableMusic(roomId: Int64, isEnable: Int, yxRoomId: String) async throws -> Acknowledgement {
        try await execute(.partyMusicEnableMusic(roomId: roomId, isEnable: isEnable, yxRoomId: yxRoomId))
    }

    func partyRoomUpdateOnSeatEnable(roomId: Int64, enable: Int) async throws -> Acknowledgement {
        try await execute(.partyRoomUpdateOnSeatEnable(roomId: roomId, enable: enable))
    }

    func partySeatCloseHostSeat(roomId: Int64, yxRoomId: String, seatIndex: Int? = nil, roomTempId: Int64? = nil) async throws -> Acknowledgement {
        try await execute(.partySeatCloseHostSeat(roomId: roomId, yxRoomId: yxRoomId, seatIndex: seatIndex, roomTempId: roomTempId))
    }

    func partySeatGiveUpQueueSeat(roomId: Int64, yxRoomId: String) async throws -> Acknowledgement {
        try await execute(.partySeatGiveUpQueueSeat(roomId: roomId, yxRoomId: yxRoomId))
    }

    func partySeatLockSeat(roomId: Int64, seatIndex: Int, yxRoomId: String, operatorType: Int, roomTempId: Int64? = nil) async throws -> Acknowledgement {
        try await execute(.partySeatLockSeat(roomId: roomId, seatIndex: seatIndex, yxRoomId: yxRoomId, operatorType: operatorType, roomTempId: roomTempId))
    }

    func partySeatRefuseQueueSeat(roomId: Int64, targetUserId: Int64, yxRoomId: String) async throws -> Acknowledgement {
        try await execute(.partySeatRefuseQueueSeat(roomId: roomId, targetUserId: targetUserId, yxRoomId: yxRoomId))
    }

    struct PartySeatAgreeSeatResult: KakaV2Payload {
        let raw: Any
        var countdown: Int64? { KakaRemoteClient.userID(field("countdown")) }
        var msg: String? { field("msg") as? String }
        var code: String? { field("code") as? String }
    }
    func partySeatAgreeSeat(roomId: Int64, seatIndex: Int, targetUserId: Int64, operatorType: Int, yxRoomId: String, roomTempId: Int64? = nil) async throws -> PartySeatAgreeSeatResult {
        try await execute(.partySeatAgreeSeat(roomId: roomId, seatIndex: seatIndex, targetUserId: targetUserId, operatorType: operatorType, yxRoomId: yxRoomId, roomTempId: roomTempId))
    }

    func partySeatDownSeat(roomId: Int64, seatIndex: Int, yxRoomId: String, isSelf: Bool? = nil, roomTempId: Int64? = nil, isAdmin: Bool? = nil) async throws -> Acknowledgement {
        try await execute(.partySeatDownSeat(roomId: roomId, seatIndex: seatIndex, yxRoomId: yxRoomId, isSelf: isSelf, roomTempId: roomTempId, isAdmin: isAdmin))
    }

    struct PartySeatHoldSeatResult: KakaV2Payload {
        let raw: Any
        var countdown: Int64? { KakaRemoteClient.userID(field("countdown")) }
        var msg: String? { field("msg") as? String }
        var code: String? { field("code") as? String }
    }
    func partySeatHoldSeat(roomId: Int64, seatIndex: Int, targetUserId: Int64, operatorType: Int, yxRoomId: String, roomTempId: Int64? = nil) async throws -> PartySeatHoldSeatResult {
        try await execute(.partySeatHoldSeat(roomId: roomId, seatIndex: seatIndex, targetUserId: targetUserId, operatorType: operatorType, yxRoomId: yxRoomId, roomTempId: roomTempId))
    }

    struct PartySeatOnSeatResult: KakaV2Payload {
        let raw: Any
        var countdown: Int64? { KakaRemoteClient.userID(field("countdown")) }
        var msg: String? { field("msg") as? String }
        var code: String? { field("code") as? String }
    }
    func partySeatOnSeat(roomId: Int64, seatIndex: Int, yxRoomId: String, isSelf: Bool? = nil, roomTempId: Int64? = nil, isAdmin: Bool? = nil) async throws -> PartySeatOnSeatResult {
        try await execute(.partySeatOnSeat(roomId: roomId, seatIndex: seatIndex, yxRoomId: yxRoomId, isSelf: isSelf, roomTempId: roomTempId, isAdmin: isAdmin))
    }

    func partySeatProhibitSeat(roomId: Int64, seatIndex: Int, yxRoomId: String, operatorType: Int, roomTempId: Int64? = nil) async throws -> Acknowledgement {
        try await execute(.partySeatProhibitSeat(roomId: roomId, seatIndex: seatIndex, yxRoomId: yxRoomId, operatorType: operatorType, roomTempId: roomTempId))
    }

    func partySeatUpdateMedia(roomId: Int64, seatIndex: Int, type: Int, enable: Int, yxRoomId: String) async throws -> Acknowledgement {
        try await execute(.partySeatUpdateMedia(roomId: roomId, seatIndex: seatIndex, type: type, enable: enable, yxRoomId: yxRoomId))
    }

    struct PartyRoomEnterResult: KakaV2Payload {
        let raw: Any
        var id: Int64? { KakaRemoteClient.userID(field("id")) }
        var yxRoomId: String? { field("yxRoomId") as? String }
        var agoraChannelId: String? { field("agoraChannelId") as? String }
        var ownerId: Int64? { KakaRemoteClient.userID(field("ownerId")) }
        var roomName: String? { field("roomName") as? String }
        var roomAvatar: String? { field("roomAvatar") as? String }
        var password: String? { field("password") as? String }
        var countryId: String? { field("countryId") as? String }
        var greetingMessage: String? { field("greetingMessage") as? String }
        var announcement: String? { field("announcement") as? String }
        var roomLanguage: String? { field("roomLanguage") as? String }
        var heatValue: Int64? { KakaRemoteClient.userID(field("heatValue")) }
        var roomStatus: Int64? { KakaRemoteClient.userID(field("roomStatus")) }
        var lockFlag: Int64? { KakaRemoteClient.userID(field("lockFlag")) }
        var isFollowOwner: Bool? { field("isFollowOwner") as? Bool }
        var roomRoleType: Int64? { KakaRemoteClient.userID(field("roomRoleType")) }
        struct RoomSeatListValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            var seatIndex: Int64? { KakaRemoteClient.userID(field("seatIndex")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var seatType: Int64? { KakaRemoteClient.userID(field("seatType")) }
            var isOccupied: Int64? { KakaRemoteClient.userID(field("isOccupied")) }
            var cameraEnabled: Int64? { KakaRemoteClient.userID(field("cameraEnabled")) }
            var microphoneEnabled: Int64? { KakaRemoteClient.userID(field("microphoneEnabled")) }
            var roomRoleType: Int64? { KakaRemoteClient.userID(field("roomRoleType")) }
            var giftValueCount: Decimal? { decimalField("giftValueCount") }
            var headFrame: String? { field("headFrame") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var seatCameraEnabled: Int64? { KakaRemoteClient.userID(field("seatCameraEnabled")) }
            var seatMicrophoneEnabled: Int64? { KakaRemoteClient.userID(field("seatMicrophoneEnabled")) }
            var lockFlag: Int64? { KakaRemoteClient.userID(field("lockFlag")) }
            var roomTempId: Int64? { KakaRemoteClient.userID(field("roomTempId")) }
            var isHostSeat: Int64? { KakaRemoteClient.userID(field("isHostSeat")) }
            var isPlatformAdmin: Int64? { KakaRemoteClient.userID(field("isPlatformAdmin")) }
            var showBubble: Bool? { field("showBubble") as? Bool }
            struct AnchorTaskRewardExtValue: KakaV2Payload {
                let raw: Any
                var vfxUrl: String? { field("vfxUrl") as? String }
                var icon: String? { field("icon") as? String }
                var itemId: Int64? { KakaRemoteClient.userID(field("itemId")) }
                var bgImgId: Int64? { KakaRemoteClient.userID(field("bgImgId")) }
            }
            var anchorTaskRewardExt: AnchorTaskRewardExtValue? { field("anchorTaskRewardExt").map { AnchorTaskRewardExtValue(raw: $0) } }
        }
        var roomSeatList: [RoomSeatListValue]? { (field("roomSeatList") as? [Any])?.map { RoomSeatListValue(raw: $0) } }
        var convention: String? { field("convention") as? String }
        var inviteInterval: Int64? { KakaRemoteClient.userID(field("inviteInterval")) }
        var contributionCostNum: Int64? { KakaRemoteClient.userID(field("contributionCostNum")) }
        var roomMusicSwitc: Int64? { KakaRemoteClient.userID(field("roomMusicSwitc")) }
        var ownerLevel: String? { field("ownerLevel") as? String }
        var roomTempId: Int64? { KakaRemoteClient.userID(field("roomTempId")) }
        var roomType: String? { field("roomType") as? String }
        struct RoomTypeConfigValue: KakaV2Payload {
            let raw: Any
            var code: String? { field("code") as? String }
            var tagImage: String? { field("tagImage") as? String }
            var tagColor: String? { field("tagColor") as? String }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var sortWeight: Int64? { KakaRemoteClient.userID(field("sortWeight")) }
        }
        var roomTypeConfig: RoomTypeConfigValue? { field("roomTypeConfig").map { RoomTypeConfigValue(raw: $0) } }
        var roomAdminCount: Int64? { KakaRemoteClient.userID(field("roomAdminCount")) }
        var onSeatApplySwitch: Bool? { field("onSeatApplySwitch") as? Bool }
        var videoSeatRequiredLevel: Int64? { KakaRemoteClient.userID(field("videoSeatRequiredLevel")) }
        var queueSeatNum: Int64? { KakaRemoteClient.userID(field("queueSeatNum")) }
        var isWithlist: Bool? { field("isWithlist") as? Bool }
        var ownerIsWithlist: Bool? { field("ownerIsWithlist") as? Bool }
        struct UserMedalsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var medalName: String? { field("medalName") as? String }
            var fontColor: String? { field("fontColor") as? String }
            var medalImageUrl: String? { field("medalImageUrl") as? String }
            var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
        }
        var userMedals: [UserMedalsValue]? { (field("userMedals") as? [Any])?.map { UserMedalsValue(raw: $0) } }
        struct OwnerMedalsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var medalName: String? { field("medalName") as? String }
            var fontColor: String? { field("fontColor") as? String }
            var medalImageUrl: String? { field("medalImageUrl") as? String }
            var wearStatus: Int64? { KakaRemoteClient.userID(field("wearStatus")) }
        }
        var ownerMedals: [OwnerMedalsValue]? { (field("ownerMedals") as? [Any])?.map { OwnerMedalsValue(raw: $0) } }
        var isPlatformAdmin: Bool? { field("isPlatformAdmin") as? Bool }
        var bgImgUrl: String? { field("bgImgUrl") as? String }
        var bigImgUrl: String? { field("bigImgUrl") as? String }
        var rewardQuantity: Int64? { KakaRemoteClient.userID(field("rewardQuantity")) }
        struct BannerListValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var picUrl: String? { field("picUrl") as? String }
            var clickType: Int64? { KakaRemoteClient.userID(field("clickType")) }
            var directUrl: String? { field("directUrl") as? String }
            var homeOrder: Int64? { KakaRemoteClient.userID(field("homeOrder")) }
            var partyRoomOrder: Int64? { KakaRemoteClient.userID(field("partyRoomOrder")) }
            var activityFlamePic: String? { field("activityFlamePic") as? String }
            var flameStartTime: String? { field("flameStartTime") as? String }
            var flameEndTime: String? { field("flameEndTime") as? String }
            var bannerStartTime: String? { field("bannerStartTime") as? String }
            var bannerEndTime: String? { field("bannerEndTime") as? String }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
        }
        var bannerList: [BannerListValue]? { (field("bannerList") as? [Any])?.map { BannerListValue(raw: $0) } }
        struct CornerBannerListValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var picUrl: String? { field("picUrl") as? String }
            var clickType: Int64? { KakaRemoteClient.userID(field("clickType")) }
            var directUrl: String? { field("directUrl") as? String }
            var homeOrder: Int64? { KakaRemoteClient.userID(field("homeOrder")) }
            var partyRoomOrder: Int64? { KakaRemoteClient.userID(field("partyRoomOrder")) }
            var activityFlamePic: String? { field("activityFlamePic") as? String }
            var flameStartTime: String? { field("flameStartTime") as? String }
            var flameEndTime: String? { field("flameEndTime") as? String }
            var bannerStartTime: String? { field("bannerStartTime") as? String }
            var bannerEndTime: String? { field("bannerEndTime") as? String }
            var partyRoomId: Int64? { KakaRemoteClient.userID(field("partyRoomId")) }
        }
        var cornerBannerList: [CornerBannerListValue]? { (field("cornerBannerList") as? [Any])?.map { CornerBannerListValue(raw: $0) } }
        var honorDailyTotal: Int64? { KakaRemoteClient.userID(field("honorDailyTotal")) }
        var chatBubble: String? { field("chatBubble") as? String }
        var chatBubbleMirror: String? { field("chatBubbleMirror") as? String }
        var chatBubbleAnchor: String? { field("chatBubbleAnchor") as? String }
        var cardFrameAnchor: String? { field("cardFrameAnchor") as? String }
    }
    func partyRoomEnter(roomId: Int64, password: String? = nil, roomTempId: Int64? = nil, isAnchor: Bool? = nil) async throws -> PartyRoomEnterResult {
        try await execute(.partyRoomEnter(roomId: roomId, password: password, roomTempId: roomTempId, isAnchor: isAnchor))
    }

    func partyRoomExitRoom(roomId: Int64, seatIndex: Int, yxRoomId: String) async throws -> Acknowledgement {
        try await execute(.partyRoomExitRoom(roomId: roomId, seatIndex: seatIndex, yxRoomId: yxRoomId))
    }

    func partyRoomKickOutRoom(roomId: Int64, seatIndex: Int, targetUserId: Int64, yxRoomId: String, banType: Int? = nil) async throws -> Acknowledgement {
        try await execute(.partyRoomKickOutRoom(roomId: roomId, seatIndex: seatIndex, targetUserId: targetUserId, yxRoomId: yxRoomId, banType: banType))
    }

    func partyRoomSetAdmin(roomId: Int64, userId: Int64, operationType: Int) async throws -> Acknowledgement {
        try await execute(.partyRoomSetAdmin(roomId: roomId, userId: userId, operationType: operationType))
    }

    struct PartySeatExchangeSeatResult: KakaV2Payload {
        let raw: Any
        var countdown: Int64? { KakaRemoteClient.userID(field("countdown")) }
        var msg: String? { field("msg") as? String }
        var code: String? { field("code") as? String }
    }
    func partySeatExchangeSeat(roomId: Int64, seatIndex: Int, yxRoomId: String, operatorType: Int, seatType: Int, roomTempId: Int64) async throws -> PartySeatExchangeSeatResult {
        try await execute(.partySeatExchangeSeat(roomId: roomId, seatIndex: seatIndex, yxRoomId: yxRoomId, operatorType: operatorType, seatType: seatType, roomTempId: roomTempId))
    }

    struct PartySeatInviteOnSeatResult: KakaV2Payload {
        let raw: Any
        var success: Bool? { field("success") as? Bool }
    }
    func partySeatInviteOnSeat(roomId: Int64, seatIndex: Int, targetUserId: Int64, operatorType: Int, yxRoomId: String, roomTempId: Int64) async throws -> PartySeatInviteOnSeatResult {
        try await execute(.partySeatInviteOnSeat(roomId: roomId, seatIndex: seatIndex, targetUserId: targetUserId, operatorType: operatorType, yxRoomId: yxRoomId, roomTempId: roomTempId))
    }

    func partySeatRespondInvite(roomId: Int64, yxRoomId: String, seatIndex: Int, inviteId: String, action: Int, roomTempId: Int64? = nil) async throws -> Acknowledgement {
        try await execute(.partySeatRespondInvite(roomId: roomId, yxRoomId: yxRoomId, seatIndex: seatIndex, inviteId: inviteId, action: action, roomTempId: roomTempId))
    }

    func partySeatSetHostSeat(roomId: Int64, seatIndex: Int, yxRoomId: String, roomTempId: Int64? = nil) async throws -> Acknowledgement {
        try await execute(.partySeatSetHostSeat(roomId: roomId, seatIndex: seatIndex, yxRoomId: yxRoomId, roomTempId: roomTempId))
    }

    func partySeatSwitchRoomTemp(roomId: Int64, yxRoomId: String, roomTempId: Int64, oldTempId: Int64? = nil) async throws -> Acknowledgement {
        try await execute(.partySeatSwitchRoomTemp(roomId: roomId, yxRoomId: yxRoomId, roomTempId: roomTempId, oldTempId: oldTempId))
    }

    struct GemExchangeDiamondResult: KakaV2Payload {
        let raw: Any
        var gem: Decimal? { decimalField("gem") }
    }
    func gemExchangeDiamond(gemNum: Decimal) async throws -> GemExchangeDiamondResult {
        try await execute(.gemExchangeDiamond(gemNum: gemNum))
    }

    struct ItemShopPurchaseResult: KakaV2Payload {
        let raw: Any
        var message: String? { field("message") as? String }
        var id: Int64? { KakaRemoteClient.userID(field("id")) }
    }
    func itemShopPurchase(shopConfigId: Int64, skuId: Int64, quantity: Int) async throws -> ItemShopPurchaseResult {
        try await execute(.itemShopPurchase(shopConfigId: shopConfigId, skuId: skuId, quantity: quantity))
    }

    struct PartyBulletSendResult: KakaV2Payload {
        let raw: Any
        var billId: String? { field("billId") as? String }
        var userDiamond: Decimal? { decimalField("userDiamond") }
        var senderAvatar: String? { field("senderAvatar") as? String }
        var region: String? { field("region") as? String }
    }
    func partyBulletSend(roomId: Int64, content: String, bulletScope: Int, originBillId: Int64? = nil, yxRoomId: String, hostUserId: Int64) async throws -> PartyBulletSendResult {
        try await execute(.partyBulletSend(roomId: roomId, content: content, bulletScope: bulletScope, originBillId: originBillId, yxRoomId: yxRoomId, hostUserId: hostUserId))
    }

    struct PartyGiftSendGiftFromBackpackResult: KakaV2Payload {
        let raw: Any
        var remainingQuantity: Int64? { KakaRemoteClient.userID(field("remainingQuantity")) }
    }
    func partyGiftSendGiftFromBackpack(giftId: Int, num: Int, yxAccidList: [String], roomId: Int64) async throws -> PartyGiftSendGiftFromBackpackResult {
        try await execute(.partyGiftSendGiftFromBackpack(giftId: giftId, num: num, yxAccidList: yxAccidList, roomId: roomId))
    }

    struct PartyGiftSendGiftResult: KakaV2Payload {
        let raw: Any
        var userDiamond: Decimal? { decimalField("userDiamond") }
        var luckyGift: Bool? { field("luckyGift") as? Bool }
        var luckyTotalReward: Decimal? { decimalField("luckyTotalReward") }
        var luckyWinCount: Int64? { KakaRemoteClient.userID(field("luckyWinCount")) }
        struct LuckyDrawsValue: KakaV2Payload {
            let raw: Any
            var receiveUserId: Int64? { KakaRemoteClient.userID(field("receiveUserId")) }
            var drawIndex: Int64? { KakaRemoteClient.userID(field("drawIndex")) }
            var multiplier: Decimal? { decimalField("multiplier") }
            var rewardAmount: Int64? { KakaRemoteClient.userID(field("rewardAmount")) }
            var svgaUrl: String? { field("svgaUrl") as? String }
            var noticeMaterialUrl: String? { field("noticeMaterialUrl") as? String }
        }
        var luckyDraws: [LuckyDrawsValue]? { (field("luckyDraws") as? [Any])?.map { LuckyDrawsValue(raw: $0) } }
        var userTier: String? { field("userTier") as? String }
        var templateId: String? { field("templateId") as? String }
        var giftEffectId: String? { field("giftEffectId") as? String }
        var giftEffectType: Int64? { KakaRemoteClient.userID(field("giftEffectType")) }
        var giftProjectileImg: String? { field("giftProjectileImg") as? String }
        var giftHitSvga: String? { field("giftHitSvga") as? String }
        var receiverUserId: Int64? { KakaRemoteClient.userID(field("receiverUserId")) }
        var hitTargetUserId: Int64? { KakaRemoteClient.userID(field("hitTargetUserId")) }
        var hitTargetYxAccid: String? { field("hitTargetYxAccid") as? String }
        var hitTargetNickname: String? { field("hitTargetNickname") as? String }
        var hitTargetAvatar: String? { field("hitTargetAvatar") as? String }
    }
    func partyGiftSendGift(yxAccidList: [String], giftId: Int64, num: Int, scene: String? = nil, roomId: Int64, hitTargetUserId: Int64? = nil, hitTargetYxAccid: String? = nil) async throws -> PartyGiftSendGiftResult {
        try await execute(.partyGiftSendGift(yxAccidList: yxAccidList, giftId: giftId, num: num, scene: scene, roomId: roomId, hitTargetUserId: hitTargetUserId, hitTargetYxAccid: hitTargetYxAccid))
    }

    struct PartyBattleTemplatesResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var name: String? { field("name") as? String }
            var defaultDuration: Int64? { KakaRemoteClient.userID(field("defaultDuration")) }
            var visualTheme: String? { field("visualTheme") as? String }
            var openingLine: String? { field("openingLine") as? String }
            var sort: Int64? { KakaRemoteClient.userID(field("sort")) }
            var selectingDuration: Int64? { KakaRemoteClient.userID(field("selectingDuration")) }
            var cooldownDuration: Int64? { KakaRemoteClient.userID(field("cooldownDuration")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyBattleTemplates() async throws -> PartyBattleTemplatesResult {
        try await execute(.partyBattleTemplates())
    }

    struct PartyBattleSettlementResult: KakaV2Payload {
        let raw: Any
        var pkId: String? { field("pkId") as? String }
        var battleId: Int64? { KakaRemoteClient.userID(field("battleId")) }
        var templateId: Int64? { KakaRemoteClient.userID(field("templateId")) }
        var templateName: String? { field("templateName") as? String }
        var durationSec: Int64? { KakaRemoteClient.userID(field("durationSec")) }
        var endedEarly: Bool? { field("endedEarly") as? Bool }
        var redScore: Int64? { KakaRemoteClient.userID(field("redScore")) }
        var blueScore: Int64? { KakaRemoteClient.userID(field("blueScore")) }
        var redGems: Decimal? { decimalField("redGems") }
        var blueGems: Decimal? { decimalField("blueGems") }
        var winnerTeam: Int64? { KakaRemoteClient.userID(field("winnerTeam")) }
        var redCrownUid: Int64? { KakaRemoteClient.userID(field("redCrownUid")) }
        var blueCrownUid: Int64? { KakaRemoteClient.userID(field("blueCrownUid")) }
        struct RedTop3Value: KakaV2Payload {
            let raw: Any
            var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var diamonds: Int64? { KakaRemoteClient.userID(field("diamonds")) }
            var gems: Decimal? { decimalField("gems") }
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var isCrownHolder: Bool? { field("isCrownHolder") as? Bool }
        }
        var redTop3: [RedTop3Value]? { (field("redTop3") as? [Any])?.map { RedTop3Value(raw: $0) } }
        struct BlueTop3Value: KakaV2Payload {
            let raw: Any
            var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var diamonds: Int64? { KakaRemoteClient.userID(field("diamonds")) }
            var gems: Decimal? { decimalField("gems") }
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var isCrownHolder: Bool? { field("isCrownHolder") as? Bool }
        }
        var blueTop3: [BlueTop3Value]? { (field("blueTop3") as? [Any])?.map { BlueTop3Value(raw: $0) } }
        struct GiftSendMvpValue: KakaV2Payload {
            let raw: Any
            var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var diamonds: Int64? { KakaRemoteClient.userID(field("diamonds")) }
            var gems: Decimal? { decimalField("gems") }
            var team: Int64? { KakaRemoteClient.userID(field("team")) }
        }
        var giftSendMvp: GiftSendMvpValue? { field("giftSendMvp").map { GiftSendMvpValue(raw: $0) } }
        struct GiftReceiveMvpValue: KakaV2Payload {
            let raw: Any
            var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var diamonds: Int64? { KakaRemoteClient.userID(field("diamonds")) }
            var gems: Decimal? { decimalField("gems") }
            var team: Int64? { KakaRemoteClient.userID(field("team")) }
        }
        var giftReceiveMvp: GiftReceiveMvpValue? { field("giftReceiveMvp").map { GiftReceiveMvpValue(raw: $0) } }
        var cooldownLeftSec: Int64? { KakaRemoteClient.userID(field("cooldownLeftSec")) }
    }
    func partyBattleSettlement(pkId: String) async throws -> PartyBattleSettlementResult {
        try await execute(.partyBattleSettlement(pkId: pkId))
    }

    struct PartyBattleApplicationsResult: KakaV2Payload {
        let raw: Any
        var pkId: String? { field("pkId") as? String }
        var battleId: Int64? { KakaRemoteClient.userID(field("battleId")) }
        var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
        var redCount: Int64? { KakaRemoteClient.userID(field("redCount")) }
        var blueCount: Int64? { KakaRemoteClient.userID(field("blueCount")) }
        var status: Int64? { KakaRemoteClient.userID(field("status")) }
        struct ApplicationsValue: KakaV2Payload {
            let raw: Any
            var applyId: Int64? { KakaRemoteClient.userID(field("applyId")) }
            var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var userLevel: Int64? { KakaRemoteClient.userID(field("userLevel")) }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var birthdayMs: Int64? { KakaRemoteClient.userID(field("birthdayMs")) }
            var desiredTeam: Int64? { KakaRemoteClient.userID(field("desiredTeam")) }
            var desiredMicId: Int64? { KakaRemoteClient.userID(field("desiredMicId")) }
            var applyPhase: Int64? { KakaRemoteClient.userID(field("applyPhase")) }
            var createTimeMs: Int64? { KakaRemoteClient.userID(field("createTimeMs")) }
        }
        var applications: [ApplicationsValue]? { (field("applications") as? [Any])?.map { ApplicationsValue(raw: $0) } }
    }
    func partyBattleApplications(roomId: Int64) async throws -> PartyBattleApplicationsResult {
        try await execute(.partyBattleApplications(roomId: roomId))
    }

    struct PartyBattleStateResult: KakaV2Payload {
        let raw: Any
        var pkId: String? { field("pkId") as? String }
        var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
        var appId: String? { field("appId") as? String }
        var templateId: Int64? { KakaRemoteClient.userID(field("templateId")) }
        var templateName: String? { field("templateName") as? String }
        var status: Int64? { KakaRemoteClient.userID(field("status")) }
        var durationSec: Int64? { KakaRemoteClient.userID(field("durationSec")) }
        var selectingDurationSec: Int64? { KakaRemoteClient.userID(field("selectingDurationSec")) }
        var redScore: Int64? { KakaRemoteClient.userID(field("redScore")) }
        var blueScore: Int64? { KakaRemoteClient.userID(field("blueScore")) }
        var redGems: Decimal? { decimalField("redGems") }
        var blueGems: Decimal? { decimalField("blueGems") }
        var winnerTeam: Int64? { KakaRemoteClient.userID(field("winnerTeam")) }
        var leftSec: Int64? { KakaRemoteClient.userID(field("leftSec")) }
        var phaseEndAtMs: Int64? { KakaRemoteClient.userID(field("phaseEndAtMs")) }
        var cooldownLeftSec: Int64? { KakaRemoteClient.userID(field("cooldownLeftSec")) }
        struct RedTeamValue: KakaV2Payload {
            let raw: Any
            var count: Int64? { KakaRemoteClient.userID(field("count")) }
            struct MembersValue: KakaV2Payload {
                let raw: Any
                var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
                var avatar: String? { field("avatar") as? String }
                var nickname: String? { field("nickname") as? String }
                var micId: Int64? { KakaRemoteClient.userID(field("micId")) }
                var micType: Int64? { KakaRemoteClient.userID(field("micType")) }
                var personalScore: Int64? { KakaRemoteClient.userID(field("personalScore")) }
                var personalGems: Decimal? { decimalField("personalGems") }
                var isHost: Bool? { field("isHost") as? Bool }
                var isAdmin: Bool? { field("isAdmin") as? Bool }
                var isCrownHolder: Bool? { field("isCrownHolder") as? Bool }
            }
            var members: [MembersValue]? { (field("members") as? [Any])?.map { MembersValue(raw: $0) } }
        }
        var redTeam: RedTeamValue? { field("redTeam").map { RedTeamValue(raw: $0) } }
        struct BlueTeamValue: KakaV2Payload {
            let raw: Any
            var count: Int64? { KakaRemoteClient.userID(field("count")) }
            struct MembersValue: KakaV2Payload {
                let raw: Any
                var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
                var avatar: String? { field("avatar") as? String }
                var nickname: String? { field("nickname") as? String }
                var micId: Int64? { KakaRemoteClient.userID(field("micId")) }
                var micType: Int64? { KakaRemoteClient.userID(field("micType")) }
                var personalScore: Int64? { KakaRemoteClient.userID(field("personalScore")) }
                var personalGems: Decimal? { decimalField("personalGems") }
                var isHost: Bool? { field("isHost") as? Bool }
                var isAdmin: Bool? { field("isAdmin") as? Bool }
                var isCrownHolder: Bool? { field("isCrownHolder") as? Bool }
            }
            var members: [MembersValue]? { (field("members") as? [Any])?.map { MembersValue(raw: $0) } }
        }
        var blueTeam: BlueTeamValue? { field("blueTeam").map { BlueTeamValue(raw: $0) } }
        struct NeutralValue: KakaV2Payload {
            let raw: Any
            var count: Int64? { KakaRemoteClient.userID(field("count")) }
            struct MembersValue: KakaV2Payload {
                let raw: Any
                var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
                var avatar: String? { field("avatar") as? String }
                var nickname: String? { field("nickname") as? String }
                var micId: Int64? { KakaRemoteClient.userID(field("micId")) }
                var micType: Int64? { KakaRemoteClient.userID(field("micType")) }
                var personalScore: Int64? { KakaRemoteClient.userID(field("personalScore")) }
                var personalGems: Decimal? { decimalField("personalGems") }
                var isHost: Bool? { field("isHost") as? Bool }
                var isAdmin: Bool? { field("isAdmin") as? Bool }
                var isCrownHolder: Bool? { field("isCrownHolder") as? Bool }
            }
            var members: [MembersValue]? { (field("members") as? [Any])?.map { MembersValue(raw: $0) } }
        }
        var neutral: NeutralValue? { field("neutral").map { NeutralValue(raw: $0) } }
        struct RedTopValue: KakaV2Payload {
            let raw: Any
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var senderUid: Int64? { KakaRemoteClient.userID(field("senderUid")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var diamonds: Int64? { KakaRemoteClient.userID(field("diamonds")) }
        }
        var redTop: [RedTopValue]? { (field("redTop") as? [Any])?.map { RedTopValue(raw: $0) } }
        struct BlueTopValue: KakaV2Payload {
            let raw: Any
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var senderUid: Int64? { KakaRemoteClient.userID(field("senderUid")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var diamonds: Int64? { KakaRemoteClient.userID(field("diamonds")) }
        }
        var blueTop: [BlueTopValue]? { (field("blueTop") as? [Any])?.map { BlueTopValue(raw: $0) } }
        var redCrownUid: Int64? { KakaRemoteClient.userID(field("redCrownUid")) }
        var blueCrownUid: Int64? { KakaRemoteClient.userID(field("blueCrownUid")) }
        var hostUid: Int64? { KakaRemoteClient.userID(field("hostUid")) }
        var hostRole: Int64? { KakaRemoteClient.userID(field("hostRole")) }
        var currentUserTeam: Int64? { KakaRemoteClient.userID(field("currentUserTeam")) }
    }
    func partyBattleState(roomId: Int64) async throws -> PartyBattleStateResult {
        try await execute(.partyBattleState(roomId: roomId))
    }

    struct PartyBattleStartResult: KakaV2Payload {
        let raw: Any
        var pkId: String? { field("pkId") as? String }
        var battleId: Int64? { KakaRemoteClient.userID(field("battleId")) }
        var selectingDurationSec: Int64? { KakaRemoteClient.userID(field("selectingDurationSec")) }
        var durationSec: Int64? { KakaRemoteClient.userID(field("durationSec")) }
        var templateId: Int64? { KakaRemoteClient.userID(field("templateId")) }
        var templateName: String? { field("templateName") as? String }
    }
    func partyBattleStart(roomId: Int64, templateId: Int64, durationSec: Int, hostInitialTeam: Int? = nil) async throws -> PartyBattleStartResult {
        try await execute(.partyBattleStart(roomId: roomId, templateId: templateId, durationSec: durationSec, hostInitialTeam: hostInitialTeam))
    }

    func partyBattleStartNow(pkId: String) async throws -> Acknowledgement {
        try await execute(.partyBattleStartNow(pkId: pkId))
    }

    struct PartyBattleForceEndResult: KakaV2Payload {
        let raw: Any
        var pkId: String? { field("pkId") as? String }
        var winnerTeam: Int64? { KakaRemoteClient.userID(field("winnerTeam")) }
        var redScore: Int64? { KakaRemoteClient.userID(field("redScore")) }
        var blueScore: Int64? { KakaRemoteClient.userID(field("blueScore")) }
        var leadingDelta: Int64? { KakaRemoteClient.userID(field("leadingDelta")) }
        var durationSec: Int64? { KakaRemoteClient.userID(field("durationSec")) }
        var templateName: String? { field("templateName") as? String }
        struct GiftMvpValue: KakaV2Payload {
            let raw: Any
            var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var team: Int64? { KakaRemoteClient.userID(field("team")) }
            var total: Int64? { KakaRemoteClient.userID(field("total")) }
            var count: Int64? { KakaRemoteClient.userID(field("count")) }
            var isHost: Bool? { field("isHost") as? Bool }
            var isAdmin: Bool? { field("isAdmin") as? Bool }
        }
        var giftMvp: GiftMvpValue? { field("giftMvp").map { GiftMvpValue(raw: $0) } }
        struct ReceiveMvpValue: KakaV2Payload {
            let raw: Any
            var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
            var avatar: String? { field("avatar") as? String }
            var nickname: String? { field("nickname") as? String }
            var team: Int64? { KakaRemoteClient.userID(field("team")) }
            var total: Int64? { KakaRemoteClient.userID(field("total")) }
            var count: Int64? { KakaRemoteClient.userID(field("count")) }
            var isHost: Bool? { field("isHost") as? Bool }
            var isAdmin: Bool? { field("isAdmin") as? Bool }
        }
        var receiveMvp: ReceiveMvpValue? { field("receiveMvp").map { ReceiveMvpValue(raw: $0) } }
    }
    func partyBattleForceEnd(pkId: String) async throws -> PartyBattleForceEndResult {
        try await execute(.partyBattleForceEnd(pkId: pkId))
    }

    func partyBattleApproveApply(pkId: String, applyId: Int64, approve: Bool) async throws -> Acknowledgement {
        try await execute(.partyBattleApproveApply(pkId: pkId, applyId: applyId, approve: approve))
    }

    struct PartyProgramListResult: KakaV2Payload {
        let raw: Any
        var roomId: String? { field("roomId") as? String }
        var enabled: Bool? { field("enabled") as? Bool }
        var featureAvailable: Bool? { field("featureAvailable") as? Bool }
        var canManage: Bool? { field("canManage") as? Bool }
        var creationVersion: String? { field("creationVersion") as? String }
        var revision: String? { field("revision") as? String }
        var lastSeenCreationVersion: String? { field("lastSeenCreationVersion") as? String }
        var hasUnread: Bool? { field("hasUnread") as? Bool }
        var maxCount: Int64? { KakaRemoteClient.userID(field("maxCount")) }
        var sponsorGiftMode: String? { field("sponsorGiftMode") as? String }
        var sponsorGiftIds: [String]? { field("sponsorGiftIds") as? [String] }
        struct ProgramsValue: KakaV2Payload {
            let raw: Any
            var programId: String? { field("programId") as? String }
            var programName: String? { field("programName") as? String }
            var performerId: String? { field("performerId") as? String }
            var performerName: String? { field("performerName") as? String }
            var performerAvatar: String? { field("performerAvatar") as? String }
            var performerAccid: String? { field("performerAccid") as? String }
            var performerAvailable: Bool? { field("performerAvailable") as? Bool }
            var createdAt: String? { field("createdAt") as? String }
            var editVersion: String? { field("editVersion") as? String }
            var revision: String? { field("revision") as? String }
            var wantCount: String? { field("wantCount") as? String }
            var sponsorDiamonds: String? { field("sponsorDiamonds") as? String }
            var hasWanted: Bool? { field("hasWanted") as? Bool }
            var canWant: Bool? { field("canWant") as? Bool }
            var canSponsor: Bool? { field("canSponsor") as? Bool }
        }
        var programs: [ProgramsValue]? { (field("programs") as? [Any])?.map { ProgramsValue(raw: $0) } }
    }
    func partyProgramList(roomId: Int64, mode: String? = nil) async throws -> PartyProgramListResult {
        try await execute(.partyProgramList(roomId: roomId, mode: mode))
    }

    struct PartyProgramPerformersResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: String? { field("userId") as? String }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var seatIndex: Int64? { KakaRemoteClient.userID(field("seatIndex")) }
            var seatType: Int64? { KakaRemoteClient.userID(field("seatType")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func partyProgramPerformers(roomId: Int64) async throws -> PartyProgramPerformersResult {
        try await execute(.partyProgramPerformers(roomId: roomId))
    }

    struct PartyProgramCreateResult: KakaV2Payload {
        let raw: Any
        var roomId: String? { field("roomId") as? String }
        var enabled: Bool? { field("enabled") as? Bool }
        var featureAvailable: Bool? { field("featureAvailable") as? Bool }
        var canManage: Bool? { field("canManage") as? Bool }
        var creationVersion: String? { field("creationVersion") as? String }
        var revision: String? { field("revision") as? String }
        var lastSeenCreationVersion: String? { field("lastSeenCreationVersion") as? String }
        var hasUnread: Bool? { field("hasUnread") as? Bool }
        var maxCount: Int64? { KakaRemoteClient.userID(field("maxCount")) }
        var sponsorGiftMode: String? { field("sponsorGiftMode") as? String }
        var sponsorGiftIds: [String]? { field("sponsorGiftIds") as? [String] }
        struct ProgramsValue: KakaV2Payload {
            let raw: Any
            var programId: String? { field("programId") as? String }
            var programName: String? { field("programName") as? String }
            var performerId: String? { field("performerId") as? String }
            var performerName: String? { field("performerName") as? String }
            var performerAvatar: String? { field("performerAvatar") as? String }
            var performerAccid: String? { field("performerAccid") as? String }
            var performerAvailable: Bool? { field("performerAvailable") as? Bool }
            var createdAt: String? { field("createdAt") as? String }
            var editVersion: String? { field("editVersion") as? String }
            var revision: String? { field("revision") as? String }
            var wantCount: String? { field("wantCount") as? String }
            var sponsorDiamonds: String? { field("sponsorDiamonds") as? String }
            var hasWanted: Bool? { field("hasWanted") as? Bool }
            var canWant: Bool? { field("canWant") as? Bool }
            var canSponsor: Bool? { field("canSponsor") as? Bool }
        }
        var programs: [ProgramsValue]? { (field("programs") as? [Any])?.map { ProgramsValue(raw: $0) } }
    }
    func partyProgramCreate(roomId: Int64, programName: String, performerId: Int64, requestId: String, mode: String? = nil) async throws -> PartyProgramCreateResult {
        try await execute(.partyProgramCreate(roomId: roomId, programName: programName, performerId: performerId, requestId: requestId, mode: mode))
    }

    struct PartyProgramUpdateResult: KakaV2Payload {
        let raw: Any
        var roomId: String? { field("roomId") as? String }
        var enabled: Bool? { field("enabled") as? Bool }
        var featureAvailable: Bool? { field("featureAvailable") as? Bool }
        var canManage: Bool? { field("canManage") as? Bool }
        var creationVersion: String? { field("creationVersion") as? String }
        var revision: String? { field("revision") as? String }
        var lastSeenCreationVersion: String? { field("lastSeenCreationVersion") as? String }
        var hasUnread: Bool? { field("hasUnread") as? Bool }
        var maxCount: Int64? { KakaRemoteClient.userID(field("maxCount")) }
        var sponsorGiftMode: String? { field("sponsorGiftMode") as? String }
        var sponsorGiftIds: [String]? { field("sponsorGiftIds") as? [String] }
        struct ProgramsValue: KakaV2Payload {
            let raw: Any
            var programId: String? { field("programId") as? String }
            var programName: String? { field("programName") as? String }
            var performerId: String? { field("performerId") as? String }
            var performerName: String? { field("performerName") as? String }
            var performerAvatar: String? { field("performerAvatar") as? String }
            var performerAccid: String? { field("performerAccid") as? String }
            var performerAvailable: Bool? { field("performerAvailable") as? Bool }
            var createdAt: String? { field("createdAt") as? String }
            var editVersion: String? { field("editVersion") as? String }
            var revision: String? { field("revision") as? String }
            var wantCount: String? { field("wantCount") as? String }
            var sponsorDiamonds: String? { field("sponsorDiamonds") as? String }
            var hasWanted: Bool? { field("hasWanted") as? Bool }
            var canWant: Bool? { field("canWant") as? Bool }
            var canSponsor: Bool? { field("canSponsor") as? Bool }
        }
        var programs: [ProgramsValue]? { (field("programs") as? [Any])?.map { ProgramsValue(raw: $0) } }
    }
    func partyProgramUpdate(roomId: Int64, programId: Int64, programName: String, performerId: Int64, expectedEditVersion: Int64, mode: String? = nil) async throws -> PartyProgramUpdateResult {
        try await execute(.partyProgramUpdate(roomId: roomId, programId: programId, programName: programName, performerId: performerId, expectedEditVersion: expectedEditVersion, mode: mode))
    }

    struct PartyProgramDeleteResult: KakaV2Payload {
        let raw: Any
        var roomId: String? { field("roomId") as? String }
        var enabled: Bool? { field("enabled") as? Bool }
        var featureAvailable: Bool? { field("featureAvailable") as? Bool }
        var canManage: Bool? { field("canManage") as? Bool }
        var creationVersion: String? { field("creationVersion") as? String }
        var revision: String? { field("revision") as? String }
        var lastSeenCreationVersion: String? { field("lastSeenCreationVersion") as? String }
        var hasUnread: Bool? { field("hasUnread") as? Bool }
        var maxCount: Int64? { KakaRemoteClient.userID(field("maxCount")) }
        var sponsorGiftMode: String? { field("sponsorGiftMode") as? String }
        var sponsorGiftIds: [String]? { field("sponsorGiftIds") as? [String] }
        struct ProgramsValue: KakaV2Payload {
            let raw: Any
            var programId: String? { field("programId") as? String }
            var programName: String? { field("programName") as? String }
            var performerId: String? { field("performerId") as? String }
            var performerName: String? { field("performerName") as? String }
            var performerAvatar: String? { field("performerAvatar") as? String }
            var performerAccid: String? { field("performerAccid") as? String }
            var performerAvailable: Bool? { field("performerAvailable") as? Bool }
            var createdAt: String? { field("createdAt") as? String }
            var editVersion: String? { field("editVersion") as? String }
            var revision: String? { field("revision") as? String }
            var wantCount: String? { field("wantCount") as? String }
            var sponsorDiamonds: String? { field("sponsorDiamonds") as? String }
            var hasWanted: Bool? { field("hasWanted") as? Bool }
            var canWant: Bool? { field("canWant") as? Bool }
            var canSponsor: Bool? { field("canSponsor") as? Bool }
        }
        var programs: [ProgramsValue]? { (field("programs") as? [Any])?.map { ProgramsValue(raw: $0) } }
    }
    func partyProgramDelete(roomId: Int64, programId: Int64, expectedEditVersion: Int64? = nil, mode: String? = nil) async throws -> PartyProgramDeleteResult {
        try await execute(.partyProgramDelete(roomId: roomId, programId: programId, expectedEditVersion: expectedEditVersion, mode: mode))
    }

    struct PartyProgramSetEnabledResult: KakaV2Payload {
        let raw: Any
        var roomId: String? { field("roomId") as? String }
        var enabled: Bool? { field("enabled") as? Bool }
        var featureAvailable: Bool? { field("featureAvailable") as? Bool }
        var canManage: Bool? { field("canManage") as? Bool }
        var creationVersion: String? { field("creationVersion") as? String }
        var revision: String? { field("revision") as? String }
        var lastSeenCreationVersion: String? { field("lastSeenCreationVersion") as? String }
        var hasUnread: Bool? { field("hasUnread") as? Bool }
        var maxCount: Int64? { KakaRemoteClient.userID(field("maxCount")) }
        var sponsorGiftMode: String? { field("sponsorGiftMode") as? String }
        var sponsorGiftIds: [String]? { field("sponsorGiftIds") as? [String] }
        struct ProgramsValue: KakaV2Payload {
            let raw: Any
            var programId: String? { field("programId") as? String }
            var programName: String? { field("programName") as? String }
            var performerId: String? { field("performerId") as? String }
            var performerName: String? { field("performerName") as? String }
            var performerAvatar: String? { field("performerAvatar") as? String }
            var performerAccid: String? { field("performerAccid") as? String }
            var performerAvailable: Bool? { field("performerAvailable") as? Bool }
            var createdAt: String? { field("createdAt") as? String }
            var editVersion: String? { field("editVersion") as? String }
            var revision: String? { field("revision") as? String }
            var wantCount: String? { field("wantCount") as? String }
            var sponsorDiamonds: String? { field("sponsorDiamonds") as? String }
            var hasWanted: Bool? { field("hasWanted") as? Bool }
            var canWant: Bool? { field("canWant") as? Bool }
            var canSponsor: Bool? { field("canSponsor") as? Bool }
        }
        var programs: [ProgramsValue]? { (field("programs") as? [Any])?.map { ProgramsValue(raw: $0) } }
    }
    func partyProgramSetEnabled(roomId: Int64, enabled: Bool, expectedRoomRevision: Int64? = nil, mode: String? = nil) async throws -> PartyProgramSetEnabledResult {
        try await execute(.partyProgramSetEnabled(roomId: roomId, enabled: enabled, expectedRoomRevision: expectedRoomRevision, mode: mode))
    }

    struct PartyProgramWantResult: KakaV2Payload {
        let raw: Any
        var roomId: String? { field("roomId") as? String }
        var enabled: Bool? { field("enabled") as? Bool }
        var featureAvailable: Bool? { field("featureAvailable") as? Bool }
        var canManage: Bool? { field("canManage") as? Bool }
        var creationVersion: String? { field("creationVersion") as? String }
        var revision: String? { field("revision") as? String }
        var lastSeenCreationVersion: String? { field("lastSeenCreationVersion") as? String }
        var hasUnread: Bool? { field("hasUnread") as? Bool }
        var maxCount: Int64? { KakaRemoteClient.userID(field("maxCount")) }
        var sponsorGiftMode: String? { field("sponsorGiftMode") as? String }
        var sponsorGiftIds: [String]? { field("sponsorGiftIds") as? [String] }
        struct ProgramsValue: KakaV2Payload {
            let raw: Any
            var programId: String? { field("programId") as? String }
            var programName: String? { field("programName") as? String }
            var performerId: String? { field("performerId") as? String }
            var performerName: String? { field("performerName") as? String }
            var performerAvatar: String? { field("performerAvatar") as? String }
            var performerAccid: String? { field("performerAccid") as? String }
            var performerAvailable: Bool? { field("performerAvailable") as? Bool }
            var createdAt: String? { field("createdAt") as? String }
            var editVersion: String? { field("editVersion") as? String }
            var revision: String? { field("revision") as? String }
            var wantCount: String? { field("wantCount") as? String }
            var sponsorDiamonds: String? { field("sponsorDiamonds") as? String }
            var hasWanted: Bool? { field("hasWanted") as? Bool }
            var canWant: Bool? { field("canWant") as? Bool }
            var canSponsor: Bool? { field("canSponsor") as? Bool }
        }
        var programs: [ProgramsValue]? { (field("programs") as? [Any])?.map { ProgramsValue(raw: $0) } }
    }
    func partyProgramWant(roomId: Int64, programId: Int64, mode: String? = nil) async throws -> PartyProgramWantResult {
        try await execute(.partyProgramWant(roomId: roomId, programId: programId, mode: mode))
    }

    struct PartyProgramReadResult: KakaV2Payload {
        let raw: Any
        var roomId: String? { field("roomId") as? String }
        var enabled: Bool? { field("enabled") as? Bool }
        var featureAvailable: Bool? { field("featureAvailable") as? Bool }
        var canManage: Bool? { field("canManage") as? Bool }
        var creationVersion: String? { field("creationVersion") as? String }
        var revision: String? { field("revision") as? String }
        var lastSeenCreationVersion: String? { field("lastSeenCreationVersion") as? String }
        var hasUnread: Bool? { field("hasUnread") as? Bool }
        var maxCount: Int64? { KakaRemoteClient.userID(field("maxCount")) }
        var sponsorGiftMode: String? { field("sponsorGiftMode") as? String }
        var sponsorGiftIds: [String]? { field("sponsorGiftIds") as? [String] }
        struct ProgramsValue: KakaV2Payload {
            let raw: Any
            var programId: String? { field("programId") as? String }
            var programName: String? { field("programName") as? String }
            var performerId: String? { field("performerId") as? String }
            var performerName: String? { field("performerName") as? String }
            var performerAvatar: String? { field("performerAvatar") as? String }
            var performerAccid: String? { field("performerAccid") as? String }
            var performerAvailable: Bool? { field("performerAvailable") as? Bool }
            var createdAt: String? { field("createdAt") as? String }
            var editVersion: String? { field("editVersion") as? String }
            var revision: String? { field("revision") as? String }
            var wantCount: String? { field("wantCount") as? String }
            var sponsorDiamonds: String? { field("sponsorDiamonds") as? String }
            var hasWanted: Bool? { field("hasWanted") as? Bool }
            var canWant: Bool? { field("canWant") as? Bool }
            var canSponsor: Bool? { field("canSponsor") as? Bool }
        }
        var programs: [ProgramsValue]? { (field("programs") as? [Any])?.map { ProgramsValue(raw: $0) } }
    }
    func partyProgramRead(roomId: Int64, seenCreationVersion: Int64, mode: String? = nil) async throws -> PartyProgramReadResult {
        try await execute(.partyProgramRead(roomId: roomId, seenCreationVersion: seenCreationVersion, mode: mode))
    }

    struct PartyProgramSponsorStatusResult: KakaV2Payload {
        let raw: Any
        var status: String? { field("status") as? String }
        var sendGiftNo: String? { field("sendGiftNo") as? String }
        var chargedDiamonds: String? { field("chargedDiamonds") as? String }
        var isSponsor: Bool? { field("isSponsor") as? Bool }
    }
    func partyProgramSponsorStatus(roomId: Int64, requestId: String) async throws -> PartyProgramSponsorStatusResult {
        try await execute(.partyProgramSponsorStatus(roomId: roomId, requestId: requestId))
    }

    struct PayRechargeListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var batchNo: String? { field("batchNo") as? String }
            var diamondNum: Int64? { KakaRemoteClient.userID(field("diamondNum")) }
            var giveDiamondNum: Int64? { KakaRemoteClient.userID(field("giveDiamondNum")) }
            var firstChargeGive: Int64? { KakaRemoteClient.userID(field("firstChargeGive")) }
            var bought: Bool? { field("bought") as? Bool }
            var recommend: Bool? { field("recommend") as? Bool }
            var price: Decimal? { decimalField("price") }
            var convertPrice: Decimal? { decimalField("convertPrice") }
            var currencySymbol: String? { field("currencySymbol") as? String }
            struct ChannelsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var payMethodType: String? { field("payMethodType") as? String }
                var displayName: String? { field("displayName") as? String }
                var icon: String? { field("icon") as? String }
                var channelType: String? { field("channelType") as? String }
                var recent: Bool? { field("recent") as? Bool }
                var firstRecommend: Bool? { field("firstRecommend") as? Bool }
                var giftRatio: Decimal? { decimalField("giftRatio") }
                var showType: Int64? { KakaRemoteClient.userID(field("showType")) }
            }
            var channels: [ChannelsValue]? { (field("channels") as? [Any])?.map { ChannelsValue(raw: $0) } }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
        var currencySymbol: String? { field("currencySymbol") as? String }
    }
    func payRechargeList() async throws -> PayRechargeListResult {
        try await execute(.payRechargeList())
    }

    struct PayCreateOrderResult: KakaV2Payload {
        let raw: Any
        var orderCode: String? { field("orderCode") as? String }
        var payUrl: String? { field("payUrl") as? String }
        var diamondNum: Int64? { KakaRemoteClient.userID(field("diamondNum")) }
        var channelType: String? { field("channelType") as? String }
    }
    func payCreateOrder(vipFlag: Int, skuInfoId: Int64, productId: String, paymentMethodType: String, showType: Int? = nil) async throws -> PayCreateOrderResult {
        try await execute(.payCreateOrder(vipFlag: vipFlag, skuInfoId: skuInfoId, productId: productId, paymentMethodType: paymentMethodType, showType: showType))
    }

    struct PayOrderStatusResult: KakaV2Payload {
        let raw: Any
        var state: Int64? { KakaRemoteClient.userID(field("state")) }
    }
    func payOrderStatus(orderCode: String) async throws -> PayOrderStatusResult {
        try await execute(.payOrderStatus(orderCode: orderCode))
    }

    struct PayVerifyIosPurchaseResult: KakaV2Payload {
        let raw: Any
        var success: Bool? { field("success") as? Bool }
    }
    func payVerifyIosPurchase(transactionId: String, payload: String, callbackResult: String) async throws -> PayVerifyIosPurchaseResult {
        try await execute(.payVerifyIosPurchase(transactionId: transactionId, payload: payload, callbackResult: callbackResult))
    }

    struct PayCommonRechargeResult: KakaV2Payload {
        let raw: Any
        var matched: Bool? { field("matched") as? Bool }
        struct SkuValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var batchNo: String? { field("batchNo") as? String }
            var diamondNum: Int64? { KakaRemoteClient.userID(field("diamondNum")) }
            var giveDiamondNum: Int64? { KakaRemoteClient.userID(field("giveDiamondNum")) }
            var firstChargeGive: Int64? { KakaRemoteClient.userID(field("firstChargeGive")) }
            var bought: Bool? { field("bought") as? Bool }
            var recommend: Bool? { field("recommend") as? Bool }
            var price: Decimal? { decimalField("price") }
            var convertPrice: Decimal? { decimalField("convertPrice") }
            var currencySymbol: String? { field("currencySymbol") as? String }
            var channels: [Any]? { field("channels") as? [Any] }
        }
        var sku: SkuValue? { field("sku").map { SkuValue(raw: $0) } }
        var displayPrice: Decimal? { decimalField("displayPrice") }
        var currencySymbol: String? { field("currencySymbol") as? String }
    }
    func payCommonRecharge() async throws -> PayCommonRechargeResult {
        try await execute(.payCommonRecharge())
    }

    struct PayPartyRoomRechargeResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var batchNo: String? { field("batchNo") as? String }
            var diamondNum: Int64? { KakaRemoteClient.userID(field("diamondNum")) }
            var giveDiamondNum: Int64? { KakaRemoteClient.userID(field("giveDiamondNum")) }
            var firstChargeGive: Int64? { KakaRemoteClient.userID(field("firstChargeGive")) }
            var bought: Bool? { field("bought") as? Bool }
            var recommend: Bool? { field("recommend") as? Bool }
            var price: Decimal? { decimalField("price") }
            var convertPrice: Decimal? { decimalField("convertPrice") }
            var currencySymbol: String? { field("currencySymbol") as? String }
            struct ChannelsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var payMethodType: String? { field("payMethodType") as? String }
                var displayName: String? { field("displayName") as? String }
                var icon: String? { field("icon") as? String }
                var channelType: String? { field("channelType") as? String }
                var recent: Bool? { field("recent") as? Bool }
                var firstRecommend: Bool? { field("firstRecommend") as? Bool }
                var giftRatio: Decimal? { decimalField("giftRatio") }
                var showType: Int64? { KakaRemoteClient.userID(field("showType")) }
            }
            var channels: [ChannelsValue]? { (field("channels") as? [Any])?.map { ChannelsValue(raw: $0) } }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
        var currencySymbol: String? { field("currencySymbol") as? String }
    }
    func payPartyRoomRecharge(roomTempLevel: String? = nil) async throws -> PayPartyRoomRechargeResult {
        try await execute(.payPartyRoomRecharge(roomTempLevel: roomTempLevel))
    }

    struct RechargeIncentiveInfoResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var recordId: Int64? { KakaRemoteClient.userID(field("recordId")) }
            var rewardDiamondNum: Int64? { KakaRemoteClient.userID(field("rewardDiamondNum")) }
            var rewardStatus: Int64? { KakaRemoteClient.userID(field("rewardStatus")) }
            var claimableTime: Int64? { KakaRemoteClient.userID(field("claimableTime")) }
            var expireTime: Int64? { KakaRemoteClient.userID(field("expireTime")) }
            var remainingMillis: Int64? { KakaRemoteClient.userID(field("remainingMillis")) }
            var rechargeTime: Int64? { KakaRemoteClient.userID(field("rechargeTime")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func rechargeIncentiveInfo() async throws -> RechargeIncentiveInfoResult {
        try await execute(.rechargeIncentiveInfo())
    }

    func rechargeIncentiveClaim(recordId: Int64) async throws -> Acknowledgement {
        try await execute(.rechargeIncentiveClaim(recordId: recordId))
    }

    struct FirstPackGetEntryInfoResult: KakaV2Payload {
        let raw: Any
        var enabled: Bool? { field("enabled") as? Bool }
        var show: Bool? { field("show") as? Bool }
        var serverTimeMs: Int64? { KakaRemoteClient.userID(field("serverTimeMs")) }
        var bought: Bool? { field("bought") as? Bool }
        var boughtPackConfigId: Int64? { KakaRemoteClient.userID(field("boughtPackConfigId")) }
        var boughtPrice: Decimal? { decimalField("boughtPrice") }
        var entryCloseMs: Int64? { KakaRemoteClient.userID(field("entryCloseMs")) }
        var windowExpireMs: Int64? { KakaRemoteClient.userID(field("windowExpireMs")) }
        var activityEndMs: Int64? { KakaRemoteClient.userID(field("activityEndMs")) }
        struct TiersValue: KakaV2Payload {
            let raw: Any
            var total: Int64? { KakaRemoteClient.userID(field("total")) }
            struct RowsValue: KakaV2Payload {
                let raw: Any
                var packConfigId: Int64? { KakaRemoteClient.userID(field("packConfigId")) }
                var price: Decimal? { decimalField("price") }
                var packKind: Int64? { KakaRemoteClient.userID(field("packKind")) }
                var claimHours: Int64? { KakaRemoteClient.userID(field("claimHours")) }
                var tierStatus: Int64? { KakaRemoteClient.userID(field("tierStatus")) }
                struct AwardsValue: KakaV2Payload {
                    let raw: Any
                    var total: Int64? { KakaRemoteClient.userID(field("total")) }
                    struct RowsValue: KakaV2Payload {
                        let raw: Any
                        var rewardDay: Int64? { KakaRemoteClient.userID(field("rewardDay")) }
                        var awardType: Int64? { KakaRemoteClient.userID(field("awardType")) }
                        var awardId: Int64? { KakaRemoteClient.userID(field("awardId")) }
                        var awardName: String? { field("awardName") as? String }
                        var icon: String? { field("icon") as? String }
                        var awardNum: Decimal? { decimalField("awardNum") }
                        var itemValue: Decimal? { decimalField("itemValue") }
                        var validPeriod: Int64? { KakaRemoteClient.userID(field("validPeriod")) }
                        var claimStatus: Int64? { KakaRemoteClient.userID(field("claimStatus")) }
                        var claimable: Bool? { field("claimable") as? Bool }
                        var claimOpenMs: Int64? { KakaRemoteClient.userID(field("claimOpenMs")) }
                        var claimCloseMs: Int64? { KakaRemoteClient.userID(field("claimCloseMs")) }
                    }
                    var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
                }
                var awards: AwardsValue? { field("awards").map { AwardsValue(raw: $0) } }
                var templateId: Int64? { KakaRemoteClient.userID(field("templateId")) }
                var productId: String? { field("productId") as? String }
                var skuId: Int64? { KakaRemoteClient.userID(field("skuId")) }
                struct SkuInfoListValue: KakaV2Payload {
                    let raw: Any
                    var total: Int64? { KakaRemoteClient.userID(field("total")) }
                    struct RowsValue: KakaV2Payload {
                        let raw: Any
                        var id: Int64? { KakaRemoteClient.userID(field("id")) }
                        var payMethodType: String? { field("payMethodType") as? String }
                        var payTypeId: Int64? { KakaRemoteClient.userID(field("payTypeId")) }
                        var recommedFlag: Int64? { KakaRemoteClient.userID(field("recommedFlag")) }
                        var skuPayTypeSort: Int64? { KakaRemoteClient.userID(field("skuPayTypeSort")) }
                        var icon: String? { field("icon") as? String }
                        var payConfigItemId: Int64? { KakaRemoteClient.userID(field("payConfigItemId")) }
                        var payConfigId: Int64? { KakaRemoteClient.userID(field("payConfigId")) }
                        var skuId: Int64? { KakaRemoteClient.userID(field("skuId")) }
                        var channelType: String? { field("channelType") as? String }
                        var recentFlag: Int64? { KakaRemoteClient.userID(field("recentFlag")) }
                        var showType: Int64? { KakaRemoteClient.userID(field("showType")) }
                        var firstRecommendFlag: Int64? { KakaRemoteClient.userID(field("firstRecommendFlag")) }
                        var displayName: String? { field("displayName") as? String }
                        var displayIconUrl: String? { field("displayIconUrl") as? String }
                    }
                    var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
                }
                var skuInfoList: SkuInfoListValue? { field("skuInfoList").map { SkuInfoListValue(raw: $0) } }
                var diamondNum: Int64? { KakaRemoteClient.userID(field("diamondNum")) }
                var convertPrice: Decimal? { decimalField("convertPrice") }
                var displayPrice: Decimal? { decimalField("displayPrice") }
                var currencySymbol: String? { field("currencySymbol") as? String }
            }
            var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
        }
        var tiers: TiersValue? { field("tiers").map { TiersValue(raw: $0) } }
    }
    func firstPackGetEntryInfo(source: String? = nil) async throws -> FirstPackGetEntryInfoResult {
        try await execute(.firstPackGetEntryInfo(source: source))
    }

    struct FirstPackClaimResult: KakaV2Payload {
        let raw: Any
        var success: Bool? { field("success") as? Bool }
        var code: String? { field("code") as? String }
        var serverTimeMs: Int64? { KakaRemoteClient.userID(field("serverTimeMs")) }
    }
    func firstPackClaim(rewardDay: Int, source: String? = nil) async throws -> FirstPackClaimResult {
        try await execute(.firstPackClaim(rewardDay: rewardDay, source: source))
    }

    struct RebateHasUnclaimedResult: KakaV2Payload {
        let raw: Any
        var riskBlocked: Bool? { field("riskBlocked") as? Bool }
        var hasUnclaimed: Bool? { field("hasUnclaimed") as? Bool }
        var unclaimedAmount: Int64? { KakaRemoteClient.userID(field("unclaimedAmount")) }
        var hasPurchased: Bool? { field("hasPurchased") as? Bool }
        var countdownSeconds: Int64? { KakaRemoteClient.userID(field("countdownSeconds")) }
        var tomorrowTotal: Int64? { KakaRemoteClient.userID(field("tomorrowTotal")) }
    }
    func rebateHasUnclaimed() async throws -> RebateHasUnclaimedResult {
        try await execute(.rebateHasUnclaimed())
    }

    struct RebateInvestPlansResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var planId: Int64? { KakaRemoteClient.userID(field("planId")) }
            var configId: Int64? { KakaRemoteClient.userID(field("configId")) }
            var name: String? { field("name") as? String }
            var price: Decimal? { decimalField("price") }
            var diamondNum: Int64? { KakaRemoteClient.userID(field("diamondNum")) }
            var rebateTotal: Int64? { KakaRemoteClient.userID(field("rebateTotal")) }
            var rebateDays: Int64? { KakaRemoteClient.userID(field("rebateDays")) }
            var dailyAmount: Int64? { KakaRemoteClient.userID(field("dailyAmount")) }
            var firstChargeExtra: Int64? { KakaRemoteClient.userID(field("firstChargeExtra")) }
            var totalDiamonds: Int64? { KakaRemoteClient.userID(field("totalDiamonds")) }
            var bonusPercent: Int64? { KakaRemoteClient.userID(field("bonusPercent")) }
            struct SkuInfoListValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var payMethodType: String? { field("payMethodType") as? String }
                var payTypeId: Int64? { KakaRemoteClient.userID(field("payTypeId")) }
                var recommedFlag: Int64? { KakaRemoteClient.userID(field("recommedFlag")) }
                var skuPayTypeSort: Int64? { KakaRemoteClient.userID(field("skuPayTypeSort")) }
                var icon: String? { field("icon") as? String }
                var payMethodGiftRatio: Decimal? { decimalField("payMethodGiftRatio") }
                var payConfigItemId: Int64? { KakaRemoteClient.userID(field("payConfigItemId")) }
                var payConfigId: Int64? { KakaRemoteClient.userID(field("payConfigId")) }
                var skuId: Int64? { KakaRemoteClient.userID(field("skuId")) }
                var channelType: String? { field("channelType") as? String }
                var recentFlag: Int64? { KakaRemoteClient.userID(field("recentFlag")) }
                var showType: Int64? { KakaRemoteClient.userID(field("showType")) }
                var firstRecommendFlag: Int64? { KakaRemoteClient.userID(field("firstRecommendFlag")) }
                var displayName: String? { field("displayName") as? String }
                var displayIconUrl: String? { field("displayIconUrl") as? String }
            }
            var skuInfoList: [SkuInfoListValue]? { (field("skuInfoList") as? [Any])?.map { SkuInfoListValue(raw: $0) } }
            var batchNo: String? { field("batchNo") as? String }
            var payTemplateId: Int64? { KakaRemoteClient.userID(field("payTemplateId")) }
            var convertPrice: Decimal? { decimalField("convertPrice") }
            var purchased: Bool? { field("purchased") as? Bool }
            var todayClaimable: Int64? { KakaRemoteClient.userID(field("todayClaimable")) }
            var remainingClaimable: Int64? { KakaRemoteClient.userID(field("remainingClaimable")) }
            var remainingDays: Int64? { KakaRemoteClient.userID(field("remainingDays")) }
            var claimedTotal: Int64? { KakaRemoteClient.userID(field("claimedTotal")) }
            var countdownSeconds: Int64? { KakaRemoteClient.userID(field("countdownSeconds")) }
            var claimedDays: Int64? { KakaRemoteClient.userID(field("claimedDays")) }
            var totalDays: Int64? { KakaRemoteClient.userID(field("totalDays")) }
            var elapsedDays: Int64? { KakaRemoteClient.userID(field("elapsedDays")) }
            struct CalendarDaysValue: KakaV2Payload {
                let raw: Any
                var date: String? { field("date") as? String }
                var amount: Int64? { KakaRemoteClient.userID(field("amount")) }
                var status: String? { field("status") as? String }
            }
            var calendarDays: [CalendarDaysValue]? { (field("calendarDays") as? [Any])?.map { CalendarDaysValue(raw: $0) } }
            var missedCount: Int64? { KakaRemoteClient.userID(field("missedCount")) }
            var missedDays: Int64? { KakaRemoteClient.userID(field("missedDays")) }
            var missedAmount: Int64? { KakaRemoteClient.userID(field("missedAmount")) }
            var startDate: String? { field("startDate") as? String }
            var endDate: String? { field("endDate") as? String }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var orderCode: String? { field("orderCode") as? String }
            var canClaimToday: Bool? { field("canClaimToday") as? Bool }
            struct ClaimsValue: KakaV2Payload {
                let raw: Any
                var date: Any? { field("date") }
                var amount: Int64? { KakaRemoteClient.userID(field("amount")) }
                var status: Int64? { KakaRemoteClient.userID(field("status")) }
            }
            var claims: [ClaimsValue]? { (field("claims") as? [Any])?.map { ClaimsValue(raw: $0) } }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
        var currencySymbol: String? { field("currencySymbol") as? String }
    }
    func rebateInvestPlans(searchValue: String? = nil) async throws -> RebateInvestPlansResult {
        try await execute(.rebateInvestPlans(searchValue: searchValue))
    }

    struct RebateClaimResult: KakaV2Payload {
        let raw: Any
        var claimedAmount: Int64? { KakaRemoteClient.userID(field("claimedAmount")) }
        var claimedCount: Int64? { KakaRemoteClient.userID(field("claimedCount")) }
    }
    func rebateClaim() async throws -> RebateClaimResult {
        try await execute(.rebateClaim())
    }

    struct RebateRebateHistoryResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var planId: Int64? { KakaRemoteClient.userID(field("planId")) }
            var configId: Int64? { KakaRemoteClient.userID(field("configId")) }
            var name: String? { field("name") as? String }
            var price: Decimal? { decimalField("price") }
            var diamondNum: Int64? { KakaRemoteClient.userID(field("diamondNum")) }
            var rebateTotal: Int64? { KakaRemoteClient.userID(field("rebateTotal")) }
            var rebateDays: Int64? { KakaRemoteClient.userID(field("rebateDays")) }
            var dailyAmount: Int64? { KakaRemoteClient.userID(field("dailyAmount")) }
            var firstChargeExtra: Int64? { KakaRemoteClient.userID(field("firstChargeExtra")) }
            var totalDiamonds: Int64? { KakaRemoteClient.userID(field("totalDiamonds")) }
            var bonusPercent: Int64? { KakaRemoteClient.userID(field("bonusPercent")) }
            struct SkuInfoListValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var payMethodType: String? { field("payMethodType") as? String }
                var payTypeId: Int64? { KakaRemoteClient.userID(field("payTypeId")) }
                var recommedFlag: Int64? { KakaRemoteClient.userID(field("recommedFlag")) }
                var skuPayTypeSort: Int64? { KakaRemoteClient.userID(field("skuPayTypeSort")) }
                var icon: String? { field("icon") as? String }
                var payMethodGiftRatio: Decimal? { decimalField("payMethodGiftRatio") }
                var payConfigItemId: Int64? { KakaRemoteClient.userID(field("payConfigItemId")) }
                var payConfigId: Int64? { KakaRemoteClient.userID(field("payConfigId")) }
                var skuId: Int64? { KakaRemoteClient.userID(field("skuId")) }
                var channelType: String? { field("channelType") as? String }
                var recentFlag: Int64? { KakaRemoteClient.userID(field("recentFlag")) }
                var showType: Int64? { KakaRemoteClient.userID(field("showType")) }
                var firstRecommendFlag: Int64? { KakaRemoteClient.userID(field("firstRecommendFlag")) }
                var displayName: String? { field("displayName") as? String }
                var displayIconUrl: String? { field("displayIconUrl") as? String }
            }
            var skuInfoList: [SkuInfoListValue]? { (field("skuInfoList") as? [Any])?.map { SkuInfoListValue(raw: $0) } }
            var batchNo: String? { field("batchNo") as? String }
            var payTemplateId: Int64? { KakaRemoteClient.userID(field("payTemplateId")) }
            var convertPrice: Decimal? { decimalField("convertPrice") }
            var purchased: Bool? { field("purchased") as? Bool }
            var todayClaimable: Int64? { KakaRemoteClient.userID(field("todayClaimable")) }
            var remainingClaimable: Int64? { KakaRemoteClient.userID(field("remainingClaimable")) }
            var remainingDays: Int64? { KakaRemoteClient.userID(field("remainingDays")) }
            var claimedTotal: Int64? { KakaRemoteClient.userID(field("claimedTotal")) }
            var countdownSeconds: Int64? { KakaRemoteClient.userID(field("countdownSeconds")) }
            var claimedDays: Int64? { KakaRemoteClient.userID(field("claimedDays")) }
            var totalDays: Int64? { KakaRemoteClient.userID(field("totalDays")) }
            var elapsedDays: Int64? { KakaRemoteClient.userID(field("elapsedDays")) }
            struct CalendarDaysValue: KakaV2Payload {
                let raw: Any
                var date: String? { field("date") as? String }
                var amount: Int64? { KakaRemoteClient.userID(field("amount")) }
                var status: String? { field("status") as? String }
            }
            var calendarDays: [CalendarDaysValue]? { (field("calendarDays") as? [Any])?.map { CalendarDaysValue(raw: $0) } }
            var missedCount: Int64? { KakaRemoteClient.userID(field("missedCount")) }
            var missedDays: Int64? { KakaRemoteClient.userID(field("missedDays")) }
            var missedAmount: Int64? { KakaRemoteClient.userID(field("missedAmount")) }
            var startDate: String? { field("startDate") as? String }
            var endDate: String? { field("endDate") as? String }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var orderCode: String? { field("orderCode") as? String }
            var canClaimToday: Bool? { field("canClaimToday") as? Bool }
            struct ClaimsValue: KakaV2Payload {
                let raw: Any
                var date: Any? { field("date") }
                var amount: Int64? { KakaRemoteClient.userID(field("amount")) }
                var status: Int64? { KakaRemoteClient.userID(field("status")) }
            }
            var claims: [ClaimsValue]? { (field("claims") as? [Any])?.map { ClaimsValue(raw: $0) } }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
        var currencySymbol: String? { field("currencySymbol") as? String }
    }
    func rebateRebateHistory() async throws -> RebateRebateHistoryResult {
        try await execute(.rebateRebateHistory())
    }

    struct RebateTodayResult: KakaV2Payload {
        let raw: Any
        var todayClaimable: Int64? { KakaRemoteClient.userID(field("todayClaimable")) }
        var countdownSeconds: Int64? { KakaRemoteClient.userID(field("countdownSeconds")) }
        var remainingClaimable: Int64? { KakaRemoteClient.userID(field("remainingClaimable")) }
        var claimedTotal: Int64? { KakaRemoteClient.userID(field("claimedTotal")) }
        struct CalendarDaysValue: KakaV2Payload {
            let raw: Any
            var date: String? { field("date") as? String }
            var amount: Int64? { KakaRemoteClient.userID(field("amount")) }
            var status: String? { field("status") as? String }
        }
        var calendarDays: [CalendarDaysValue]? { (field("calendarDays") as? [Any])?.map { CalendarDaysValue(raw: $0) } }
    }
    func rebateToday() async throws -> RebateTodayResult {
        try await execute(.rebateToday())
    }

    struct RebatePlansResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var planId: Int64? { KakaRemoteClient.userID(field("planId")) }
            var configId: Int64? { KakaRemoteClient.userID(field("configId")) }
            var name: String? { field("name") as? String }
            var price: Decimal? { decimalField("price") }
            var diamondNum: Int64? { KakaRemoteClient.userID(field("diamondNum")) }
            var rebateTotal: Int64? { KakaRemoteClient.userID(field("rebateTotal")) }
            var rebateDays: Int64? { KakaRemoteClient.userID(field("rebateDays")) }
            var dailyAmount: Int64? { KakaRemoteClient.userID(field("dailyAmount")) }
            var firstChargeExtra: Int64? { KakaRemoteClient.userID(field("firstChargeExtra")) }
            var totalDiamonds: Int64? { KakaRemoteClient.userID(field("totalDiamonds")) }
            var bonusPercent: Int64? { KakaRemoteClient.userID(field("bonusPercent")) }
            struct SkuInfoListValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var payMethodType: String? { field("payMethodType") as? String }
                var payTypeId: Int64? { KakaRemoteClient.userID(field("payTypeId")) }
                var recommedFlag: Int64? { KakaRemoteClient.userID(field("recommedFlag")) }
                var skuPayTypeSort: Int64? { KakaRemoteClient.userID(field("skuPayTypeSort")) }
                var icon: String? { field("icon") as? String }
                var payMethodGiftRatio: Decimal? { decimalField("payMethodGiftRatio") }
                var payConfigItemId: Int64? { KakaRemoteClient.userID(field("payConfigItemId")) }
                var payConfigId: Int64? { KakaRemoteClient.userID(field("payConfigId")) }
                var skuId: Int64? { KakaRemoteClient.userID(field("skuId")) }
                var channelType: String? { field("channelType") as? String }
                var recentFlag: Int64? { KakaRemoteClient.userID(field("recentFlag")) }
                var showType: Int64? { KakaRemoteClient.userID(field("showType")) }
                var firstRecommendFlag: Int64? { KakaRemoteClient.userID(field("firstRecommendFlag")) }
                var displayName: String? { field("displayName") as? String }
                var displayIconUrl: String? { field("displayIconUrl") as? String }
            }
            var skuInfoList: [SkuInfoListValue]? { (field("skuInfoList") as? [Any])?.map { SkuInfoListValue(raw: $0) } }
            var batchNo: String? { field("batchNo") as? String }
            var payTemplateId: Int64? { KakaRemoteClient.userID(field("payTemplateId")) }
            var convertPrice: Decimal? { decimalField("convertPrice") }
            var purchased: Bool? { field("purchased") as? Bool }
            var todayClaimable: Int64? { KakaRemoteClient.userID(field("todayClaimable")) }
            var remainingClaimable: Int64? { KakaRemoteClient.userID(field("remainingClaimable")) }
            var remainingDays: Int64? { KakaRemoteClient.userID(field("remainingDays")) }
            var claimedTotal: Int64? { KakaRemoteClient.userID(field("claimedTotal")) }
            var countdownSeconds: Int64? { KakaRemoteClient.userID(field("countdownSeconds")) }
            var claimedDays: Int64? { KakaRemoteClient.userID(field("claimedDays")) }
            var totalDays: Int64? { KakaRemoteClient.userID(field("totalDays")) }
            var elapsedDays: Int64? { KakaRemoteClient.userID(field("elapsedDays")) }
            struct CalendarDaysValue: KakaV2Payload {
                let raw: Any
                var date: String? { field("date") as? String }
                var amount: Int64? { KakaRemoteClient.userID(field("amount")) }
                var status: String? { field("status") as? String }
            }
            var calendarDays: [CalendarDaysValue]? { (field("calendarDays") as? [Any])?.map { CalendarDaysValue(raw: $0) } }
            var missedCount: Int64? { KakaRemoteClient.userID(field("missedCount")) }
            var missedDays: Int64? { KakaRemoteClient.userID(field("missedDays")) }
            var missedAmount: Int64? { KakaRemoteClient.userID(field("missedAmount")) }
            var startDate: String? { field("startDate") as? String }
            var endDate: String? { field("endDate") as? String }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var orderCode: String? { field("orderCode") as? String }
            var canClaimToday: Bool? { field("canClaimToday") as? Bool }
            struct ClaimsValue: KakaV2Payload {
                let raw: Any
                var date: Any? { field("date") }
                var amount: Int64? { KakaRemoteClient.userID(field("amount")) }
                var status: Int64? { KakaRemoteClient.userID(field("status")) }
            }
            var claims: [ClaimsValue]? { (field("claims") as? [Any])?.map { ClaimsValue(raw: $0) } }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
        var currencySymbol: String? { field("currencySymbol") as? String }
    }
    func rebatePlans() async throws -> RebatePlansResult {
        try await execute(.rebatePlans())
    }

    struct RebateHistoryResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var planId: Int64? { KakaRemoteClient.userID(field("planId")) }
            var claimDate: Any? { field("claimDate") }
            var amount: Int64? { KakaRemoteClient.userID(field("amount")) }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var claimTime: Any? { field("claimTime") }
            var createTime: Any? { field("createTime") }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func rebateHistory(page: Int? = nil, size: Int? = nil) async throws -> RebateHistoryResult {
        try await execute(.rebateHistory(page: page, size: size))
    }

    struct RocketStateResult: KakaV2Payload {
        let raw: Any
        var active: Bool? { field("active") as? Bool }
        var sid: String? { field("sid") as? String }
        var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
        var roomType: String? { field("roomType") as? String }
        var anchorId: Int64? { KakaRemoteClient.userID(field("anchorId")) }
        var level: Int64? { KakaRemoteClient.userID(field("level")) }
        var totalEnergy: Int64? { KakaRemoteClient.userID(field("totalEnergy")) }
        var countdownLeft: Int64? { KakaRemoteClient.userID(field("countdownLeft")) }
        struct TopValue: KakaV2Payload {
            let raw: Any
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var headFrame: String? { field("headFrame") as? String }
            var energy: Int64? { KakaRemoteClient.userID(field("energy")) }
            var purpleDiamond: Int64? { KakaRemoteClient.userID(field("purpleDiamond")) }
        }
        var top: [TopValue]? { (field("top") as? [Any])?.map { TopValue(raw: $0) } }
        var selfFv: Int64? { KakaRemoteClient.userID(field("selfFv")) }
        var selfDiamond: Int64? { KakaRemoteClient.userID(field("selfDiamond")) }
        var ownerPreviewImageUrl: String? { field("ownerPreviewImageUrl") as? String }
        var claimWindowSec: Int64? { KakaRemoteClient.userID(field("claimWindowSec")) }
        var diamondToFvRatio: Int64? { KakaRemoteClient.userID(field("diamondToFvRatio")) }
        var maxedOut: Bool? { field("maxedOut") as? Bool }
        struct LevelsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var lvNo: Int64? { KakaRemoteClient.userID(field("lvNo")) }
            var lvName: String? { field("lvName") as? String }
            var rocketImageUrl: String? { field("rocketImageUrl") as? String }
            var widgetIconUrl: String? { field("widgetIconUrl") as? String }
            var effectAnimUrl: String? { field("effectAnimUrl") as? String }
            var effectFloatscreenUrl: String? { field("effectFloatscreenUrl") as? String }
            var effectSoundUrl: String? { field("effectSoundUrl") as? String }
            var broadcastText: String? { field("broadcastText") as? String }
            var fvThreshold: Int64? { KakaRemoteClient.userID(field("fvThreshold")) }
            var poolDiamondTotal: Int64? { KakaRemoteClient.userID(field("poolDiamondTotal")) }
            var poolItemTotal: Int64? { KakaRemoteClient.userID(field("poolItemTotal")) }
            struct RoomUsersRewardsValue: KakaV2Payload {
                let raw: Any
                var itemType: Int64? { KakaRemoteClient.userID(field("itemType")) }
                var itemId: String? { field("itemId") as? String }
                var itemNameEn: String? { field("itemNameEn") as? String }
                var itemQuantity: Int64? { KakaRemoteClient.userID(field("itemQuantity")) }
                var valueTier: Int64? { KakaRemoteClient.userID(field("valueTier")) }
                var iconUrl: String? { field("iconUrl") as? String }
                var diamondPrice: Int64? { KakaRemoteClient.userID(field("diamondPrice")) }
                var durationHours: Int64? { KakaRemoteClient.userID(field("durationHours")) }
            }
            var roomUsersRewards: [RoomUsersRewardsValue]? { (field("roomUsersRewards") as? [Any])?.map { RoomUsersRewardsValue(raw: $0) } }
            struct Top1RewardsValue: KakaV2Payload {
                let raw: Any
                var itemType: Int64? { KakaRemoteClient.userID(field("itemType")) }
                var itemId: String? { field("itemId") as? String }
                var itemNameEn: String? { field("itemNameEn") as? String }
                var itemQuantity: Int64? { KakaRemoteClient.userID(field("itemQuantity")) }
                var valueTier: Int64? { KakaRemoteClient.userID(field("valueTier")) }
                var iconUrl: String? { field("iconUrl") as? String }
                var diamondPrice: Int64? { KakaRemoteClient.userID(field("diamondPrice")) }
                var durationHours: Int64? { KakaRemoteClient.userID(field("durationHours")) }
            }
            var top1Rewards: [Top1RewardsValue]? { (field("top1Rewards") as? [Any])?.map { Top1RewardsValue(raw: $0) } }
        }
        var levels: [LevelsValue]? { (field("levels") as? [Any])?.map { LevelsValue(raw: $0) } }
        struct LaunchedLevelsValue: KakaV2Payload {
            let raw: Any
            var lvNo: Int64? { KakaRemoteClient.userID(field("lvNo")) }
            var periodNo: String? { field("periodNo") as? String }
            var poolAmount: Int64? { KakaRemoteClient.userID(field("poolAmount")) }
            struct Top3Value: KakaV2Payload {
                let raw: Any
                var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
                var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                var nickname: String? { field("nickname") as? String }
                var avatar: String? { field("avatar") as? String }
                var headFrame: String? { field("headFrame") as? String }
                var energy: Int64? { KakaRemoteClient.userID(field("energy")) }
                var purpleDiamond: Int64? { KakaRemoteClient.userID(field("purpleDiamond")) }
            }
            var top3: [Top3Value]? { (field("top3") as? [Any])?.map { Top3Value(raw: $0) } }
        }
        var launchedLevels: [LaunchedLevelsValue]? { (field("launchedLevels") as? [Any])?.map { LaunchedLevelsValue(raw: $0) } }
    }
    func rocketState(roomId: Int64, roomType: String? = nil) async throws -> RocketStateResult {
        try await execute(.rocketState(roomId: roomId, roomType: roomType))
    }

    struct RocketGiftPanelResult: KakaV2Payload {
        let raw: Any
        var playOn: Bool? { field("playOn") as? Bool }
        var rocketGiftIds: [Any]? { field("rocketGiftIds") as? [Any] }
        var diamondToFvRatio: Int64? { KakaRemoteClient.userID(field("diamondToFvRatio")) }
    }
    func rocketGiftPanel(roomType: String? = nil, roomId: Int64? = nil) async throws -> RocketGiftPanelResult {
        try await execute(.rocketGiftPanel(roomType: roomType, roomId: roomId))
    }

    struct RocketClaimListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var roomType: String? { field("roomType") as? String }
            var periodNo: String? { field("periodNo") as? String }
            var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var curLevel: Int64? { KakaRemoteClient.userID(field("curLevel")) }
            var recipientGroup: Int64? { KakaRemoteClient.userID(field("recipientGroup")) }
            var showTime: Int64? { KakaRemoteClient.userID(field("showTime")) }
            var expireTime: Int64? { KakaRemoteClient.userID(field("expireTime")) }
            var diamondAmount: Int64? { KakaRemoteClient.userID(field("diamondAmount")) }
            var itemId: String? { field("itemId") as? String }
            var itemType: Int64? { KakaRemoteClient.userID(field("itemType")) }
            var itemNameEn: String? { field("itemNameEn") as? String }
            var itemIconUrl: String? { field("itemIconUrl") as? String }
            var validHours: Int64? { KakaRemoteClient.userID(field("validHours")) }
            var itemQuantity: Int64? { KakaRemoteClient.userID(field("itemQuantity")) }
            var claimStatus: Int64? { KakaRemoteClient.userID(field("claimStatus")) }
            var selfFv: Int64? { KakaRemoteClient.userID(field("selfFv")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func rocketClaimList(roomId: Int64, roomType: String? = nil) async throws -> RocketClaimListResult {
        try await execute(.rocketClaimList(roomId: roomId, roomType: roomType))
    }

    struct RocketClaimEligibilityResult: KakaV2Payload {
        let raw: Any
        var periodNo: String? { field("periodNo") as? String }
        var eligible: Bool? { field("eligible") as? Bool }
        struct Top3Value: KakaV2Payload {
            let raw: Any
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var headFrame: String? { field("headFrame") as? String }
            var energy: Int64? { KakaRemoteClient.userID(field("energy")) }
            var purpleDiamond: Int64? { KakaRemoteClient.userID(field("purpleDiamond")) }
        }
        var top3: [Top3Value]? { (field("top3") as? [Any])?.map { Top3Value(raw: $0) } }
    }
    func rocketClaimEligibility(roomId: Int64, periodNo: String? = nil, roomType: String? = nil) async throws -> RocketClaimEligibilityResult {
        try await execute(.rocketClaimEligibility(roomId: roomId, periodNo: periodNo, roomType: roomType))
    }

    struct RocketClaimResult: KakaV2Payload {
        let raw: Any
        var claimId: Int64? { KakaRemoteClient.userID(field("claimId")) }
        var diamond: Int64? { KakaRemoteClient.userID(field("diamond")) }
        var itemId: String? { field("itemId") as? String }
        var itemType: Int64? { KakaRemoteClient.userID(field("itemType")) }
        var itemQuantity: Int64? { KakaRemoteClient.userID(field("itemQuantity")) }
        var group: Int64? { KakaRemoteClient.userID(field("group")) }
        var itemNameEn: String? { field("itemNameEn") as? String }
        var itemIconUrl: String? { field("itemIconUrl") as? String }
        var iconUrl: String? { field("iconUrl") as? String }
        struct Top3Value: KakaV2Payload {
            let raw: Any
            var rank: Int64? { KakaRemoteClient.userID(field("rank")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
            var headFrame: String? { field("headFrame") as? String }
            var energy: Int64? { KakaRemoteClient.userID(field("energy")) }
            var purpleDiamond: Int64? { KakaRemoteClient.userID(field("purpleDiamond")) }
        }
        var top3: [Top3Value]? { (field("top3") as? [Any])?.map { Top3Value(raw: $0) } }
    }
    func rocketClaim(claimId: Int64) async throws -> RocketClaimResult {
        try await execute(.rocketClaim(claimId: claimId))
    }

    struct TaskMarqueeResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var taskType: Int64? { KakaRemoteClient.userID(field("taskType")) }
            var reward: Decimal? { decimalField("reward") }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var createTime: Int64? { KakaRemoteClient.userID(field("createTime")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func taskMarquee() async throws -> TaskMarqueeResult {
        try await execute(.taskMarquee())
    }

    func taskReportPublicChat(content: String) async throws -> Acknowledgement {
        try await execute(.taskReportPublicChat(content: content))
    }

    func taskReportPartyPublicChat(content: String) async throws -> Acknowledgement {
        try await execute(.taskReportPartyPublicChat(content: content))
    }

    struct TaskSupportPoolLiveRoomResult: KakaV2Payload {
        let raw: Any
        var anchorId: Int64? { KakaRemoteClient.userID(field("anchorId")) }
        var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
        var agoraChannelId: String? { field("agoraChannelId") as? String }
        var backgroundImgUrl: String? { field("backgroundImgUrl") as? String }
        var fromSupportPool: Bool? { field("fromSupportPool") as? Bool }
        var nickname: String? { field("nickname") as? String }
        var icon: String? { field("icon") as? String }
    }
    func taskSupportPoolLiveRoom() async throws -> TaskSupportPoolLiveRoomResult {
        try await execute(.taskSupportPoolLiveRoom())
    }

    struct TaskPartyRoomResult: KakaV2Payload {
        let raw: Any
        var roomId: Int64? { KakaRemoteClient.userID(field("roomId")) }
    }
    func taskPartyRoom() async throws -> TaskPartyRoomResult {
        try await execute(.taskPartyRoom())
    }

    struct PopupMergeAllPopupV2Result: KakaV2Payload {
        let raw: Any
        struct ActivityPopupsValue: KakaV2Payload {
            let raw: Any
            var isNewUser: Bool? { field("isNewUser") as? Bool }
            var countDown: String? { field("countDown") as? String }
            struct ActivityListValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var activityName: String? { field("activityName") as? String }
                var popupOrder: Int64? { KakaRemoteClient.userID(field("popupOrder")) }
                var startTime: String? { field("startTime") as? String }
                var endTime: String? { field("endTime") as? String }
                var activityLink: String? { field("activityLink") as? String }
                var targetType: Int64? { KakaRemoteClient.userID(field("targetType")) }
                var isNewUser: Int64? { KakaRemoteClient.userID(field("isNewUser")) }
                var minUserLevel: Int64? { KakaRemoteClient.userID(field("minUserLevel")) }
                var maxUserLevel: Int64? { KakaRemoteClient.userID(field("maxUserLevel")) }
                var popupFrequency: Int64? { KakaRemoteClient.userID(field("popupFrequency")) }
                var popupStyle: String? { field("popupStyle") as? String }
                var displayPlatform: String? { field("displayPlatform") as? String }
                var isEnable: Int64? { KakaRemoteClient.userID(field("isEnable")) }
                var createTime: Int64? { KakaRemoteClient.userID(field("createTime")) }
                var updateTime: Int64? { KakaRemoteClient.userID(field("updateTime")) }
                var popupType: Int64? { KakaRemoteClient.userID(field("popupType")) }
            }
            var activityList: [ActivityListValue]? { (field("activityList") as? [Any])?.map { ActivityListValue(raw: $0) } }
        }
        var activityPopups: ActivityPopupsValue? { field("activityPopups").map { ActivityPopupsValue(raw: $0) } }
    }
    func popupMergeAllPopupV2() async throws -> PopupMergeAllPopupV2Result {
        try await execute(.popupMergeAllPopupV2())
    }

    struct UserInfoResult: KakaV2Payload {
        let raw: Any
        var nickname: String? { field("nickname") as? String }
        var gem: Decimal? { decimalField("gem") }
        var icon: String? { field("icon") as? String }
        var signature: String? { field("signature") as? String }
        var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
        var birthday: String? { field("birthday") as? String }
        var userLevel: String? { field("userLevel") as? String }
        var realUserLevel: Int64? { KakaRemoteClient.userID(field("realUserLevel")) }
        var levelIcon: String? { field("levelIcon") as? String }
        var vip: Int64? { KakaRemoteClient.userID(field("vip")) }
        var vipExpireMs: Int64? { KakaRemoteClient.userID(field("vipExpireMs")) }
        var friendNum: Int64? { KakaRemoteClient.userID(field("friendNum")) }
        var fansNum: Int64? { KakaRemoteClient.userID(field("fansNum")) }
        var upsNum: Int64? { KakaRemoteClient.userID(field("upsNum")) }
        var diamondNum: Int64? { KakaRemoteClient.userID(field("diamondNum")) }
        var countryId: String? { field("countryId") as? String }
        var isNewUser: Bool? { field("isNewUser") as? Bool }
    }
    func userInfo() async throws -> UserInfoResult {
        try await execute(.userInfo())
    }

    func userUpdate(countryId: String? = nil, nickname: String? = nil, signature: String? = nil, gender: Int? = nil, birthday: String? = nil, icon: String? = nil) async throws -> Acknowledgement {
        try await execute(.userUpdate(countryId: countryId, nickname: nickname, signature: signature, gender: gender, birthday: birthday, icon: icon))
    }

    struct UserOssParamResult: KakaV2Payload {
        let raw: Any
        var accessid: String? { field("accessid") as? String }
        var policy: String? { field("policy") as? String }
        var signature: String? { field("signature") as? String }
        var host: String? { field("host") as? String }
        var expire: String? { field("expire") as? String }
        var cdnUrl: String? { field("cdnUrl") as? String }
    }
    func userOssParam() async throws -> UserOssParamResult {
        try await execute(.userOssParam())
    }

    struct UserRelationsResult: KakaV2Payload {
        let raw: Any
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var yxAccid: String? { field("yxAccid") as? String }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var countryId: String? { field("countryId") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var vip: Int64? { KakaRemoteClient.userID(field("vip")) }
            var followed: Bool? { field("followed") as? Bool }
            var live: Bool? { field("live") as? Bool }
            var online: Bool? { field("online") as? Bool }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func userRelations(currentPage: Int? = nil, pageSize: Int? = nil, type: Int) async throws -> UserRelationsResult {
        try await execute(.userRelations(currentPage: currentPage, pageSize: pageSize, type: type))
    }

    func userFollowUser(followUserId: Int64, followType: Int) async throws -> Acknowledgement {
        try await execute(.userFollowUser(followUserId: followUserId, followType: followType))
    }

    struct UserFollowAnchorsOnlineResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var countryId: String? { field("countryId") as? String }
            var groupStatus: Int64? { KakaRemoteClient.userID(field("groupStatus")) }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func userFollowAnchorsOnline() async throws -> UserFollowAnchorsOnlineResult {
        try await execute(.userFollowAnchorsOnline())
    }

    struct UserCustomerServiceResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var imId: String? { field("imId") as? String }
            var state: Int64? { KakaRemoteClient.userID(field("state")) }
            var nickname: String? { field("nickname") as? String }
            var avatar: String? { field("avatar") as? String }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func userCustomerService() async throws -> UserCustomerServiceResult {
        try await execute(.userCustomerService())
    }

    struct UserCustomerProblemsResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var problemTitle: String? { field("problemTitle") as? String }
            var problemName: String? { field("problemName") as? String }
            var problemReply: String? { field("problemReply") as? String }
            var operation: String? { field("operation") as? String }
            var operationContent: String? { field("operationContent") as? String }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func userCustomerProblems() async throws -> UserCustomerProblemsResult {
        try await execute(.userCustomerProblems())
    }

    struct UserLevelInfoResult: KakaV2Payload {
        let raw: Any
        var level: Int64? { KakaRemoteClient.userID(field("level")) }
        var levelName: String? { field("levelName") as? String }
        var levelIcon: String? { field("levelIcon") as? String }
        var growth: Int64? { KakaRemoteClient.userID(field("growth")) }
        var curStart: Int64? { KakaRemoteClient.userID(field("curStart")) }
        var curEnd: Int64? { KakaRemoteClient.userID(field("curEnd")) }
        var nextLevel: Int64? { KakaRemoteClient.userID(field("nextLevel")) }
        var nextStart: Int64? { KakaRemoteClient.userID(field("nextStart")) }
        var toNext: Int64? { KakaRemoteClient.userID(field("toNext")) }
        var isMax: Bool? { field("isMax") as? Bool }
        struct LadderValue: KakaV2Payload {
            let raw: Any
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var name: String? { field("name") as? String }
            var icon: String? { field("icon") as? String }
            var startGrowth: Int64? { KakaRemoteClient.userID(field("startGrowth")) }
            var endGrowth: Int64? { KakaRemoteClient.userID(field("endGrowth")) }
            var reached: Bool? { field("reached") as? Bool }
            var current: Bool? { field("current") as? Bool }
        }
        var ladder: [LadderValue]? { (field("ladder") as? [Any])?.map { LadderValue(raw: $0) } }
    }
    func userLevelInfo() async throws -> UserLevelInfoResult {
        try await execute(.userLevelInfo())
    }

    struct UserPersonalCardResult: KakaV2Payload {
        let raw: Any
        var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
        var birthday: String? { field("birthday") as? String }
        var nickName: String? { field("nickName") as? String }
        var icon: String? { field("icon") as? String }
        var sex: Int64? { KakaRemoteClient.userID(field("sex")) }
        var age: Int64? { KakaRemoteClient.userID(field("age")) }
        var signature: String? { field("signature") as? String }
        var country: String? { field("country") as? String }
        var follow: Int64? { KakaRemoteClient.userID(field("follow")) }
        var fans: Int64? { KakaRemoteClient.userID(field("fans")) }
        var levelName: String? { field("levelName") as? String }
        var vip: Bool? { field("vip") as? Bool }
        var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
        var isFollow: Bool? { field("isFollow") as? Bool }
        var yxAccid: String? { field("yxAccid") as? String }
        var liveWelcome: String? { field("liveWelcome") as? String }
        var isBlocked: Int64? { KakaRemoteClient.userID(field("isBlocked")) }
        var headFrame: String? { field("headFrame") as? String }
        var cardFrame: String? { field("cardFrame") as? String }
        var cardFrameAnchor: String? { field("cardFrameAnchor") as? String }
        var chatBubble: String? { field("chatBubble") as? String }
        var chatBubbleAnchor: String? { field("chatBubbleAnchor") as? String }
        struct GiftWallsValue: KakaV2Payload {
            let raw: Any
            var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
            var giftName: String? { field("giftName") as? String }
            var giftImg: String? { field("giftImg") as? String }
            var giftCount: Int64? { KakaRemoteClient.userID(field("giftCount")) }
            var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
        }
        var giftWalls: [GiftWallsValue]? { (field("giftWalls") as? [Any])?.map { GiftWallsValue(raw: $0) } }
        struct ReceiveGiftWallsValue: KakaV2Payload {
            let raw: Any
            var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
            var giftName: String? { field("giftName") as? String }
            var giftImg: String? { field("giftImg") as? String }
            var giftCount: Int64? { KakaRemoteClient.userID(field("giftCount")) }
            var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
        }
        var receiveGiftWalls: [ReceiveGiftWallsValue]? { (field("receiveGiftWalls") as? [Any])?.map { ReceiveGiftWallsValue(raw: $0) } }
        struct MedalsValue: KakaV2Payload {
            let raw: Any
            var medalId: Int64? { KakaRemoteClient.userID(field("medalId")) }
            var medalName: String? { field("medalName") as? String }
            var medalImageUrl: String? { field("medalImageUrl") as? String }
            var fontColor: String? { field("fontColor") as? String }
            var medalWeight: Int64? { KakaRemoteClient.userID(field("medalWeight")) }
            var medalStatus: Int64? { KakaRemoteClient.userID(field("medalStatus")) }
        }
        var medals: [MedalsValue]? { (field("medals") as? [Any])?.map { MedalsValue(raw: $0) } }
    }
    func userPersonalCard(userId: Int64) async throws -> UserPersonalCardResult {
        try await execute(.userPersonalCard(userId: userId))
    }

    struct TaskListResult: KakaV2Payload {
        let raw: Any
        var can: Bool? { field("can") as? Bool }
        var countDownTime: Int64? { KakaRemoteClient.userID(field("countDownTime")) }
        var hasNewTask: Bool? { field("hasNewTask") as? Bool }
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var taskType: Int64? { KakaRemoteClient.userID(field("taskType")) }
            var taskCode: String? { field("taskCode") as? String }
            var groupCode: String? { field("groupCode") as? String }
            var reward: Int64? { KakaRemoteClient.userID(field("reward")) }
            var status: Int64? { KakaRemoteClient.userID(field("status")) }
            var accountName: String? { field("accountName") as? String }
            var rechargeAmount: Decimal? { decimalField("rechargeAmount") }
            var progress: Int64? { KakaRemoteClient.userID(field("progress")) }
            var allProgress: Int64? { KakaRemoteClient.userID(field("allProgress")) }
            var remainTime: Int64? { KakaRemoteClient.userID(field("remainTime")) }
            var timeType: Int64? { KakaRemoteClient.userID(field("timeType")) }
            var propType: Int64? { KakaRemoteClient.userID(field("propType")) }
            var propId: Int64? { KakaRemoteClient.userID(field("propId")) }
            var propDays: Int64? { KakaRemoteClient.userID(field("propDays")) }
            var propIcon: String? { field("propIcon") as? String }
            var routePath: String? { field("routePath") as? String }
            var taskId: Int64? { KakaRemoteClient.userID(field("taskId")) }
            var taskNo: String? { field("taskNo") as? String }
            var taskName: String? { field("taskName") as? String }
            var type: Int64? { KakaRemoteClient.userID(field("type")) }
            var scenario: Int64? { KakaRemoteClient.userID(field("scenario")) }
            var iconUrl: String? { field("iconUrl") as? String }
            var promptText: String? { field("promptText") as? String }
            var description: String? { field("description") as? String }
            var sort: Int64? { KakaRemoteClient.userID(field("sort")) }
            var progressType: String? { field("progressType") as? String }
            var targetValue: Int64? { KakaRemoteClient.userID(field("targetValue")) }
            var executionType: Int64? { KakaRemoteClient.userID(field("executionType")) }
            var isPermanent: Int64? { KakaRemoteClient.userID(field("isPermanent")) }
            var startTime: Any? { field("startTime") }
            var endTime: Any? { field("endTime") }
            var jumpType: Int64? { KakaRemoteClient.userID(field("jumpType")) }
            var jumpValue: String? { field("jumpValue") as? String }
            var fallbackJumpType: Int64? { KakaRemoteClient.userID(field("fallbackJumpType")) }
            var fallbackJumpValue: String? { field("fallbackJumpValue") as? String }
            struct RewardsValue: KakaV2Payload {
                let raw: Any
                var rewardType: String? { field("rewardType") as? String }
                var rewardKey: String? { field("rewardKey") as? String }
                var amount: Int64? { KakaRemoteClient.userID(field("amount")) }
                var duration: String? { field("duration") as? String }
                var sort: Int64? { KakaRemoteClient.userID(field("sort")) }
                var iconUrl: String? { field("iconUrl") as? String }
            }
            var rewards: [RewardsValue]? { (field("rewards") as? [Any])?.map { RewardsValue(raw: $0) } }
            var reviewState: Int64? { KakaRemoteClient.userID(field("reviewState")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func taskList() async throws -> TaskListResult {
        try await execute(.taskList())
    }

    struct TaskClaimResult: KakaV2Payload {
        let raw: Any
        var taskCode: String? { field("taskCode") as? String }
        var taskNo: String? { field("taskNo") as? String }
        var rewardDiamonds: Int64? { KakaRemoteClient.userID(field("rewardDiamonds")) }
        struct RewardsValue: KakaV2Payload {
            let raw: Any
            var rewardType: String? { field("rewardType") as? String }
            var rewardKey: String? { field("rewardKey") as? String }
            var amount: Int64? { KakaRemoteClient.userID(field("amount")) }
            var duration: String? { field("duration") as? String }
            var sort: Int64? { KakaRemoteClient.userID(field("sort")) }
            var iconUrl: String? { field("iconUrl") as? String }
        }
        var rewards: [RewardsValue]? { (field("rewards") as? [Any])?.map { RewardsValue(raw: $0) } }
    }
    func taskClaim(taskCode: String) async throws -> TaskClaimResult {
        try await execute(.taskClaim(taskCode: taskCode))
    }

    struct UserFollowAnchorsLiveResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var yxAccid: String? { field("yxAccid") as? String }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var backgroundImgUrl: String? { field("backgroundImgUrl") as? String }
            var agoraChannelId: String? { field("agoraChannelId") as? String }
            var yxRoomId: String? { field("yxRoomId") as? String }
            var liveRoomState: Int64? { KakaRemoteClient.userID(field("liveRoomState")) }
            var joinNum: Int64? { KakaRemoteClient.userID(field("joinNum")) }
            var followFlag: Int64? { KakaRemoteClient.userID(field("followFlag")) }
            var anchorLevelName: String? { field("anchorLevelName") as? String }
            var groupStatus: Int64? { KakaRemoteClient.userID(field("groupStatus")) }
            var userStatus: Int64? { KakaRemoteClient.userID(field("userStatus")) }
            var countryId: String? { field("countryId") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var unitPrice: Int64? { KakaRemoteClient.userID(field("unitPrice")) }
            var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
            var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
            var pkStatus: Int64? { KakaRemoteClient.userID(field("pkStatus")) }
            var pkId: String? { field("pkId") as? String }
            var muteStatus: Int64? { KakaRemoteClient.userID(field("muteStatus")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func userFollowAnchorsLive(currentPage: Int? = nil, pageSize: Int? = nil) async throws -> UserFollowAnchorsLiveResult {
        try await execute(.userFollowAnchorsLive(currentPage: currentPage, pageSize: pageSize))
    }

    func userBlockAdd(userId: Int64? = nil, yxAccid: String? = nil, type: Int? = nil) async throws -> Acknowledgement {
        try await execute(.userBlockAdd(userId: userId, yxAccid: yxAccid, type: type))
    }

    func userBlockRemove(userId: Int64? = nil, yxAccid: String? = nil, type: Int? = nil) async throws -> Acknowledgement {
        try await execute(.userBlockRemove(userId: userId, yxAccid: yxAccid, type: type))
    }

    struct UserBlockListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var nickname: String? { field("nickname") as? String }
            var icon: String? { field("icon") as? String }
            var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
            var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
            var countryId: String? { field("countryId") as? String }
            var yxAccid: String? { field("yxAccid") as? String }
            var age: Int64? { KakaRemoteClient.userID(field("age")) }
            var blockTime: Int64? { KakaRemoteClient.userID(field("blockTime")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func userBlockList(currentPage: Int? = nil, pageSize: Int? = nil) async throws -> UserBlockListResult {
        try await execute(.userBlockList(currentPage: currentPage, pageSize: pageSize))
    }

    struct UserBlockIdsResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        var rows: [Any]? { field("rows") as? [Any] }
    }
    func userBlockIds() async throws -> UserBlockIdsResult {
        try await execute(.userBlockIds())
    }

    struct UserBlockStatusResult: KakaV2Payload {
        let raw: Any
        var blocked: Int64? { KakaRemoteClient.userID(field("blocked")) }
        var disturbStatus: Int64? { KakaRemoteClient.userID(field("disturbStatus")) }
    }
    func userBlockStatus(userId: Int64? = nil, yxAccid: String? = nil) async throws -> UserBlockStatusResult {
        try await execute(.userBlockStatus(userId: userId, yxAccid: yxAccid))
    }

    struct UserBlockAnchorCheckResult: KakaV2Payload {
        let raw: Any
        var blocked: Bool? { field("blocked") as? Bool }
    }
    func userBlockAnchorCheck(userId: Int64? = nil, yxAccid: String? = nil) async throws -> UserBlockAnchorCheckResult {
        try await execute(.userBlockAnchorCheck(userId: userId, yxAccid: yxAccid))
    }

    struct UserBlockSelfCheckResult: KakaV2Payload {
        let raw: Any
        var blocked: Bool? { field("blocked") as? Bool }
    }
    func userBlockSelfCheck(userId: Int64? = nil, yxAccid: String? = nil) async throws -> UserBlockSelfCheckResult {
        try await execute(.userBlockSelfCheck(userId: userId, yxAccid: yxAccid))
    }

    struct UserProfileResult: KakaV2Payload {
        let raw: Any
        var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
        var nickname: String? { field("nickname") as? String }
        var gender: Int64? { KakaRemoteClient.userID(field("gender")) }
        var onlineStatus: String? { field("onlineStatus") as? String }
        var avatarUrl: String? { field("avatarUrl") as? String }
        var headFrame: String? { field("headFrame") as? String }
        var rechargeLevel: Int64? { KakaRemoteClient.userID(field("rechargeLevel")) }
        var isVip: Bool? { field("isVip") as? Bool }
        var userLevelName: String? { field("userLevelName") as? String }
        var followCount: Int64? { KakaRemoteClient.userID(field("followCount")) }
        var fansCount: Int64? { KakaRemoteClient.userID(field("fansCount")) }
        var languageTags: [String]? { field("languageTags") as? [String] }
        var regionTags: [String]? { field("regionTags") as? [String] }
        struct GiftWallSentValue: KakaV2Payload {
            let raw: Any
            var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
            var icon: String? { field("icon") as? String }
            var name: String? { field("name") as? String }
            var count: Int64? { KakaRemoteClient.userID(field("count")) }
        }
        var giftWallSent: [GiftWallSentValue]? { (field("giftWallSent") as? [Any])?.map { GiftWallSentValue(raw: $0) } }
        struct GuardianListValue: KakaV2Payload {
            let raw: Any
            var anchorId: Int64? { KakaRemoteClient.userID(field("anchorId")) }
            var anchorNickname: String? { field("anchorNickname") as? String }
            var anchorIcon: String? { field("anchorIcon") as? String }
            var yxId: String? { field("yxId") as? String }
            var levelCode: Int64? { KakaRemoteClient.userID(field("levelCode")) }
            var remainDays: Int64? { KakaRemoteClient.userID(field("remainDays")) }
            var displayFlag: Int64? { KakaRemoteClient.userID(field("displayFlag")) }
        }
        var guardianList: [GuardianListValue]? { (field("guardianList") as? [Any])?.map { GuardianListValue(raw: $0) } }
        struct CpSpaceValue: KakaV2Payload {
            let raw: Any
            var visible: Bool? { field("visible") as? Bool }
            var isSelf: Bool? { field("self") as? Bool }
            var subjectUserId: Int64? { KakaRemoteClient.userID(field("subjectUserId")) }
            var subjectIsAnchor: Bool? { field("subjectIsAnchor") as? Bool }
            struct TopRelationValue: KakaV2Payload {
                let raw: Any
                struct LeftValue: KakaV2Payload {
                    let raw: Any
                    var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                    var yxAccid: String? { field("yxAccid") as? String }
                    var nickname: String? { field("nickname") as? String }
                    var avatar: String? { field("avatar") as? String }
                    var headFrame: String? { field("headFrame") as? String }
                    var headFrameSmallImg: String? { field("headFrameSmallImg") as? String }
                    var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
                }
                var left: LeftValue? { field("left").map { LeftValue(raw: $0) } }
                struct RightValue: KakaV2Payload {
                    let raw: Any
                    var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
                    var yxAccid: String? { field("yxAccid") as? String }
                    var nickname: String? { field("nickname") as? String }
                    var avatar: String? { field("avatar") as? String }
                    var headFrame: String? { field("headFrame") as? String }
                    var headFrameSmallImg: String? { field("headFrameSmallImg") as? String }
                    var userType: Int64? { KakaRemoteClient.userID(field("userType")) }
                }
                var right: RightValue? { field("right").map { RightValue(raw: $0) } }
                var cpValue: Int64? { KakaRemoteClient.userID(field("cpValue")) }
                var cpLevel: Int64? { KakaRemoteClient.userID(field("cpLevel")) }
                var relationStatus: String? { field("relationStatus") as? String }
                var cpDays: Int64? { KakaRemoteClient.userID(field("cpDays")) }
            }
            var topRelation: TopRelationValue? { field("topRelation").map { TopRelationValue(raw: $0) } }
            struct ListValue: KakaV2Payload {
                let raw: Any
                var relationId: Int64? { KakaRemoteClient.userID(field("relationId")) }
                var selfUserId: Int64? { KakaRemoteClient.userID(field("selfUserId")) }
                var targetUserId: Int64? { KakaRemoteClient.userID(field("targetUserId")) }
                var targetYxAccid: String? { field("targetYxAccid") as? String }
                var targetNickname: String? { field("targetNickname") as? String }
                var targetAvatar: String? { field("targetAvatar") as? String }
                var targetUserType: Int64? { KakaRemoteClient.userID(field("targetUserType")) }
                var cpValue: Int64? { KakaRemoteClient.userID(field("cpValue")) }
                var cpLevel: Int64? { KakaRemoteClient.userID(field("cpLevel")) }
                var relationStatus: String? { field("relationStatus") as? String }
                var lastUpdateTime: Int64? { KakaRemoteClient.userID(field("lastUpdateTime")) }
                var cpDays: Int64? { KakaRemoteClient.userID(field("cpDays")) }
            }
            var list: [ListValue]? { (field("list") as? [Any])?.map { ListValue(raw: $0) } }
            var total: Int64? { KakaRemoteClient.userID(field("total")) }
        }
        var cpSpace: CpSpaceValue? { field("cpSpace").map { CpSpaceValue(raw: $0) } }
        var isRestricted: Bool? { field("isRestricted") as? Bool }
        var restrictedReason: String? { field("restrictedReason") as? String }
    }
    func userProfile(userId: Int64) async throws -> UserProfileResult {
        try await execute(.userProfile(userId: userId))
    }

    struct UserGiftWallResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var giftId: Int64? { KakaRemoteClient.userID(field("giftId")) }
            var icon: String? { field("icon") as? String }
            var name: String? { field("name") as? String }
            var price: Int64? { KakaRemoteClient.userID(field("price")) }
            var count: Int64? { KakaRemoteClient.userID(field("count")) }
            var lit: Bool? { field("lit") as? Bool }
            var lastSendTime: Int64? { KakaRemoteClient.userID(field("lastSendTime")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func userGiftWall(userId: Int64, tab: String) async throws -> UserGiftWallResult {
        try await execute(.userGiftWall(userId: userId, tab: tab))
    }

    func userReportContact(anchorId: Int64, messageId: String) async throws -> Acknowledgement {
        try await execute(.userReportContact(anchorId: anchorId, messageId: messageId))
    }

    struct UserMedalSummaryResult: KakaV2Payload {
        let raw: Any
        var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
        var editable: Bool? { field("editable") as? Bool }
        var validMedalCount: Int64? { KakaRemoteClient.userID(field("validMedalCount")) }
        var wornCount: Int64? { KakaRemoteClient.userID(field("wornCount")) }
        var unreadBadgeCount: Int64? { KakaRemoteClient.userID(field("unreadBadgeCount")) }
        struct SlotsValue: KakaV2Payload {
            let raw: Any
            var slotNo: Int64? { KakaRemoteClient.userID(field("slotNo")) }
            var userMedalId: Int64? { KakaRemoteClient.userID(field("userMedalId")) }
            var medalId: Int64? { KakaRemoteClient.userID(field("medalId")) }
            var medalName: String? { field("medalName") as? String }
            var medalImageUrl: String? { field("medalImageUrl") as? String }
            var worn: Int64? { KakaRemoteClient.userID(field("worn")) }
            var badgeCategory: String? { field("badgeCategory") as? String }
            var grantSource: String? { field("grantSource") as? String }
        }
        var slots: [SlotsValue]? { (field("slots") as? [Any])?.map { SlotsValue(raw: $0) } }
    }
    func userMedalSummary(userId: Int64? = nil) async throws -> UserMedalSummaryResult {
        try await execute(.userMedalSummary(userId: userId))
    }

    struct UserMedalWallResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userMedalId: Int64? { KakaRemoteClient.userID(field("userMedalId")) }
            var medalId: Int64? { KakaRemoteClient.userID(field("medalId")) }
            var medalName: String? { field("medalName") as? String }
            var medalImageUrl: String? { field("medalImageUrl") as? String }
            var badgeCategory: String? { field("badgeCategory") as? String }
            var medalWeight: Int64? { KakaRemoteClient.userID(field("medalWeight")) }
            var grantSource: String? { field("grantSource") as? String }
            var seriesId: String? { field("seriesId") as? String }
            var seriesLevel: Int64? { KakaRemoteClient.userID(field("seriesLevel")) }
            var unlocked: Int64? { KakaRemoteClient.userID(field("unlocked")) }
            var worn: Int64? { KakaRemoteClient.userID(field("worn")) }
            var obtainedAt: Any? { field("obtainedAt") }
            var expiresAt: Any? { field("expiresAt") }
            var conditionVisible: Int64? { KakaRemoteClient.userID(field("conditionVisible")) }
            var thresholdValue: Decimal? { decimalField("thresholdValue") }
            var metricUnit: String? { field("metricUnit") as? String }
            var conditionText: String? { field("conditionText") as? String }
            var obtainDescription: String? { field("obtainDescription") as? String }
            var validityDays: Int64? { KakaRemoteClient.userID(field("validityDays")) }
            var taskType: String? { field("taskType") as? String }
            var serverTime: String? { field("serverTime") as? String }
            var canOperate: Int64? { KakaRemoteClient.userID(field("canOperate")) }
            var progress: Decimal? { decimalField("progress") }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func userMedalWall(userId: Int64? = nil) async throws -> UserMedalWallResult {
        try await execute(.userMedalWall(userId: userId))
    }

    struct UserMedalDetailResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var userMedalId: Int64? { KakaRemoteClient.userID(field("userMedalId")) }
            var medalId: Int64? { KakaRemoteClient.userID(field("medalId")) }
            var medalName: String? { field("medalName") as? String }
            var medalImageUrl: String? { field("medalImageUrl") as? String }
            var badgeCategory: String? { field("badgeCategory") as? String }
            var medalWeight: Int64? { KakaRemoteClient.userID(field("medalWeight")) }
            var grantSource: String? { field("grantSource") as? String }
            var seriesId: String? { field("seriesId") as? String }
            var seriesLevel: Int64? { KakaRemoteClient.userID(field("seriesLevel")) }
            var unlocked: Int64? { KakaRemoteClient.userID(field("unlocked")) }
            var worn: Int64? { KakaRemoteClient.userID(field("worn")) }
            var obtainedAt: Any? { field("obtainedAt") }
            var expiresAt: Any? { field("expiresAt") }
            var conditionVisible: Int64? { KakaRemoteClient.userID(field("conditionVisible")) }
            var thresholdValue: Decimal? { decimalField("thresholdValue") }
            var metricUnit: String? { field("metricUnit") as? String }
            var conditionText: String? { field("conditionText") as? String }
            var obtainDescription: String? { field("obtainDescription") as? String }
            var validityDays: Int64? { KakaRemoteClient.userID(field("validityDays")) }
            var taskType: String? { field("taskType") as? String }
            var serverTime: String? { field("serverTime") as? String }
            var canOperate: Int64? { KakaRemoteClient.userID(field("canOperate")) }
            var progress: Decimal? { decimalField("progress") }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func userMedalDetail(userId: Int64? = nil, seriesId: String) async throws -> UserMedalDetailResult {
        try await execute(.userMedalDetail(userId: userId, seriesId: seriesId))
    }

    struct UserMedalProgressResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var seriesId: String? { field("seriesId") as? String }
            var seriesLevel: Int64? { KakaRemoteClient.userID(field("seriesLevel")) }
            var medalId: Int64? { KakaRemoteClient.userID(field("medalId")) }
            var taskType: String? { field("taskType") as? String }
            var thresholdValue: Decimal? { decimalField("thresholdValue") }
            var progressValue: Decimal? { decimalField("progressValue") }
            var qualified: Int64? { KakaRemoteClient.userID(field("qualified")) }
            var metricUnit: String? { field("metricUnit") as? String }
            var currencyCode: String? { field("currencyCode") as? String }
            var currencySymbol: String? { field("currencySymbol") as? String }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func userMedalProgress(seriesId: String) async throws -> UserMedalProgressResult {
        try await execute(.userMedalProgress(seriesId: seriesId))
    }

    func userMedalWearEquip(userMedalId: Int64, slotNo: Int) async throws -> Acknowledgement {
        try await execute(.userMedalWearEquip(userMedalId: userMedalId, slotNo: slotNo))
    }

    func userMedalWearUnequip(slotNo: Int) async throws -> Acknowledgement {
        try await execute(.userMedalWearUnequip(slotNo: slotNo))
    }

    func userMedalWearReplace(userMedalId: Int64, slotNo: Int) async throws -> Acknowledgement {
        try await execute(.userMedalWearReplace(userMedalId: userMedalId, slotNo: slotNo))
    }

    func userMedalWearSwap(userMedalId: Int64, slotNo: Int) async throws -> Acknowledgement {
        try await execute(.userMedalWearSwap(userMedalId: userMedalId, slotNo: slotNo))
    }

    struct InviteFissionDisplayConfigResult: KakaV2Payload {
        let raw: Any
        var available: Bool? { field("available") as? Bool }
        var rebateRatioPercent: Decimal? { decimalField("rebateRatioPercent") }
        var triggerTimes: Int64? { KakaRemoteClient.userID(field("triggerTimes")) }
        var rewardRuleText: String? { field("rewardRuleText") as? String }
        var kindReminderText: String? { field("kindReminderText") as? String }
    }
    func inviteFissionDisplayConfig() async throws -> InviteFissionDisplayConfigResult {
        try await execute(.inviteFissionDisplayConfig())
    }

    struct InviteFissionMyCodeResult: KakaV2Payload {
        let raw: Any
        var inviteCode: String? { field("inviteCode") as? String }
        var shareContent: String? { field("shareContent") as? String }
        var shareUrl: String? { field("shareUrl") as? String }
    }
    func inviteFissionMyCode() async throws -> InviteFissionMyCodeResult {
        try await execute(.inviteFissionMyCode())
    }

    struct InviteFissionMyInviteesResult: KakaV2Payload {
        let raw: Any
        var totalUsersInvited: Int64? { KakaRemoteClient.userID(field("totalUsersInvited")) }
        var cumulativeReward: Int64? { KakaRemoteClient.userID(field("cumulativeReward")) }
        struct Last7DaysValue: KakaV2Payload {
            let raw: Any
            var uid: Int64? { KakaRemoteClient.userID(field("uid")) }
            var icon: String? { field("icon") as? String }
            var nickname: String? { field("nickname") as? String }
            var boundTime: Int64? { KakaRemoteClient.userID(field("boundTime")) }
            var relationStatus: Int64? { KakaRemoteClient.userID(field("relationStatus")) }
        }
        var last7Days: [Last7DaysValue]? { (field("last7Days") as? [Any])?.map { Last7DaysValue(raw: $0) } }
    }
    func inviteFissionMyInvitees() async throws -> InviteFissionMyInviteesResult {
        try await execute(.inviteFissionMyInvitees())
    }

    struct InviteFissionMarqueeResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var icon: String? { field("icon") as? String }
            var nickname: String? { field("nickname") as? String }
            var diamond: Int64? { KakaRemoteClient.userID(field("diamond")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func inviteFissionMarquee() async throws -> InviteFissionMarqueeResult {
        try await execute(.inviteFissionMarquee())
    }

    struct InviteFissionLeaderboardResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var icon: String? { field("icon") as? String }
            var nickname: String? { field("nickname") as? String }
            var diamond: Int64? { KakaRemoteClient.userID(field("diamond")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func inviteFissionLeaderboard() async throws -> InviteFissionLeaderboardResult {
        try await execute(.inviteFissionLeaderboard())
    }

    struct InviteFissionBindInfoResult: KakaV2Payload {
        let raw: Any
        var bound: Bool? { field("bound") as? Bool }
        var canBind: Bool? { field("canBind") as? Bool }
        var remainSeconds: Int64? { KakaRemoteClient.userID(field("remainSeconds")) }
        struct InviterValue: KakaV2Payload {
            let raw: Any
            var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
            var icon: String? { field("icon") as? String }
            var nickname: String? { field("nickname") as? String }
        }
        var inviter: InviterValue? { field("inviter").map { InviterValue(raw: $0) } }
    }
    func inviteFissionBindInfo() async throws -> InviteFissionBindInfoResult {
        try await execute(.inviteFissionBindInfo())
    }

    struct InviteFissionBindResult: KakaV2Payload {
        let raw: Any
        var userId: Int64? { KakaRemoteClient.userID(field("userId")) }
        var icon: String? { field("icon") as? String }
        var nickname: String? { field("nickname") as? String }
    }
    func inviteFissionBind(inviteCode: String) async throws -> InviteFissionBindResult {
        try await execute(.inviteFissionBind(inviteCode: inviteCode))
    }

    struct UserLevelDetailResult: KakaV2Payload {
        let raw: Any
        struct UserInfoValue: KakaV2Payload {
            let raw: Any
            var avatar: String? { field("avatar") as? String }
            var headFrame: String? { field("headFrame") as? String }
            var nickname: String? { field("nickname") as? String }
            var levelBadge: String? { field("levelBadge") as? String }
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
        }
        var userInfo: UserInfoValue? { field("userInfo").map { UserInfoValue(raw: $0) } }
        struct ProgressValue: KakaV2Payload {
            let raw: Any
            var level: Int64? { KakaRemoteClient.userID(field("level")) }
            var growthValue: Int64? { KakaRemoteClient.userID(field("growthValue")) }
            var nextLevel: Int64? { KakaRemoteClient.userID(field("nextLevel")) }
            var distanceToNext: Int64? { KakaRemoteClient.userID(field("distanceToNext")) }
            var maxLevel: Bool? { field("maxLevel") as? Bool }
        }
        var progress: ProgressValue? { field("progress").map { ProgressValue(raw: $0) } }
        struct BenefitsValue: KakaV2Payload {
            let raw: Any
            var benefitType: String? { field("benefitType") as? String }
            var name: String? { field("name") as? String }
            var icon: String? { field("icon") as? String }
            var propId: Int64? { KakaRemoteClient.userID(field("propId")) }
            var userLevel: Int64? { KakaRemoteClient.userID(field("userLevel")) }
            var durationText: String? { field("durationText") as? String }
            var actionType: String? { field("actionType") as? String }
            var status: String? { field("status") as? String }
        }
        var benefits: [BenefitsValue]? { (field("benefits") as? [Any])?.map { BenefitsValue(raw: $0) } }
        struct LevelListValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var icon: String? { field("icon") as? String }
            var userLevel: Int64? { KakaRemoteClient.userID(field("userLevel")) }
            var startGrowthValue: Int64? { KakaRemoteClient.userID(field("startGrowthValue")) }
            var endGrowthValue: Int64? { KakaRemoteClient.userID(field("endGrowthValue")) }
            struct RightsValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var userLevelConfigId: Int64? { KakaRemoteClient.userID(field("userLevelConfigId")) }
                var functionType: String? { field("functionType") as? String }
                var functionContent: String? { field("functionContent") as? String }
                var functionDescription: String? { field("functionDescription") as? String }
            }
            var rights: [RightsValue]? { (field("rights") as? [Any])?.map { RightsValue(raw: $0) } }
            struct UserLevelGiftVosValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var giftPrice: Int64? { KakaRemoteClient.userID(field("giftPrice")) }
                var giftSmallImg: String? { field("giftSmallImg") as? String }
                var giftImg: String? { field("giftImg") as? String }
                var appId: String? { field("appId") as? String }
                var vaild: Int64? { KakaRemoteClient.userID(field("vaild")) }
                var createTime: Any? { field("createTime") }
                var updateTime: Any? { field("updateTime") }
                var userLevel: Int64? { KakaRemoteClient.userID(field("userLevel")) }
            }
            var userLevelGiftVos: [UserLevelGiftVosValue]? { (field("userLevelGiftVos") as? [Any])?.map { UserLevelGiftVosValue(raw: $0) } }
        }
        var levelList: [LevelListValue]? { (field("levelList") as? [Any])?.map { LevelListValue(raw: $0) } }
    }
    func userLevelDetail() async throws -> UserLevelDetailResult {
        try await execute(.userLevelDetail())
    }

    struct UserLevelBenefitClaimResult: KakaV2Payload {
        let raw: Any
        var claimed: Bool? { field("claimed") as? Bool }
    }
    func userLevelBenefitClaim(userLevel: Int, benefitType: String, propId: Int64) async throws -> UserLevelBenefitClaimResult {
        try await execute(.userLevelBenefitClaim(userLevel: userLevel, benefitType: benefitType, propId: propId))
    }

    func userAccountInfoSend(accountName: String, accountType: Int, areaCode: String? = nil) async throws -> Acknowledgement {
        try await execute(.userAccountInfoSend(accountName: accountName, accountType: accountType, areaCode: areaCode))
    }

    func userAccountInfoBind(accountName: String, accountType: Int, areaCode: String? = nil, code: String) async throws -> Acknowledgement {
        try await execute(.userAccountInfoBind(accountName: accountName, accountType: accountType, areaCode: areaCode, code: code))
    }

    struct VipInfoResult: KakaV2Payload {
        let raw: Any
        var isVip: Bool? { field("isVip") as? Bool }
        var payStatus: Int64? { KakaRemoteClient.userID(field("payStatus")) }
        var expireMs: Int64? { KakaRemoteClient.userID(field("expireMs")) }
        var remainingDays: Int64? { KakaRemoteClient.userID(field("remainingDays")) }
        struct PrivilegesValue: KakaV2Payload {
            let raw: Any
            var name: String? { field("name") as? String }
            var icon: String? { field("icon") as? String }
            var detailIcon: String? { field("detailIcon") as? String }
            var content: String? { field("content") as? String }
        }
        var privileges: [PrivilegesValue]? { (field("privileges") as? [Any])?.map { PrivilegesValue(raw: $0) } }
    }
    func vipInfo() async throws -> VipInfoResult {
        try await execute(.vipInfo())
    }

    struct VipPackagesResult: KakaV2Payload {
        let raw: Any
        var id: Int64? { KakaRemoteClient.userID(field("id")) }
        var name: String? { field("name") as? String }
        var proxyChargeStatus: Int64? { KakaRemoteClient.userID(field("proxyChargeStatus")) }
        var payTypeConfigIds: String? { field("payTypeConfigIds") as? String }
        struct SkuListValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var skuSort: Int64? { KakaRemoteClient.userID(field("skuSort")) }
            var price: Decimal? { decimalField("price") }
            var convertPrice: Decimal? { decimalField("convertPrice") }
            var recommedFlag: Int64? { KakaRemoteClient.userID(field("recommedFlag")) }
            var payTemplateId: Int64? { KakaRemoteClient.userID(field("payTemplateId")) }
            var diamondNum: Int64? { KakaRemoteClient.userID(field("diamondNum")) }
            var giveDiamondNum: Int64? { KakaRemoteClient.userID(field("giveDiamondNum")) }
            var boughtFlag: Int64? { KakaRemoteClient.userID(field("boughtFlag")) }
            var originalPrice: Decimal? { decimalField("originalPrice") }
            var recommendSendPercent: Decimal? { decimalField("recommendSendPercent") }
            var firstChargeGive: Decimal? { decimalField("firstChargeGive") }
            var batchNo: String? { field("batchNo") as? String }
            struct SkuInfoListValue: KakaV2Payload {
                let raw: Any
                var id: Int64? { KakaRemoteClient.userID(field("id")) }
                var payMethodType: String? { field("payMethodType") as? String }
                var payTypeId: Int64? { KakaRemoteClient.userID(field("payTypeId")) }
                var recommedFlag: Int64? { KakaRemoteClient.userID(field("recommedFlag")) }
                var skuPayTypeSort: Int64? { KakaRemoteClient.userID(field("skuPayTypeSort")) }
                var icon: String? { field("icon") as? String }
                var payMethodGiftRatio: Decimal? { decimalField("payMethodGiftRatio") }
                var payConfigItemId: Int64? { KakaRemoteClient.userID(field("payConfigItemId")) }
                var payConfigId: Int64? { KakaRemoteClient.userID(field("payConfigId")) }
                var skuId: Int64? { KakaRemoteClient.userID(field("skuId")) }
                var channelType: String? { field("channelType") as? String }
                var recentFlag: Int64? { KakaRemoteClient.userID(field("recentFlag")) }
                var showType: Int64? { KakaRemoteClient.userID(field("showType")) }
                var firstRecommendFlag: Int64? { KakaRemoteClient.userID(field("firstRecommendFlag")) }
                var displayName: String? { field("displayName") as? String }
                var displayIconUrl: String? { field("displayIconUrl") as? String }
            }
            var skuInfoList: [SkuInfoListValue]? { (field("skuInfoList") as? [Any])?.map { SkuInfoListValue(raw: $0) } }
            var fixedDiamond: Int64? { KakaRemoteClient.userID(field("fixedDiamond")) }
            var isVipFlag: Int64? { KakaRemoteClient.userID(field("isVipFlag")) }
            var vipDays: Int64? { KakaRemoteClient.userID(field("vipDays")) }
            var firstPurchaseFlag: Int64? { KakaRemoteClient.userID(field("firstPurchaseFlag")) }
            var currencySymbol: String? { field("currencySymbol") as? String }
            var openType: Int64? { KakaRemoteClient.userID(field("openType")) }
            var countryCodes: String? { field("countryCodes") as? String }
            var displayPrice: Decimal? { decimalField("displayPrice") }
            var dailyPrice: Decimal? { decimalField("dailyPrice") }
            var savePrice: Decimal? { decimalField("savePrice") }
        }
        var skuList: [SkuListValue]? { (field("skuList") as? [Any])?.map { SkuListValue(raw: $0) } }
        var currencySymbol: String? { field("currencySymbol") as? String }
        var hasPurchasedVip: Bool? { field("hasPurchasedVip") as? Bool }
    }
    func vipPackages() async throws -> VipPackagesResult {
        try await execute(.vipPackages())
    }

    struct WalletDiamondFlowListResult: KakaV2Payload {
        let raw: Any
        var total: Int64? { KakaRemoteClient.userID(field("total")) }
        struct RowsValue: KakaV2Payload {
            let raw: Any
            var id: Int64? { KakaRemoteClient.userID(field("id")) }
            var remark: String? { field("remark") as? String }
            var costNum: Int64? { KakaRemoteClient.userID(field("costNum")) }
            var createTime: Int64? { KakaRemoteClient.userID(field("createTime")) }
        }
        var rows: [RowsValue]? { (field("rows") as? [Any])?.map { RowsValue(raw: $0) } }
    }
    func walletDiamondFlowList(pageNum: Int, pageSize: Int) async throws -> WalletDiamondFlowListResult {
        try await execute(.walletDiamondFlowList(pageNum: pageNum, pageSize: pageSize))
    }

    struct Acknowledgement: KakaV2Payload { let raw: Any }
}
