import Foundation

enum KakaV2Path: String, Sendable {
    case anchorDetail = "/_v2/anchor/detail"
    case anchorBatchQueryYxStat = "/_v2/anchor/batchQueryYxStat"
    case anchorBatchQueryYxStatByUid = "/_v2/anchor/batchQueryYxStatByUid"
    case authTokenRefresh = "/_v2/auth/token/refresh"
    case authLogout = "/_v2/auth/logout"
    case authAppleLogin = "/_v2/auth/apple/login"
    case authEmailLogin = "/_v2/auth/email/login"
    case authAccountDelete = "/_v2/auth/account/delete"
    case checkinDetail = "/_v2/checkin/detail"
    case checkinPerform = "/_v2/checkin/perform"
    case checkinBonusPerform = "/_v2/checkin/bonus/perform"
    case configOpen = "/_v2/config/open"
    case configEntry = "/_v2/config/entry"
    case configSysParams = "/_v2/config/sysParams"
    case configQueryByKeys = "/_v2/config/queryByKeys"
    case cpSpace = "/_v2/cp/space"
    case cpList = "/_v2/cp/list"
    case cpDetail = "/_v2/cp/detail"
    case cpConfig = "/_v2/cp/config"
    case cpSpaceSwitch = "/_v2/cp/space/switch"
    case diamondGiftTierConfig = "/_v2/diamondGift/tierConfig"
    case diamondGiftRoomCurrent = "/_v2/diamondGift/roomCurrent"
    case diamondGiftSend = "/_v2/diamondGift/send"
    case diamondGiftClaim = "/_v2/diamondGift/claim"
    case diamondGiftDetail = "/_v2/diamondGift/detail"
    case diamondGiftWinners = "/_v2/diamondGift/winners"
    case discoverLiveList = "/_v2/discover/live/list"
    case discoverLiveRoomGet = "/_v2/discover/live/room/get"
    case discoverLiveOpenEffect = "/_v2/discover/live/openEffect"
    case discoverLivePkDetail = "/_v2/discover/live/pk/detail"
    case discoverLiveRtcToken = "/_v2/discover/live/rtc/token"
    case discoverRtcUserToken = "/_v2/discover/rtc/user-token"
    case discoverLiveGiftList = "/_v2/discover/live/gift/list"
    case discoverLiveGiftSend = "/_v2/discover/live/gift/send"
    case discoverImGiftSend = "/_v2/discover/im/gift/send"
    case discoverLiveWishlist = "/_v2/discover/live/wishlist"
    case discoverLiveRank = "/_v2/discover/live/rank"
    case discoverHomeRank = "/_v2/discover/home/rank"
    case discoverLiveAudience = "/_v2/discover/live/audience"
    case discoverAnchorOnline = "/_v2/discover/anchor/online"
    case discoverAnchorLive = "/_v2/discover/anchor/live"
    case discoverSearch = "/_v2/discover/search"
    case discoverSearchRecommend = "/_v2/discover/search/recommend"
    case discoverCountry = "/_v2/discover/country"
    case discoverLivePool = "/_v2/discover/live/pool"
    case discoverLivePkRank = "/_v2/discover/live/pk/rank"
    case discoverUserRank = "/_v2/discover/user/rank"
    case momentsLike = "/_v2/moments/like"
    case momentsGetComments = "/_v2/moments/getComments"
    case momentsComment = "/_v2/moments/comment"
    case momentsCreate = "/_v2/moments/create"
    case discoverAnchorFollow = "/_v2/discover/anchor/follow"
    case discoverAnchorNew = "/_v2/discover/anchor/new"
    case momentsImgCheck = "/_v2/moments/imgCheck"
    case momentsPublishConfig = "/_v2/moments/publishConfig"
    case discoverLiveReceiveRank = "/_v2/discover/live/receiveRank"
    case discoverLiveContributionRank = "/_v2/discover/live/contributionRank"
    case discoverLiveGiftRecord = "/_v2/discover/live/giftRecord"
    case discoverLiveWishTop6 = "/_v2/discover/live/wish/top6"
    case discoverLiveWishRate = "/_v2/discover/live/wish/rate"
    case discoverLiveActivityPanel = "/_v2/discover/live/activity/panel"
    case discoverLiveActivityConfig = "/_v2/discover/live/activity/config"
    case discoverLiveGiftTip = "/_v2/discover/live/giftTip"
    case discoverLiveLuckyWhisper = "/_v2/discover/live/luckyWhisper"
    case discoverLiveRoomRecommend = "/_v2/discover/live/room/recommend"
    case feedbackSave = "/_v2/feedback/save"
    case feedbackGetFeedbackType = "/_v2/feedback/getFeedbackType"
    case feedbackMyList = "/_v2/feedback/myList"
    case giftBackpackList = "/_v2/gift/backpack/list"
    case giftBackpackSend = "/_v2/gift/backpack/send"
    case giftBackpackSendBatch = "/_v2/gift/backpack/send-batch"
    case giftBackpackHasItems = "/_v2/gift/backpack/has-items"
    case giftListV4 = "/_v2/gift/list-v4"
    case giftListV3 = "/_v2/gift/list-v3"
    case giftMuseum = "/_v2/gift/museum"
    case giftGiftDelivery = "/_v2/gift/giftDelivery"
    case guardianPanel = "/_v2/guardian/panel"
    case guardianPurchase = "/_v2/guardian/purchase"
    case guardianList = "/_v2/guardian/list"
    case guardianMyStatus = "/_v2/guardian/my-status"
    case guardianLevelPrivilege = "/_v2/guardian/level-privilege"
    case guardianChatBubble = "/_v2/guardian/chat-bubble"
    case guardianActiveLevels = "/_v2/guardian/active-levels"
    case guardianDisplay = "/_v2/guardian/display"
    case guardianAnchorData = "/_v2/guardian/anchor-data"
    case homeBannerList = "/_v2/home/banner/list"
    case homeTags = "/_v2/home/tags"
    case imPublicChatroomId = "/_v2/im/publicChatroomId"
    case imPrivateCheck = "/_v2/im/private/check"
    case imBreakIce = "/_v2/im/breakIce"
    case imConnectionList = "/_v2/im/connection/list"
    case imLiveList = "/_v2/im/live/list"
    case customerServiceChannel = "/_v2/customer-service/channel"
    case customerServiceTicketsPendingRating = "/_v2/customer-service/tickets/pending-rating"
    case customerServiceTicketsRating = "/_v2/customer-service/tickets/rating"
    case customerServiceTicketsRatingSubmit = "/_v2/customer-service/tickets/rating/submit"
    case liveRoomStatus = "/_v2/live/room-status"
    case luckyBoxList = "/_v2/luckyBox/list"
    case luckyBoxClaim = "/_v2/luckyBox/claim"
    case luckySlotsRecommendAnchors = "/_v2/luckySlots/recommendAnchors"
    case momentsFeed = "/_v2/moments/feed"
    case momentsQueryList = "/_v2/moments/queryList"
    case momentsDetail = "/_v2/moments/detail"
    case momentsDelete = "/_v2/moments/delete"
    case partyRoomLanguageList = "/_v2/party/room/language/list"
    case partyRoomGetRoomTypeList = "/_v2/party/room/getRoomTypeList"
    case partyRoomGetRoomTempList = "/_v2/party/room/getRoomTempList"
    case partyRoomGetPartyBaseConfig = "/_v2/party/room/getPartyBaseConfig"
    case partyRoomGetCreateRoomConditions = "/_v2/party/room/getCreateRoomConditions"
    case partyRoomGetQuickPhrases = "/_v2/party/room/getQuickPhrases"
    case partyBulletConfig = "/_v2/party/bullet/config"
    case partyRoomGetAnnouncement = "/_v2/party/room/getAnnouncement"
    case partySeatList = "/_v2/party/seat/list"
    case partySeatGetQueueSeatList = "/_v2/party/seat/getQueueSeatList"
    case partyMusicList = "/_v2/party/music/list"
    case partyMusicSettings = "/_v2/party/music/settings"
    case partyRoomRankGetCharmRanks = "/_v2/party/room/rank/getCharmRanks"
    case partyRoomRankGetUserRichRanks = "/_v2/party/room/rank/getUserRichRanks"
    case partyRoomRankGetPartyRichRanks = "/_v2/party/room/rank/getPartyRichRanks"
    case partyRoomRankGetContributionRanks = "/_v2/party/room/rank/getContributionRanks"
    case partyRoomRankGetTop3RanksAvatar = "/_v2/party/room/rank/getTop3RanksAvatar"
    case partyRoomRankGetRoomRanks = "/_v2/party/room/rank/getRoomRanks"
    case partyRoomRankGetHonorRanks = "/_v2/party/room/rank/getHonorRanks"
    case partyRoomList = "/_v2/party/room/list"
    case partyRoomRecentList = "/_v2/party/room/recent/list"
    case partyRoomFollowedList = "/_v2/party/room/followed/list"
    case partyRoomGetMyRoomAndFamilyInfo = "/_v2/party/room/getMyRoomAndFamilyInfo"
    case partyRoomTop1RoomId = "/_v2/party/room/top1/roomId"
    case partyRoomGetUserTaskPopInfo = "/_v2/party/room/getUserTaskPopInfo"
    case partyRoomHomeBannerList = "/_v2/party/room/homeBanner/list"
    case partyRoomGetViewers = "/_v2/party/room/getViewers"
    case partyRoomGetRecommendInviteList = "/_v2/party/room/getRecommendInviteList"
    case partyRoomGetRoomInfoCard = "/_v2/party/room/getRoomInfoCard"
    case partyRoomGetFollowInfoList = "/_v2/party/room/getFollowInfoList"
    case partyRoomGetKickOutBlacklist = "/_v2/party/room/getKickOutBlacklist"
    case partyRoomGetPartyRoomEmojis = "/_v2/party/room/getPartyRoomEmojis"
    case partyRoomGetBgImages = "/_v2/party/room/getBgImages"
    case partyRoomV2GetBgImages = "/_v2/party/room/v2/getBgImages"
    case partyRoomGetRoomBgImage = "/_v2/party/room/getRoomBgImage"
    case itemPage = "/_v2/item/page"
    case itemRedDot = "/_v2/item/redDot"
    case itemShopDetail = "/_v2/itemShop/detail"
    case itemShopGetItem = "/_v2/itemShop/getItem"
    case activityGetActivityById = "/_v2/activity/getActivityById"
    case leaderboardGetRealTimeRanking = "/_v2/leaderboard/getRealTimeRanking"
    case leaderboardGetUserRanking = "/_v2/leaderboard/getUserRanking"
    case weeklyStarGiftRack = "/_v2/weeklyStar/giftRack"
    case partyUserGet = "/_v2/party/user/get"
    case partyUserPrivilegeList = "/_v2/party/user/privilegeList"
    case partyUserVehicleCard = "/_v2/party/user/vehicleCard"
    case gemExchangeRecord = "/_v2/gem/exchange/record"
    case partyGiftGetPartyRoomGift = "/_v2/party/gift/getPartyRoomGift"
    case partyGiftQuickGiftList = "/_v2/party/gift/quickGiftList"
    case partyEventCreateConfig = "/_v2/party/event/createConfig"
    case partyEventDetail = "/_v2/party/event/detail"
    case partyEventList = "/_v2/party/event/list"
    case partyEventMyCreated = "/_v2/party/event/my/created"
    case partyEventMySubscribed = "/_v2/party/event/my/subscribed"
    case vehicleWall = "/_v2/vehicle/wall"
    case vehicleUnread = "/_v2/vehicle/unread"
    case clubMyApplications = "/_v2/club/myApplications"
    case clubTaskPanel = "/_v2/club/task/panel"
    case clubCard = "/_v2/club/card"
    case clubMembers = "/_v2/club/members"
    case clubMemberCard = "/_v2/club/memberCard"
    case itemMarkRead = "/_v2/item/markRead"
    case vehicleMarkRead = "/_v2/vehicle/markRead"
    case itemOps = "/_v2/item/ops"
    case partyMusicLike = "/_v2/party/music/like"
    case partyMusicRemoveLocalMusic = "/_v2/party/music/removeLocalMusic"
    case partyRoomRemoveKickOutBlacklist = "/_v2/party/room/removeKickOutBlacklist"
    case partyEventUnsubscribe = "/_v2/party/event/unsubscribe"
    case partyUserWearMedal = "/_v2/party/user/wearMedal"
    case partyRoomEditAnnouncement = "/_v2/party/room/editAnnouncement"
    case partyRoomSetBgImages = "/_v2/party/room/setBgImages"
    case partyRoomInviteUserRoom = "/_v2/party/room/inviteUserRoom"
    case partyRoomOpenEffect = "/_v2/party/room/openEffect"
    case mountQuickConfig = "/_v2/mount/quick/config"
    case partyMsgDelete = "/_v2/party/msg/delete"
    case partyEventShare = "/_v2/party/event/share"
    case partyEventCreate = "/_v2/party/event/create"
    case partyEventEdit = "/_v2/party/event/edit"
    case partyEventCancel = "/_v2/party/event/cancel"
    case partyEventSubscribe = "/_v2/party/event/subscribe"
    case clubApply = "/_v2/club/apply"
    case clubExitRequest = "/_v2/club/exit/request"
    case partyRoomCreate = "/_v2/party/room/create"
    case partyRoomUpdateRoom = "/_v2/party/room/updateRoom"
    case partyRoomLockRoom = "/_v2/party/room/lockRoom"
    case partyMusicPlay = "/_v2/party/music/play"
    case partyMusicUpdate = "/_v2/party/music/update"
    case partyMusicEnableMusic = "/_v2/party/music/enableMusic"
    case partyRoomUpdateOnSeatEnable = "/_v2/party/room/updateOnSeatEnable"
    case partySeatCloseHostSeat = "/_v2/party/seat/closeHostSeat"
    case partySeatGiveUpQueueSeat = "/_v2/party/seat/giveUpQueueSeat"
    case partySeatLockSeat = "/_v2/party/seat/lockSeat"
    case partySeatRefuseQueueSeat = "/_v2/party/seat/refuseQueueSeat"
    case partySeatAgreeSeat = "/_v2/party/seat/agreeSeat"
    case partySeatDownSeat = "/_v2/party/seat/downSeat"
    case partySeatHoldSeat = "/_v2/party/seat/holdSeat"
    case partySeatOnSeat = "/_v2/party/seat/onSeat"
    case partySeatProhibitSeat = "/_v2/party/seat/prohibitSeat"
    case partySeatUpdateMedia = "/_v2/party/seat/updateMedia"
    case partyRoomEnter = "/_v2/party/room/enter"
    case partyRoomExitRoom = "/_v2/party/room/exitRoom"
    case partyRoomKickOutRoom = "/_v2/party/room/kickOutRoom"
    case partyRoomSetAdmin = "/_v2/party/room/setAdmin"
    case partySeatExchangeSeat = "/_v2/party/seat/exchangeSeat"
    case partySeatInviteOnSeat = "/_v2/party/seat/inviteOnSeat"
    case partySeatRespondInvite = "/_v2/party/seat/respondInvite"
    case partySeatSetHostSeat = "/_v2/party/seat/setHostSeat"
    case partySeatSwitchRoomTemp = "/_v2/party/seat/switchRoomTemp"
    case gemExchangeDiamond = "/_v2/gem/exchangeDiamond"
    case itemShopPurchase = "/_v2/itemShop/purchase"
    case partyBulletSend = "/_v2/party/bullet/send"
    case partyGiftSendGiftFromBackpack = "/_v2/party/gift/sendGiftFromBackpack"
    case partyGiftSendGift = "/_v2/party/gift/sendGift"
    case partyBattleTemplates = "/_v2/party/battle/templates"
    case partyBattleSettlement = "/_v2/party/battle/settlement"
    case partyBattleApplications = "/_v2/party/battle/applications"
    case partyBattleState = "/_v2/party/battle/state"
    case partyBattleStart = "/_v2/party/battle/start"
    case partyBattleStartNow = "/_v2/party/battle/startNow"
    case partyBattleForceEnd = "/_v2/party/battle/forceEnd"
    case partyBattleApproveApply = "/_v2/party/battle/approveApply"
    case partyProgramList = "/_v2/party/program/list"
    case partyProgramPerformers = "/_v2/party/program/performers"
    case partyProgramCreate = "/_v2/party/program/create"
    case partyProgramUpdate = "/_v2/party/program/update"
    case partyProgramDelete = "/_v2/party/program/delete"
    case partyProgramSetEnabled = "/_v2/party/program/setEnabled"
    case partyProgramWant = "/_v2/party/program/want"
    case partyProgramRead = "/_v2/party/program/read"
    case partyProgramSponsorStatus = "/_v2/party/program/sponsorStatus"
    case payRechargeList = "/_v2/pay/rechargeList"
    case payCreateOrder = "/_v2/pay/createOrder"
    case payOrderStatus = "/_v2/pay/orderStatus"
    case payVerifyIosPurchase = "/_v2/pay/verifyIosPurchase"
    case payCommonRecharge = "/_v2/pay/commonRecharge"
    case payPartyRoomRecharge = "/_v2/pay/partyRoomRecharge"
    case rechargeIncentiveInfo = "/_v2/rechargeIncentive/info"
    case rechargeIncentiveClaim = "/_v2/rechargeIncentive/claim"
    case firstPackGetEntryInfo = "/_v2/firstPack/getEntryInfo"
    case firstPackClaim = "/_v2/firstPack/claim"
    case rebateHasUnclaimed = "/_v2/rebate/hasUnclaimed"
    case rebateInvestPlans = "/_v2/rebate/investPlans"
    case rebateClaim = "/_v2/rebate/claim"
    case rebateRebateHistory = "/_v2/rebate/rebateHistory"
    case rebateToday = "/_v2/rebate/today"
    case rebatePlans = "/_v2/rebate/plans"
    case rebateHistory = "/_v2/rebate/history"
    case rocketState = "/_v2/rocket/state"
    case rocketGiftPanel = "/_v2/rocket/giftPanel"
    case rocketClaimList = "/_v2/rocket/claim/list"
    case rocketClaimEligibility = "/_v2/rocket/claim/eligibility"
    case rocketClaim = "/_v2/rocket/claim"
    case taskMarquee = "/_v2/task/marquee"
    case taskReportPublicChat = "/_v2/task/reportPublicChat"
    case taskReportPartyPublicChat = "/_v2/task/reportPartyPublicChat"
    case taskSupportPoolLiveRoom = "/_v2/task/supportPoolLiveRoom"
    case taskPartyRoom = "/_v2/task/partyRoom"
    case popupMergeAllPopupV2 = "/_v2/popup/mergeAllPopupV2"
    case userInfo = "/_v2/user/info"
    case userUpdate = "/_v2/user/update"
    case userOssParam = "/_v2/user/ossParam"
    case userRelations = "/_v2/user/relations"
    case userFollowUser = "/_v2/user/followUser"
    case userFollowAnchorsOnline = "/_v2/user/follow/anchors-online"
    case userCustomerService = "/_v2/user/customer-service"
    case userCustomerProblems = "/_v2/user/customer/problems"
    case userLevelInfo = "/_v2/user/levelInfo"
    case userPersonalCard = "/_v2/user/personalCard"
    case taskList = "/_v2/task/list"
    case taskClaim = "/_v2/task/claim"
    case userFollowAnchorsLive = "/_v2/user/follow/anchors-live"
    case userBlockAdd = "/_v2/user/block/add"
    case userBlockRemove = "/_v2/user/block/remove"
    case userBlockList = "/_v2/user/block/list"
    case userBlockIds = "/_v2/user/block/ids"
    case userBlockStatus = "/_v2/user/block/status"
    case userBlockAnchorCheck = "/_v2/user/block/anchor-check"
    case userBlockSelfCheck = "/_v2/user/block/self-check"
    case userProfile = "/_v2/user/profile"
    case userGiftWall = "/_v2/user/giftWall"
    case userReportContact = "/_v2/user/reportContact"
    case userMedalSummary = "/_v2/user/medal/summary"
    case userMedalWall = "/_v2/user/medal/wall"
    case userMedalDetail = "/_v2/user/medal/detail"
    case userMedalProgress = "/_v2/user/medal/progress"
    case userMedalWearEquip = "/_v2/user/medal/wear/equip"
    case userMedalWearUnequip = "/_v2/user/medal/wear/unequip"
    case userMedalWearReplace = "/_v2/user/medal/wear/replace"
    case userMedalWearSwap = "/_v2/user/medal/wear/swap"
    case inviteFissionDisplayConfig = "/_v2/invite/fission/displayConfig"
    case inviteFissionMyCode = "/_v2/invite/fission/myCode"
    case inviteFissionMyInvitees = "/_v2/invite/fission/myInvitees"
    case inviteFissionMarquee = "/_v2/invite/fission/marquee"
    case inviteFissionLeaderboard = "/_v2/invite/fission/leaderboard"
    case inviteFissionBindInfo = "/_v2/invite/fission/bindInfo"
    case inviteFissionBind = "/_v2/invite/fission/bind"
    case userLevelDetail = "/_v2/user/level/detail"
    case userLevelBenefitClaim = "/_v2/user/level/benefit/claim"
    case userAccountInfoSend = "/_v2/user/account/info/send"
    case userAccountInfoBind = "/_v2/user/account/info/bind"
    case vipInfo = "/_v2/vip/info"
    case vipPackages = "/_v2/vip/packages"
    case walletDiamondFlowList = "/_v2/wallet/diamond/flow/list"

    var method: String {
        return "POST"
    }

    func accepts(_ fields: [String: Any]) -> Bool {
        let keys = Set(fields.keys)
        switch self {
        case .anchorDetail,
             .userBlockStatus,
             .userBlockAnchorCheck,
             .userBlockSelfCheck:
            return keys.isSubset(of: ["userId", "yxAccid"])
        case .anchorBatchQueryYxStat:
            return keys.isSubset(of: ["yxAccIds"])
        case .anchorBatchQueryYxStatByUid:
            return keys.isSubset(of: ["userIds"])
        case .authTokenRefresh:
            return keys.isSubset(of: ["refreshToken"]) && ["refreshToken"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .authLogout,
             .authAccountDelete,
             .checkinDetail,
             .checkinPerform,
             .checkinBonusPerform,
             .configEntry,
             .configSysParams,
             .cpConfig,
             .diamondGiftTierConfig,
             .discoverRtcUserToken,
             .discoverLiveGiftList,
             .momentsPublishConfig,
             .discoverLiveActivityPanel,
             .discoverLiveActivityConfig,
             .feedbackGetFeedbackType,
             .giftBackpackHasItems,
             .giftGiftDelivery,
             .guardianActiveLevels,
             .homeTags,
             .imPublicChatroomId,
             .imBreakIce,
             .imConnectionList,
             .imLiveList,
             .customerServiceChannel,
             .customerServiceTicketsPendingRating,
             .luckyBoxList,
             .partyRoomLanguageList,
             .partyRoomGetRoomTypeList,
             .partyRoomGetPartyBaseConfig,
             .partyRoomGetCreateRoomConditions,
             .partyBulletConfig,
             .partyRoomRankGetTop3RanksAvatar,
             .partyRoomGetMyRoomAndFamilyInfo,
             .partyRoomTop1RoomId,
             .partyRoomHomeBannerList,
             .partyRoomGetPartyRoomEmojis,
             .partyRoomV2GetBgImages,
             .itemRedDot,
             .weeklyStarGiftRack,
             .partyEventCreateConfig,
             .vehicleUnread,
             .clubMyApplications,
             .itemMarkRead,
             .vehicleMarkRead,
             .partyBattleTemplates,
             .payRechargeList,
             .payCommonRecharge,
             .rechargeIncentiveInfo,
             .rebateHasUnclaimed,
             .rebateClaim,
             .rebateRebateHistory,
             .rebateToday,
             .rebatePlans,
             .taskMarquee,
             .taskSupportPoolLiveRoom,
             .taskPartyRoom,
             .popupMergeAllPopupV2,
             .userInfo,
             .userOssParam,
             .userFollowAnchorsOnline,
             .userCustomerService,
             .userCustomerProblems,
             .userLevelInfo,
             .taskList,
             .userBlockIds,
             .inviteFissionDisplayConfig,
             .inviteFissionMyCode,
             .inviteFissionMyInvitees,
             .inviteFissionMarquee,
             .inviteFissionLeaderboard,
             .inviteFissionBindInfo,
             .userLevelDetail,
             .vipInfo,
             .vipPackages:
            return keys.isEmpty
        case .authAppleLogin:
            return keys.isSubset(of: ["identityToken", "rawNonce", "appleUserId", "nickname", "adId", "adjustInviteCode"]) && ["identityToken", "rawNonce"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .authEmailLogin:
            return keys.isSubset(of: ["email", "password", "adId", "adjustInviteCode"]) && ["email", "password"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .configOpen:
            return keys.isSubset(of: ["useSimCard", "networkOperator", "useVpn", "useProxy", "language", "debug", "otherAppNames", "timezone", "keyboards", "channel", "ajResult", "adId"])
        case .configQueryByKeys:
            return keys.isSubset(of: ["keys"]) && ["keys"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .cpSpace:
            return keys.isSubset(of: ["targetUserId", "previewSize"]) && ["targetUserId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .cpList:
            return keys.isSubset(of: ["targetUserId", "pageNum", "pageSize"]) && ["targetUserId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .cpDetail:
            return keys.isSubset(of: ["relationId", "userId", "anchorId"])
        case .cpSpaceSwitch:
            return keys.isSubset(of: ["visible"]) && ["visible"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .diamondGiftRoomCurrent,
             .discoverLiveRtcToken,
             .discoverLiveWishlist,
             .discoverLiveAudience,
             .discoverLiveGiftTip,
             .partyRoomGetAnnouncement,
             .partySeatList,
             .partyMusicSettings,
             .partyRoomGetUserTaskPopInfo,
             .partyRoomGetKickOutBlacklist,
             .partyRoomGetRoomBgImage,
             .partyBattleApplications,
             .partyBattleState,
             .partyProgramPerformers:
            return keys.isSubset(of: ["roomId"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .diamondGiftSend:
            return keys.isSubset(of: ["roomId", "tierId", "giftCount", "warmupMode"]) && ["roomId", "tierId", "giftCount"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .diamondGiftClaim,
             .diamondGiftDetail,
             .diamondGiftWinners:
            return keys.isSubset(of: ["giftId"]) && ["giftId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverLiveList:
            return keys.isSubset(of: ["currentPage", "pageSize", "keyword", "ids", "isMiddleEast", "ignoreAnchorIds", "countryIds"])
        case .discoverLiveRoomGet,
             .partyRoomOpenEffect:
            return keys.isSubset(of: ["type", "roomId"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverLiveOpenEffect:
            return keys.isSubset(of: ["anchorUserId"]) && ["anchorUserId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverLivePkDetail:
            return keys.isSubset(of: ["roomId", "pkId"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverLiveGiftSend:
            return keys.isSubset(of: ["roomId", "anchorYxAccid", "giftId", "num", "pkState"]) && ["roomId", "anchorYxAccid", "giftId", "num"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverImGiftSend:
            return keys.isSubset(of: ["yxAccid", "giftId", "num", "channelId", "tempId", "pkState", "isFirst", "isPay"]) && ["yxAccid", "giftId", "num"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverLiveRank:
            return keys.isSubset(of: ["roomId", "rankType"]) && ["roomId", "rankType"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverHomeRank,
             .discoverUserRank:
            return keys.isSubset(of: ["boardType", "period"]) && ["boardType", "period"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverAnchorOnline,
             .discoverAnchorLive:
            return keys.isSubset(of: ["tagId", "awardId", "currentPage", "pageSize", "onlineStatus", "countryIds", "isFollow", "isInviteVersion", "inviterId"])
        case .discoverSearch,
             .discoverSearchRecommend:
            return keys.isSubset(of: ["condition", "pageNum", "pageSize", "type"])
        case .discoverCountry:
            return keys.isSubset(of: ["type"])
        case .discoverLivePool:
            return keys.isSubset(of: ["currentPage", "pageSize", "ids", "ignoreAnchorIds", "isMiddleEast", "countryIds"])
        case .discoverLivePkRank:
            return keys.isSubset(of: ["pkId", "anchorId"]) && ["pkId", "anchorId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .momentsLike:
            return keys.isSubset(of: ["id", "optionType"]) && ["id", "optionType"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .momentsGetComments:
            return keys.isSubset(of: ["friendsCircleId", "currentPage", "pageSize"]) && ["friendsCircleId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .momentsComment:
            return keys.isSubset(of: ["friendsCircleId", "commentContent", "parentCommentId"]) && ["friendsCircleId", "commentContent"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .momentsCreate:
            return keys.isSubset(of: ["textContent", "imgUrls", "displayRange"]) && ["textContent"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverAnchorFollow,
             .userFollowAnchorsLive,
             .userBlockList:
            return keys.isSubset(of: ["currentPage", "pageSize"])
        case .discoverAnchorNew:
            return keys.isSubset(of: ["currentPage", "pageSize", "countryIds"])
        case .momentsImgCheck:
            return keys.isSubset(of: ["imgUrls"])
        case .discoverLiveReceiveRank:
            return keys.isSubset(of: ["rankType", "anchorUserId"]) && ["rankType", "anchorUserId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverLiveContributionRank:
            return keys.isSubset(of: ["anchorId", "roomId"]) && ["anchorId", "roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverLiveGiftRecord:
            return keys.isSubset(of: ["roomId", "currentPage", "pageSize"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverLiveWishTop6:
            return keys.isSubset(of: ["roomId", "anchorId"]) && ["roomId", "anchorId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverLiveWishRate:
            return keys.isSubset(of: ["roomId", "rating"]) && ["roomId", "rating"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .discoverLiveLuckyWhisper,
             .partyGiftQuickGiftList:
            return keys.isSubset(of: ["roomId"])
        case .discoverLiveRoomRecommend,
             .guardianMyStatus,
             .guardianAnchorData:
            return keys.isSubset(of: ["anchorId"]) && ["anchorId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .feedbackSave:
            return keys.isSubset(of: ["feedbackType", "targetUserId", "roomId", "suggestion", "email", "pics"]) && ["feedbackType"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .feedbackMyList:
            return keys.isSubset(of: ["language", "page", "size"])
        case .giftBackpackList:
            return keys.isSubset(of: ["scene", "page", "pageSize"])
        case .giftBackpackSend:
            return keys.isSubset(of: ["yxAccidList", "giftId", "num", "scene", "liveRoomId", "channelId", "tempId", "unlockType", "pkState"]) && ["yxAccidList", "giftId", "num", "scene"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .giftBackpackSendBatch:
            return keys.isSubset(of: ["items", "yxAccidList", "scene", "liveRoomId", "channelId", "tempId", "unlockType", "pkState"]) && ["items", "yxAccidList", "scene"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .giftListV4,
             .giftListV3:
            return keys.isSubset(of: ["scene", "anchorId", "roomTempLevel"]) && ["scene"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .giftMuseum:
            return keys.isSubset(of: ["anchorId", "type"]) && ["anchorId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .guardianPanel:
            return keys.isSubset(of: ["anchorId", "source"]) && ["anchorId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .guardianPurchase:
            return keys.isSubset(of: ["anchorId", "levelCode", "durationDays"]) && ["anchorId", "levelCode", "durationDays"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .guardianList:
            return keys.isSubset(of: ["anchorId", "pageNum", "pageSize"]) && ["anchorId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .guardianLevelPrivilege:
            return keys.isSubset(of: ["levelCode"]) && ["levelCode"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .guardianChatBubble:
            return keys.isSubset(of: ["scene", "targetUserId"]) && ["scene"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .guardianDisplay:
            return keys.isSubset(of: ["anchorId", "displayFlag"]) && ["anchorId", "displayFlag"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .homeBannerList:
            return keys.isSubset(of: ["types"]) && ["types"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .imPrivateCheck:
            return keys.isSubset(of: ["privateIds"]) && ["privateIds"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .customerServiceTicketsRating:
            return keys.isSubset(of: ["ticketId"]) && ["ticketId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .customerServiceTicketsRatingSubmit:
            return keys.isSubset(of: ["ticketId", "score", "reason"]) && ["ticketId", "score"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .liveRoomStatus:
            return keys.isSubset(of: ["channelId"]) && ["channelId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .luckyBoxClaim:
            return keys.isSubset(of: ["boxId"]) && ["boxId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyEventList,
             .partyEventMyCreated,
             .partyEventMySubscribed,
             .rebateHistory:
            return keys.isSubset(of: ["page", "size"])
        case .luckySlotsRecommendAnchors:
            return keys.isSubset(of: ["limit"])
        case .momentsFeed:
            return keys.isSubset(of: ["cursorId", "size"])
        case .momentsQueryList:
            return keys.isSubset(of: ["officalType", "keyword", "currentPage", "pageSize", "onlyImgFlag", "friendsCircleType"]) && ["officalType"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .momentsDetail,
             .momentsDelete:
            return keys.isSubset(of: ["id"]) && ["id"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomGetRoomTempList:
            return keys.isSubset(of: ["type"]) && ["type"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomGetQuickPhrases:
            return keys.isSubset(of: ["audienceType"])
        case .partySeatGetQueueSeatList:
            return keys.isSubset(of: ["roomId", "pageSize", "offset"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyMusicList:
            return keys.isSubset(of: ["musicType", "pageSize", "offset"]) && ["musicType"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomRankGetCharmRanks,
             .partyRoomRankGetUserRichRanks:
            return keys.isSubset(of: ["rankType"]) && ["rankType"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomRankGetPartyRichRanks,
             .partyRoomRankGetRoomRanks:
            return keys.isSubset(of: ["rankType", "periodType"]) && ["rankType"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomRankGetContributionRanks,
             .partyRoomRankGetHonorRanks:
            return keys.isSubset(of: ["rankType", "roomId", "periodType"]) && ["rankType", "roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomList:
            return keys.isSubset(of: ["pageSize", "offset", "languageCode", "snapshotId", "queryParam", "version"])
        case .partyRoomRecentList,
             .partyRoomFollowedList,
             .partyRoomGetBgImages:
            return keys.isSubset(of: ["pageSize", "offset"])
        case .partyRoomGetViewers:
            return keys.isSubset(of: ["roomId", "pageSize", "offset", "type"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomGetRecommendInviteList:
            return keys.isSubset(of: ["roomId", "pageSize", "offset", "isHostSeat"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomGetRoomInfoCard:
            return keys.isSubset(of: ["userId", "roomId"]) && ["userId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomGetFollowInfoList:
            return keys.isSubset(of: ["followType", "pageIndex", "pageSize"])
        case .itemPage:
            return keys.isSubset(of: ["type", "pageIndex", "pageSize", "needTotalCount"])
        case .itemShopDetail,
             .itemShopGetItem:
            return keys.isSubset(of: ["shopConfigId"])
        case .activityGetActivityById:
            return keys.isSubset(of: ["id"])
        case .leaderboardGetRealTimeRanking:
            return keys.isSubset(of: ["subActivityId"]) && ["subActivityId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .leaderboardGetUserRanking:
            return keys.isSubset(of: ["subActivityId"])
        case .partyUserGet,
             .vehicleWall,
             .userPersonalCard,
             .userProfile:
            return keys.isSubset(of: ["userId"]) && ["userId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyUserPrivilegeList:
            return keys.isSubset(of: ["targetUserId", "type"]) && ["targetUserId", "type"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyUserVehicleCard:
            return keys.isSubset(of: ["targetUserId"]) && ["targetUserId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .gemExchangeRecord:
            return keys.isSubset(of: ["pageIndex", "pageSize", "offset"])
        case .partyGiftGetPartyRoomGift:
            return keys.isSubset(of: ["showType", "apiVersion", "roomId", "showMysteryBox"])
        case .partyEventDetail,
             .partyEventUnsubscribe,
             .partyEventCancel,
             .partyEventSubscribe:
            return keys.isSubset(of: ["eventId"]) && ["eventId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .clubTaskPanel:
            return keys.isSubset(of: ["clubId", "imTeamId"])
        case .clubCard:
            return keys.isSubset(of: ["clubId", "imTeamId", "ownerUserId"])
        case .clubMembers:
            return keys.isSubset(of: ["clubId", "imTeamId", "page", "size"])
        case .clubMemberCard:
            return keys.isSubset(of: ["userId", "yxAccid", "clubId", "imTeamId"])
        case .itemOps:
            return keys.isSubset(of: ["type", "id"]) && ["type", "id"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyMusicLike:
            return keys.isSubset(of: ["songId", "type", "musicType"]) && ["songId", "type"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyMusicRemoveLocalMusic:
            return keys.isSubset(of: ["musicIdList"]) && ["musicIdList"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomRemoveKickOutBlacklist:
            return keys.isSubset(of: ["roomId", "targetUserId"]) && ["roomId", "targetUserId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyUserWearMedal:
            return keys.isSubset(of: ["medalIds", "wearStatus"]) && ["wearStatus"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomEditAnnouncement:
            return keys.isSubset(of: ["roomId", "announcement"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomSetBgImages:
            return keys.isSubset(of: ["roomId", "bgImgId"]) && ["roomId", "bgImgId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomInviteUserRoom:
            return keys.isSubset(of: ["inviteYxAccIds", "roomId"]) && ["inviteYxAccIds", "roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .mountQuickConfig:
            return keys.isSubset(of: ["yxRoomId"])
        case .partyMsgDelete:
            return keys.isSubset(of: ["roomId", "msgIdServer", "msgTimetag", "fromAccid"]) && ["roomId", "msgIdServer", "msgTimetag", "fromAccid"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyEventShare:
            return keys.isSubset(of: ["eventId", "inviteYxAccIds"]) && ["eventId", "inviteYxAccIds"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyEventCreate:
            return keys.isSubset(of: ["partyRoomId", "title", "description", "coverUrl", "startTimeMs", "endTimeMs"]) && ["partyRoomId", "title", "coverUrl", "startTimeMs", "endTimeMs"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyEventEdit:
            return keys.isSubset(of: ["eventId", "title", "description", "coverUrl", "startTimeMs", "endTimeMs"]) && ["eventId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .clubApply,
             .clubExitRequest:
            return keys.isSubset(of: ["clubId"]) && ["clubId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomCreate:
            return keys.isSubset(of: ["roomName", "roomAvatar", "greetingMessage", "roomLanguage", "roomTempId", "roomType", "bgImgId"]) && ["roomName", "greetingMessage", "roomLanguage"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomUpdateRoom:
            return keys.isSubset(of: ["roomId", "roomName", "greetingMessage", "roomLanguage", "roomAvatar", "roomType"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomLockRoom:
            return keys.isSubset(of: ["roomId", "lockRoomFlag", "password"]) && ["roomId", "lockRoomFlag"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyMusicPlay:
            return keys.isSubset(of: ["songId", "roomId", "musicType", "playMode", "volume", "actionType"]) && ["roomId", "actionType"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyMusicUpdate:
            return keys.isSubset(of: ["roomId", "songId", "volume", "playMode", "playStatus"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyMusicEnableMusic:
            return keys.isSubset(of: ["roomId", "isEnable", "yxRoomId"]) && ["roomId", "isEnable", "yxRoomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomUpdateOnSeatEnable:
            return keys.isSubset(of: ["roomId", "enable"]) && ["roomId", "enable"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partySeatCloseHostSeat:
            return keys.isSubset(of: ["roomId", "yxRoomId", "seatIndex", "roomTempId"]) && ["roomId", "yxRoomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partySeatGiveUpQueueSeat:
            return keys.isSubset(of: ["roomId", "yxRoomId"]) && ["roomId", "yxRoomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partySeatLockSeat,
             .partySeatProhibitSeat:
            return keys.isSubset(of: ["roomId", "seatIndex", "yxRoomId", "operatorType", "roomTempId"]) && ["roomId", "seatIndex", "yxRoomId", "operatorType"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partySeatRefuseQueueSeat:
            return keys.isSubset(of: ["roomId", "targetUserId", "yxRoomId"]) && ["roomId", "targetUserId", "yxRoomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partySeatAgreeSeat,
             .partySeatHoldSeat:
            return keys.isSubset(of: ["roomId", "seatIndex", "targetUserId", "operatorType", "yxRoomId", "roomTempId"]) && ["roomId", "seatIndex", "targetUserId", "operatorType", "yxRoomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partySeatDownSeat,
             .partySeatOnSeat:
            return keys.isSubset(of: ["roomId", "seatIndex", "yxRoomId", "isSelf", "roomTempId", "isAdmin"]) && ["roomId", "seatIndex", "yxRoomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partySeatUpdateMedia:
            return keys.isSubset(of: ["roomId", "seatIndex", "type", "enable", "yxRoomId"]) && ["roomId", "seatIndex", "type", "enable", "yxRoomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomEnter:
            return keys.isSubset(of: ["roomId", "password", "roomTempId", "isAnchor"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomExitRoom:
            return keys.isSubset(of: ["roomId", "seatIndex", "yxRoomId"]) && ["roomId", "seatIndex", "yxRoomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomKickOutRoom:
            return keys.isSubset(of: ["roomId", "seatIndex", "targetUserId", "yxRoomId", "banType"]) && ["roomId", "seatIndex", "targetUserId", "yxRoomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyRoomSetAdmin:
            return keys.isSubset(of: ["roomId", "userId", "operationType"]) && ["roomId", "userId", "operationType"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partySeatExchangeSeat:
            return keys.isSubset(of: ["roomId", "seatIndex", "yxRoomId", "operatorType", "seatType", "roomTempId"]) && ["roomId", "seatIndex", "yxRoomId", "operatorType", "seatType", "roomTempId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partySeatInviteOnSeat:
            return keys.isSubset(of: ["roomId", "seatIndex", "targetUserId", "operatorType", "yxRoomId", "roomTempId"]) && ["roomId", "seatIndex", "targetUserId", "operatorType", "yxRoomId", "roomTempId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partySeatRespondInvite:
            return keys.isSubset(of: ["roomId", "yxRoomId", "seatIndex", "inviteId", "action", "roomTempId"]) && ["roomId", "yxRoomId", "seatIndex", "inviteId", "action"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partySeatSetHostSeat:
            return keys.isSubset(of: ["roomId", "seatIndex", "yxRoomId", "roomTempId"]) && ["roomId", "seatIndex", "yxRoomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partySeatSwitchRoomTemp:
            return keys.isSubset(of: ["roomId", "yxRoomId", "roomTempId", "oldTempId"]) && ["roomId", "yxRoomId", "roomTempId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .gemExchangeDiamond:
            return keys.isSubset(of: ["gemNum"]) && ["gemNum"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .itemShopPurchase:
            return keys.isSubset(of: ["shopConfigId", "skuId", "quantity"]) && ["shopConfigId", "skuId", "quantity"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyBulletSend:
            return keys.isSubset(of: ["roomId", "content", "bulletScope", "originBillId", "yxRoomId", "hostUserId"]) && ["roomId", "content", "bulletScope", "yxRoomId", "hostUserId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyGiftSendGiftFromBackpack:
            return keys.isSubset(of: ["giftId", "num", "yxAccidList", "roomId"]) && ["giftId", "num", "yxAccidList", "roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyGiftSendGift:
            return keys.isSubset(of: ["yxAccidList", "giftId", "num", "scene", "roomId", "hitTargetUserId", "hitTargetYxAccid"]) && ["yxAccidList", "giftId", "num", "roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyBattleSettlement,
             .partyBattleStartNow,
             .partyBattleForceEnd:
            return keys.isSubset(of: ["pkId"]) && ["pkId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyBattleStart:
            return keys.isSubset(of: ["roomId", "templateId", "durationSec", "hostInitialTeam"]) && ["roomId", "templateId", "durationSec"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyBattleApproveApply:
            return keys.isSubset(of: ["pkId", "applyId", "approve"]) && ["pkId", "applyId", "approve"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyProgramList:
            return keys.isSubset(of: ["roomId", "mode"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyProgramCreate:
            return keys.isSubset(of: ["roomId", "programName", "performerId", "requestId", "mode"]) && ["roomId", "programName", "performerId", "requestId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyProgramUpdate:
            return keys.isSubset(of: ["roomId", "programId", "programName", "performerId", "expectedEditVersion", "mode"]) && ["roomId", "programId", "programName", "performerId", "expectedEditVersion"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyProgramDelete:
            return keys.isSubset(of: ["roomId", "programId", "expectedEditVersion", "mode"]) && ["roomId", "programId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyProgramSetEnabled:
            return keys.isSubset(of: ["roomId", "enabled", "expectedRoomRevision", "mode"]) && ["roomId", "enabled"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyProgramWant:
            return keys.isSubset(of: ["roomId", "programId", "mode"]) && ["roomId", "programId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyProgramRead:
            return keys.isSubset(of: ["roomId", "seenCreationVersion", "mode"]) && ["roomId", "seenCreationVersion"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .partyProgramSponsorStatus:
            return keys.isSubset(of: ["roomId", "requestId"]) && ["roomId", "requestId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .payCreateOrder:
            return keys.isSubset(of: ["vipFlag", "skuInfoId", "productId", "paymentMethodType", "showType"]) && ["vipFlag", "skuInfoId", "productId", "paymentMethodType"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .payOrderStatus:
            return keys.isSubset(of: ["orderCode"]) && ["orderCode"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .payVerifyIosPurchase:
            return keys.isSubset(of: ["transactionId", "payload", "callbackResult"]) && ["transactionId", "payload", "callbackResult"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .payPartyRoomRecharge:
            return keys.isSubset(of: ["roomTempLevel"])
        case .rechargeIncentiveClaim:
            return keys.isSubset(of: ["recordId"]) && ["recordId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .firstPackGetEntryInfo:
            return keys.isSubset(of: ["source"])
        case .firstPackClaim:
            return keys.isSubset(of: ["rewardDay", "source"]) && ["rewardDay"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .rebateInvestPlans:
            return keys.isSubset(of: ["searchValue"])
        case .rocketState,
             .rocketClaimList:
            return keys.isSubset(of: ["roomId", "roomType"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .rocketGiftPanel:
            return keys.isSubset(of: ["roomType", "roomId"])
        case .rocketClaimEligibility:
            return keys.isSubset(of: ["roomId", "periodNo", "roomType"]) && ["roomId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .rocketClaim:
            return keys.isSubset(of: ["claimId"]) && ["claimId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .taskReportPublicChat,
             .taskReportPartyPublicChat:
            return keys.isSubset(of: ["content"]) && ["content"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .userUpdate:
            return keys.isSubset(of: ["countryId", "nickname", "signature", "gender", "birthday", "icon"])
        case .userRelations:
            return keys.isSubset(of: ["currentPage", "pageSize", "type"]) && ["type"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .userFollowUser:
            return keys.isSubset(of: ["followUserId", "followType"]) && ["followUserId", "followType"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .taskClaim:
            return keys.isSubset(of: ["taskCode"]) && ["taskCode"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .userBlockAdd,
             .userBlockRemove:
            return keys.isSubset(of: ["userId", "yxAccid", "type"])
        case .userGiftWall:
            return keys.isSubset(of: ["userId", "tab"]) && ["userId", "tab"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .userReportContact:
            return keys.isSubset(of: ["anchorId", "messageId"]) && ["anchorId", "messageId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .userMedalSummary,
             .userMedalWall:
            return keys.isSubset(of: ["userId"])
        case .userMedalDetail:
            return keys.isSubset(of: ["userId", "seriesId"]) && ["seriesId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .userMedalProgress:
            return keys.isSubset(of: ["seriesId"]) && ["seriesId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .userMedalWearEquip,
             .userMedalWearReplace,
             .userMedalWearSwap:
            return keys.isSubset(of: ["userMedalId", "slotNo"]) && ["userMedalId", "slotNo"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .userMedalWearUnequip:
            return keys.isSubset(of: ["slotNo"]) && ["slotNo"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .inviteFissionBind:
            return keys.isSubset(of: ["inviteCode"]) && ["inviteCode"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .userLevelBenefitClaim:
            return keys.isSubset(of: ["userLevel", "benefitType", "propId"]) && ["userLevel", "benefitType", "propId"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .userAccountInfoSend:
            return keys.isSubset(of: ["accountName", "accountType", "areaCode"]) && ["accountName", "accountType"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .userAccountInfoBind:
            return keys.isSubset(of: ["accountName", "accountType", "areaCode", "code"]) && ["accountName", "accountType", "code"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        case .walletDiamondFlowList:
            return keys.isSubset(of: ["pageNum", "pageSize"]) && ["pageNum", "pageSize"].allSatisfy { fields[$0] != nil && !(fields[$0] is NSNull) }
        }
    }
}

struct KakaV2Request: Sendable {
    let path: KakaV2Path
    let body: Data

    private init(_ path: KakaV2Path, _ fields: [String: Any?]) throws {
        self.path = path
        body = try KakaRemoteClient.json(fields.compactMapValues { $0 })
    }

    static func anchorDetail(userId: Int64? = nil, yxAccid: String? = nil) throws -> Self {
        try Self(.anchorDetail, ["userId": userId, "yxAccid": yxAccid])
    }

    static func anchorBatchQueryYxStat(yxAccIds: [String]? = nil) throws -> Self {
        try Self(.anchorBatchQueryYxStat, ["yxAccIds": yxAccIds])
    }

    static func anchorBatchQueryYxStatByUid(userIds: [Int64]? = nil) throws -> Self {
        try Self(.anchorBatchQueryYxStatByUid, ["userIds": userIds])
    }

    static func authTokenRefresh(refreshToken: String) throws -> Self {
        try Self(.authTokenRefresh, ["refreshToken": refreshToken])
    }

    static func authLogout() throws -> Self {
        try Self(.authLogout, [:])
    }

    static func authAppleLogin(identityToken: String,
        rawNonce: String,
        appleUserId: String? = nil,
        nickname: String? = nil,
        adId: String? = nil,
        adjustInviteCode: String? = nil) throws -> Self {
        try Self(.authAppleLogin, ["identityToken": identityToken,
            "rawNonce": rawNonce,
            "appleUserId": appleUserId,
            "nickname": nickname,
            "adId": adId,
            "adjustInviteCode": adjustInviteCode])
    }

    static func authEmailLogin(email: String,
        password: String,
        adId: String? = nil,
        adjustInviteCode: String? = nil) throws -> Self {
        try Self(.authEmailLogin, ["email": email,
            "password": password,
            "adId": adId,
            "adjustInviteCode": adjustInviteCode])
    }

    static func authAccountDelete() throws -> Self {
        try Self(.authAccountDelete, [:])
    }

    static func checkinDetail() throws -> Self {
        try Self(.checkinDetail, [:])
    }

    static func checkinPerform() throws -> Self {
        try Self(.checkinPerform, [:])
    }

    static func checkinBonusPerform() throws -> Self {
        try Self(.checkinBonusPerform, [:])
    }

    static func configOpen(useSimCard: Int? = nil,
        networkOperator: String? = nil,
        useVpn: Int? = nil,
        useProxy: Int? = nil,
        language: [String]? = nil,
        debug: Int? = nil,
        otherAppNames: [String]? = nil,
        timezone: String? = nil,
        keyboards: [String]? = nil,
        channel: String? = nil,
        ajResult: String? = nil,
        adId: String? = nil) throws -> Self {
        try Self(.configOpen, ["useSimCard": useSimCard,
            "networkOperator": networkOperator,
            "useVpn": useVpn,
            "useProxy": useProxy,
            "language": language,
            "debug": debug,
            "otherAppNames": otherAppNames,
            "timezone": timezone,
            "keyboards": keyboards,
            "channel": channel,
            "ajResult": ajResult,
            "adId": adId])
    }

    static func configEntry() throws -> Self {
        try Self(.configEntry, [:])
    }

    static func configSysParams() throws -> Self {
        try Self(.configSysParams, [:])
    }

    static func configQueryByKeys(keys: String) throws -> Self {
        try Self(.configQueryByKeys, ["keys": keys])
    }

    static func cpSpace(targetUserId: Int64, previewSize: Int? = nil) throws -> Self {
        try Self(.cpSpace, ["targetUserId": targetUserId, "previewSize": previewSize])
    }

    static func cpList(targetUserId: Int64, pageNum: Int? = nil, pageSize: Int? = nil) throws -> Self {
        try Self(.cpList, ["targetUserId": targetUserId, "pageNum": pageNum, "pageSize": pageSize])
    }

    static func cpDetail(relationId: Int64? = nil, userId: Int64? = nil, anchorId: Int64? = nil) throws -> Self {
        try Self(.cpDetail, ["relationId": relationId, "userId": userId, "anchorId": anchorId])
    }

    static func cpConfig() throws -> Self {
        try Self(.cpConfig, [:])
    }

    static func cpSpaceSwitch(visible: Bool) throws -> Self {
        try Self(.cpSpaceSwitch, ["visible": visible])
    }

    static func diamondGiftTierConfig() throws -> Self {
        try Self(.diamondGiftTierConfig, [:])
    }

    static func diamondGiftRoomCurrent(roomId: Int64) throws -> Self {
        try Self(.diamondGiftRoomCurrent, ["roomId": roomId])
    }

    static func diamondGiftSend(roomId: Int64,
        tierId: Int64,
        giftCount: Int,
        warmupMode: Int? = nil) throws -> Self {
        try Self(.diamondGiftSend, ["roomId": roomId,
            "tierId": tierId,
            "giftCount": giftCount,
            "warmupMode": warmupMode])
    }

    static func diamondGiftClaim(giftId: Int64) throws -> Self {
        try Self(.diamondGiftClaim, ["giftId": giftId])
    }

    static func diamondGiftDetail(giftId: Int64) throws -> Self {
        try Self(.diamondGiftDetail, ["giftId": giftId])
    }

    static func diamondGiftWinners(giftId: Int64) throws -> Self {
        try Self(.diamondGiftWinners, ["giftId": giftId])
    }

    static func discoverLiveList(currentPage: Int? = nil,
        pageSize: Int? = nil,
        keyword: String? = nil,
        ids: [Int64]? = nil,
        isMiddleEast: Bool? = nil,
        ignoreAnchorIds: [Int64]? = nil,
        countryIds: String? = nil) throws -> Self {
        try Self(.discoverLiveList, ["currentPage": currentPage,
            "pageSize": pageSize,
            "keyword": keyword,
            "ids": ids,
            "isMiddleEast": isMiddleEast,
            "ignoreAnchorIds": ignoreAnchorIds,
            "countryIds": countryIds])
    }

    static func discoverLiveRoomGet(type: Int? = nil, roomId: Int64) throws -> Self {
        try Self(.discoverLiveRoomGet, ["type": type, "roomId": roomId])
    }

    static func discoverLiveOpenEffect(anchorUserId: Int64) throws -> Self {
        try Self(.discoverLiveOpenEffect, ["anchorUserId": anchorUserId])
    }

    static func discoverLivePkDetail(roomId: Int64, pkId: String? = nil) throws -> Self {
        try Self(.discoverLivePkDetail, ["roomId": roomId, "pkId": pkId])
    }

    static func discoverLiveRtcToken(roomId: Int64) throws -> Self {
        try Self(.discoverLiveRtcToken, ["roomId": roomId])
    }

    static func discoverRtcUserToken() throws -> Self {
        try Self(.discoverRtcUserToken, [:])
    }

    static func discoverLiveGiftList() throws -> Self {
        try Self(.discoverLiveGiftList, [:])
    }

    static func discoverLiveGiftSend(roomId: Int64,
        anchorYxAccid: String,
        giftId: Int,
        num: Int,
        pkState: Int? = nil) throws -> Self {
        try Self(.discoverLiveGiftSend, ["roomId": roomId,
            "anchorYxAccid": anchorYxAccid,
            "giftId": giftId,
            "num": num,
            "pkState": pkState])
    }

    static func discoverImGiftSend(yxAccid: String,
        giftId: Int,
        num: Int,
        channelId: String? = nil,
        tempId: Int64? = nil,
        pkState: Int? = nil,
        isFirst: Int? = nil,
        isPay: Int? = nil) throws -> Self {
        try Self(.discoverImGiftSend, ["yxAccid": yxAccid,
            "giftId": giftId,
            "num": num,
            "channelId": channelId,
            "tempId": tempId,
            "pkState": pkState,
            "isFirst": isFirst,
            "isPay": isPay])
    }

    static func discoverLiveWishlist(roomId: Int64) throws -> Self {
        try Self(.discoverLiveWishlist, ["roomId": roomId])
    }

    static func discoverLiveRank(roomId: Int64, rankType: String) throws -> Self {
        try Self(.discoverLiveRank, ["roomId": roomId, "rankType": rankType])
    }

    static func discoverHomeRank(boardType: String, period: String) throws -> Self {
        try Self(.discoverHomeRank, ["boardType": boardType, "period": period])
    }

    static func discoverLiveAudience(roomId: Int64) throws -> Self {
        try Self(.discoverLiveAudience, ["roomId": roomId])
    }

    static func discoverAnchorOnline(tagId: Int64? = nil,
        awardId: Int64? = nil,
        currentPage: Int? = nil,
        pageSize: Int? = nil,
        onlineStatus: Int? = nil,
        countryIds: String? = nil,
        isFollow: Int? = nil,
        isInviteVersion: Int? = nil,
        inviterId: Int64? = nil) throws -> Self {
        try Self(.discoverAnchorOnline, ["tagId": tagId,
            "awardId": awardId,
            "currentPage": currentPage,
            "pageSize": pageSize,
            "onlineStatus": onlineStatus,
            "countryIds": countryIds,
            "isFollow": isFollow,
            "isInviteVersion": isInviteVersion,
            "inviterId": inviterId])
    }

    static func discoverAnchorLive(tagId: Int64? = nil,
        awardId: Int64? = nil,
        currentPage: Int? = nil,
        pageSize: Int? = nil,
        onlineStatus: Int? = nil,
        countryIds: String? = nil,
        isFollow: Int? = nil,
        isInviteVersion: Int? = nil,
        inviterId: Int64? = nil) throws -> Self {
        try Self(.discoverAnchorLive, ["tagId": tagId,
            "awardId": awardId,
            "currentPage": currentPage,
            "pageSize": pageSize,
            "onlineStatus": onlineStatus,
            "countryIds": countryIds,
            "isFollow": isFollow,
            "isInviteVersion": isInviteVersion,
            "inviterId": inviterId])
    }

    static func discoverSearch(condition: String? = nil,
        pageNum: Int? = nil,
        pageSize: Int? = nil,
        type: String? = nil) throws -> Self {
        try Self(.discoverSearch, ["condition": condition,
            "pageNum": pageNum,
            "pageSize": pageSize,
            "type": type])
    }

    static func discoverSearchRecommend(condition: String? = nil,
        pageNum: Int? = nil,
        pageSize: Int? = nil,
        type: String? = nil) throws -> Self {
        try Self(.discoverSearchRecommend, ["condition": condition,
            "pageNum": pageNum,
            "pageSize": pageSize,
            "type": type])
    }

    static func discoverCountry(type: Int? = nil) throws -> Self {
        try Self(.discoverCountry, ["type": type])
    }

    static func discoverLivePool(currentPage: Int? = nil,
        pageSize: Int? = nil,
        ids: [Int64]? = nil,
        ignoreAnchorIds: [Int64]? = nil,
        isMiddleEast: Bool? = nil,
        countryIds: String? = nil) throws -> Self {
        try Self(.discoverLivePool, ["currentPage": currentPage,
            "pageSize": pageSize,
            "ids": ids,
            "ignoreAnchorIds": ignoreAnchorIds,
            "isMiddleEast": isMiddleEast,
            "countryIds": countryIds])
    }

    static func discoverLivePkRank(pkId: String, anchorId: Int64) throws -> Self {
        try Self(.discoverLivePkRank, ["pkId": pkId, "anchorId": anchorId])
    }

    static func discoverUserRank(boardType: String, period: String) throws -> Self {
        try Self(.discoverUserRank, ["boardType": boardType, "period": period])
    }

    static func momentsLike(id: Int64, optionType: Int) throws -> Self {
        try Self(.momentsLike, ["id": id, "optionType": optionType])
    }

    static func momentsGetComments(friendsCircleId: Int64, currentPage: Int? = nil, pageSize: Int? = nil) throws -> Self {
        try Self(.momentsGetComments, ["friendsCircleId": friendsCircleId, "currentPage": currentPage, "pageSize": pageSize])
    }

    static func momentsComment(friendsCircleId: Int64, commentContent: String, parentCommentId: Int64? = nil) throws -> Self {
        try Self(.momentsComment, ["friendsCircleId": friendsCircleId, "commentContent": commentContent, "parentCommentId": parentCommentId])
    }

    static func momentsCreate(textContent: String, imgUrls: [String]? = nil, displayRange: Int? = nil) throws -> Self {
        try Self(.momentsCreate, ["textContent": textContent, "imgUrls": imgUrls, "displayRange": displayRange])
    }

    static func discoverAnchorFollow(currentPage: Int? = nil, pageSize: Int? = nil) throws -> Self {
        try Self(.discoverAnchorFollow, ["currentPage": currentPage, "pageSize": pageSize])
    }

    static func discoverAnchorNew(currentPage: Int? = nil, pageSize: Int? = nil, countryIds: String? = nil) throws -> Self {
        try Self(.discoverAnchorNew, ["currentPage": currentPage, "pageSize": pageSize, "countryIds": countryIds])
    }

    static func momentsImgCheck(imgUrls: [String]? = nil) throws -> Self {
        try Self(.momentsImgCheck, ["imgUrls": imgUrls])
    }

    static func momentsPublishConfig() throws -> Self {
        try Self(.momentsPublishConfig, [:])
    }

    static func discoverLiveReceiveRank(rankType: String, anchorUserId: Int64) throws -> Self {
        try Self(.discoverLiveReceiveRank, ["rankType": rankType, "anchorUserId": anchorUserId])
    }

    static func discoverLiveContributionRank(anchorId: Int64, roomId: Int64) throws -> Self {
        try Self(.discoverLiveContributionRank, ["anchorId": anchorId, "roomId": roomId])
    }

    static func discoverLiveGiftRecord(roomId: Int64, currentPage: Int? = nil, pageSize: Int? = nil) throws -> Self {
        try Self(.discoverLiveGiftRecord, ["roomId": roomId, "currentPage": currentPage, "pageSize": pageSize])
    }

    static func discoverLiveWishTop6(roomId: Int64, anchorId: Int64) throws -> Self {
        try Self(.discoverLiveWishTop6, ["roomId": roomId, "anchorId": anchorId])
    }

    static func discoverLiveWishRate(roomId: Int64, rating: Int) throws -> Self {
        try Self(.discoverLiveWishRate, ["roomId": roomId, "rating": rating])
    }

    static func discoverLiveActivityPanel() throws -> Self {
        try Self(.discoverLiveActivityPanel, [:])
    }

    static func discoverLiveActivityConfig() throws -> Self {
        try Self(.discoverLiveActivityConfig, [:])
    }

    static func discoverLiveGiftTip(roomId: Int64) throws -> Self {
        try Self(.discoverLiveGiftTip, ["roomId": roomId])
    }

    static func discoverLiveLuckyWhisper(roomId: Int64? = nil) throws -> Self {
        try Self(.discoverLiveLuckyWhisper, ["roomId": roomId])
    }

    static func discoverLiveRoomRecommend(anchorId: Int64) throws -> Self {
        try Self(.discoverLiveRoomRecommend, ["anchorId": anchorId])
    }

    static func feedbackSave(feedbackType: String,
        targetUserId: Int64? = nil,
        roomId: Int64? = nil,
        suggestion: String? = nil,
        email: String? = nil,
        pics: [String]? = nil) throws -> Self {
        try Self(.feedbackSave, ["feedbackType": feedbackType,
            "targetUserId": targetUserId,
            "roomId": roomId,
            "suggestion": suggestion,
            "email": email,
            "pics": pics])
    }

    static func feedbackGetFeedbackType() throws -> Self {
        try Self(.feedbackGetFeedbackType, [:])
    }

    static func feedbackMyList(language: String? = nil, page: Int? = nil, size: Int? = nil) throws -> Self {
        try Self(.feedbackMyList, ["language": language, "page": page, "size": size])
    }

    static func giftBackpackList(scene: String? = nil, page: Int? = nil, pageSize: Int? = nil) throws -> Self {
        try Self(.giftBackpackList, ["scene": scene, "page": page, "pageSize": pageSize])
    }

    static func giftBackpackSend(yxAccidList: [String],
        giftId: Int,
        num: Int,
        scene: String,
        liveRoomId: Int64? = nil,
        channelId: String? = nil,
        tempId: Int64? = nil,
        unlockType: Int? = nil,
        pkState: Int? = nil) throws -> Self {
        try Self(.giftBackpackSend, ["yxAccidList": yxAccidList,
            "giftId": giftId,
            "num": num,
            "scene": scene,
            "liveRoomId": liveRoomId,
            "channelId": channelId,
            "tempId": tempId,
            "unlockType": unlockType,
            "pkState": pkState])
    }

    struct GiftItem: Sendable {
        var giftId: Int
        var num: Int
        fileprivate var json: [String: Any] {
            let fields: [String: Any?] = ["giftId": giftId, "num": num]
            return fields.compactMapValues { $0 }
        }
    }

    static func giftBackpackSendBatch(items: [GiftItem],
        yxAccidList: [String],
        scene: String,
        liveRoomId: Int64? = nil,
        channelId: String? = nil,
        tempId: Int64? = nil,
        unlockType: Int? = nil,
        pkState: Int? = nil) throws -> Self {
        try Self(.giftBackpackSendBatch, ["items": items.map { $0.json },
            "yxAccidList": yxAccidList,
            "scene": scene,
            "liveRoomId": liveRoomId,
            "channelId": channelId,
            "tempId": tempId,
            "unlockType": unlockType,
            "pkState": pkState])
    }

    static func giftBackpackHasItems() throws -> Self {
        try Self(.giftBackpackHasItems, [:])
    }

    static func giftListV4(scene: String, anchorId: Int64? = nil, roomTempLevel: String? = nil) throws -> Self {
        try Self(.giftListV4, ["scene": scene, "anchorId": anchorId, "roomTempLevel": roomTempLevel])
    }

    static func giftListV3(scene: String, anchorId: Int64? = nil, roomTempLevel: String? = nil) throws -> Self {
        try Self(.giftListV3, ["scene": scene, "anchorId": anchorId, "roomTempLevel": roomTempLevel])
    }

    static func giftMuseum(anchorId: Int64, type: Int? = nil) throws -> Self {
        try Self(.giftMuseum, ["anchorId": anchorId, "type": type])
    }

    static func giftGiftDelivery() throws -> Self {
        try Self(.giftGiftDelivery, [:])
    }

    static func guardianPanel(anchorId: Int64, source: String? = nil) throws -> Self {
        try Self(.guardianPanel, ["anchorId": anchorId, "source": source])
    }

    static func guardianPurchase(anchorId: Int64, levelCode: Int, durationDays: Int) throws -> Self {
        try Self(.guardianPurchase, ["anchorId": anchorId, "levelCode": levelCode, "durationDays": durationDays])
    }

    static func guardianList(anchorId: Int64, pageNum: Int? = nil, pageSize: Int? = nil) throws -> Self {
        try Self(.guardianList, ["anchorId": anchorId, "pageNum": pageNum, "pageSize": pageSize])
    }

    static func guardianMyStatus(anchorId: Int64) throws -> Self {
        try Self(.guardianMyStatus, ["anchorId": anchorId])
    }

    static func guardianLevelPrivilege(levelCode: Int) throws -> Self {
        try Self(.guardianLevelPrivilege, ["levelCode": levelCode])
    }

    static func guardianChatBubble(scene: String, targetUserId: Int64? = nil) throws -> Self {
        try Self(.guardianChatBubble, ["scene": scene, "targetUserId": targetUserId])
    }

    static func guardianActiveLevels() throws -> Self {
        try Self(.guardianActiveLevels, [:])
    }

    static func guardianDisplay(anchorId: Int64, displayFlag: Int) throws -> Self {
        try Self(.guardianDisplay, ["anchorId": anchorId, "displayFlag": displayFlag])
    }

    static func guardianAnchorData(anchorId: Int64) throws -> Self {
        try Self(.guardianAnchorData, ["anchorId": anchorId])
    }

    static func homeBannerList(types: [Int]) throws -> Self {
        try Self(.homeBannerList, ["types": types])
    }

    static func homeTags() throws -> Self {
        try Self(.homeTags, [:])
    }

    static func imPublicChatroomId() throws -> Self {
        try Self(.imPublicChatroomId, [:])
    }

    static func imPrivateCheck(privateIds: [Int64]) throws -> Self {
        try Self(.imPrivateCheck, ["privateIds": privateIds])
    }

    static func imBreakIce() throws -> Self {
        try Self(.imBreakIce, [:])
    }

    static func imConnectionList() throws -> Self {
        try Self(.imConnectionList, [:])
    }

    static func imLiveList() throws -> Self {
        try Self(.imLiveList, [:])
    }

    static func customerServiceChannel() throws -> Self {
        try Self(.customerServiceChannel, [:])
    }

    static func customerServiceTicketsPendingRating() throws -> Self {
        try Self(.customerServiceTicketsPendingRating, [:])
    }

    static func customerServiceTicketsRating(ticketId: Int64) throws -> Self {
        try Self(.customerServiceTicketsRating, ["ticketId": ticketId])
    }

    static func customerServiceTicketsRatingSubmit(ticketId: Int64, score: Int, reason: String? = nil) throws -> Self {
        try Self(.customerServiceTicketsRatingSubmit, ["ticketId": ticketId, "score": score, "reason": reason])
    }

    static func liveRoomStatus(channelId: String) throws -> Self {
        try Self(.liveRoomStatus, ["channelId": channelId])
    }

    static func luckyBoxList() throws -> Self {
        try Self(.luckyBoxList, [:])
    }

    static func luckyBoxClaim(boxId: Int64) throws -> Self {
        try Self(.luckyBoxClaim, ["boxId": boxId])
    }

    static func luckySlotsRecommendAnchors(limit: Int? = nil) throws -> Self {
        try Self(.luckySlotsRecommendAnchors, ["limit": limit])
    }

    static func momentsFeed(cursorId: Int64? = nil, size: Int? = nil) throws -> Self {
        try Self(.momentsFeed, ["cursorId": cursorId, "size": size])
    }

    static func momentsQueryList(officalType: Int,
        keyword: Int64? = nil,
        currentPage: Int? = nil,
        pageSize: Int? = nil,
        onlyImgFlag: Int? = nil,
        friendsCircleType: Int? = nil) throws -> Self {
        try Self(.momentsQueryList, ["officalType": officalType,
            "keyword": keyword,
            "currentPage": currentPage,
            "pageSize": pageSize,
            "onlyImgFlag": onlyImgFlag,
            "friendsCircleType": friendsCircleType])
    }

    static func momentsDetail(id: Int64) throws -> Self {
        try Self(.momentsDetail, ["id": id])
    }

    static func momentsDelete(id: Int64) throws -> Self {
        try Self(.momentsDelete, ["id": id])
    }

    static func partyRoomLanguageList() throws -> Self {
        try Self(.partyRoomLanguageList, [:])
    }

    static func partyRoomGetRoomTypeList() throws -> Self {
        try Self(.partyRoomGetRoomTypeList, [:])
    }

    static func partyRoomGetRoomTempList(type: Int) throws -> Self {
        try Self(.partyRoomGetRoomTempList, ["type": type])
    }

    static func partyRoomGetPartyBaseConfig() throws -> Self {
        try Self(.partyRoomGetPartyBaseConfig, [:])
    }

    static func partyRoomGetCreateRoomConditions() throws -> Self {
        try Self(.partyRoomGetCreateRoomConditions, [:])
    }

    static func partyRoomGetQuickPhrases(audienceType: Int? = nil) throws -> Self {
        try Self(.partyRoomGetQuickPhrases, ["audienceType": audienceType])
    }

    static func partyBulletConfig() throws -> Self {
        try Self(.partyBulletConfig, [:])
    }

    static func partyRoomGetAnnouncement(roomId: Int64) throws -> Self {
        try Self(.partyRoomGetAnnouncement, ["roomId": roomId])
    }

    static func partySeatList(roomId: Int64) throws -> Self {
        try Self(.partySeatList, ["roomId": roomId])
    }

    static func partySeatGetQueueSeatList(roomId: Int64, pageSize: Int? = nil, offset: Int64? = nil) throws -> Self {
        try Self(.partySeatGetQueueSeatList, ["roomId": roomId, "pageSize": pageSize, "offset": offset])
    }

    static func partyMusicList(musicType: Int, pageSize: Int? = nil, offset: Int64? = nil) throws -> Self {
        try Self(.partyMusicList, ["musicType": musicType, "pageSize": pageSize, "offset": offset])
    }

    static func partyMusicSettings(roomId: Int64) throws -> Self {
        try Self(.partyMusicSettings, ["roomId": roomId])
    }

    static func partyRoomRankGetCharmRanks(rankType: String) throws -> Self {
        try Self(.partyRoomRankGetCharmRanks, ["rankType": rankType])
    }

    static func partyRoomRankGetUserRichRanks(rankType: String) throws -> Self {
        try Self(.partyRoomRankGetUserRichRanks, ["rankType": rankType])
    }

    static func partyRoomRankGetPartyRichRanks(rankType: String, periodType: String? = nil) throws -> Self {
        try Self(.partyRoomRankGetPartyRichRanks, ["rankType": rankType, "periodType": periodType])
    }

    static func partyRoomRankGetContributionRanks(rankType: String, roomId: Int64, periodType: String? = nil) throws -> Self {
        try Self(.partyRoomRankGetContributionRanks, ["rankType": rankType, "roomId": roomId, "periodType": periodType])
    }

    static func partyRoomRankGetTop3RanksAvatar() throws -> Self {
        try Self(.partyRoomRankGetTop3RanksAvatar, [:])
    }

    static func partyRoomRankGetRoomRanks(rankType: String, periodType: String? = nil) throws -> Self {
        try Self(.partyRoomRankGetRoomRanks, ["rankType": rankType, "periodType": periodType])
    }

    static func partyRoomRankGetHonorRanks(rankType: String, roomId: Int64, periodType: String? = nil) throws -> Self {
        try Self(.partyRoomRankGetHonorRanks, ["rankType": rankType, "roomId": roomId, "periodType": periodType])
    }

    static func partyRoomList(pageSize: Int? = nil,
        offset: Int64? = nil,
        languageCode: String? = nil,
        snapshotId: String? = nil,
        queryParam: String? = nil,
        version: String? = nil) throws -> Self {
        try Self(.partyRoomList, ["pageSize": pageSize,
            "offset": offset,
            "languageCode": languageCode,
            "snapshotId": snapshotId,
            "queryParam": queryParam,
            "version": version])
    }

    static func partyRoomRecentList(pageSize: Int? = nil, offset: Int64? = nil) throws -> Self {
        try Self(.partyRoomRecentList, ["pageSize": pageSize, "offset": offset])
    }

    static func partyRoomFollowedList(pageSize: Int? = nil, offset: Int64? = nil) throws -> Self {
        try Self(.partyRoomFollowedList, ["pageSize": pageSize, "offset": offset])
    }

    static func partyRoomGetMyRoomAndFamilyInfo() throws -> Self {
        try Self(.partyRoomGetMyRoomAndFamilyInfo, [:])
    }

    static func partyRoomTop1RoomId() throws -> Self {
        try Self(.partyRoomTop1RoomId, [:])
    }

    static func partyRoomGetUserTaskPopInfo(roomId: Int64) throws -> Self {
        try Self(.partyRoomGetUserTaskPopInfo, ["roomId": roomId])
    }

    static func partyRoomHomeBannerList() throws -> Self {
        try Self(.partyRoomHomeBannerList, [:])
    }

    static func partyRoomGetViewers(roomId: Int64,
        pageSize: Int? = nil,
        offset: Int64? = nil,
        type: Int? = nil) throws -> Self {
        try Self(.partyRoomGetViewers, ["roomId": roomId,
            "pageSize": pageSize,
            "offset": offset,
            "type": type])
    }

    static func partyRoomGetRecommendInviteList(roomId: Int64,
        pageSize: Int? = nil,
        offset: Int64? = nil,
        isHostSeat: Int? = nil) throws -> Self {
        try Self(.partyRoomGetRecommendInviteList, ["roomId": roomId,
            "pageSize": pageSize,
            "offset": offset,
            "isHostSeat": isHostSeat])
    }

    static func partyRoomGetRoomInfoCard(userId: Int64, roomId: Int64? = nil) throws -> Self {
        try Self(.partyRoomGetRoomInfoCard, ["userId": userId, "roomId": roomId])
    }

    static func partyRoomGetFollowInfoList(followType: Int? = nil, pageIndex: Int? = nil, pageSize: Int? = nil) throws -> Self {
        try Self(.partyRoomGetFollowInfoList, ["followType": followType, "pageIndex": pageIndex, "pageSize": pageSize])
    }

    static func partyRoomGetKickOutBlacklist(roomId: Int64) throws -> Self {
        try Self(.partyRoomGetKickOutBlacklist, ["roomId": roomId])
    }

    static func partyRoomGetPartyRoomEmojis() throws -> Self {
        try Self(.partyRoomGetPartyRoomEmojis, [:])
    }

    static func partyRoomGetBgImages(pageSize: Int? = nil, offset: Int64? = nil) throws -> Self {
        try Self(.partyRoomGetBgImages, ["pageSize": pageSize, "offset": offset])
    }

    static func partyRoomV2GetBgImages() throws -> Self {
        try Self(.partyRoomV2GetBgImages, [:])
    }

    static func partyRoomGetRoomBgImage(roomId: Int64) throws -> Self {
        try Self(.partyRoomGetRoomBgImage, ["roomId": roomId])
    }

    static func itemPage(type: Int? = nil,
        pageIndex: Int? = nil,
        pageSize: Int? = nil,
        needTotalCount: Bool? = nil) throws -> Self {
        try Self(.itemPage, ["type": type,
            "pageIndex": pageIndex,
            "pageSize": pageSize,
            "needTotalCount": needTotalCount])
    }

    static func itemRedDot() throws -> Self {
        try Self(.itemRedDot, [:])
    }

    static func itemShopDetail(shopConfigId: Int64? = nil) throws -> Self {
        try Self(.itemShopDetail, ["shopConfigId": shopConfigId])
    }

    static func itemShopGetItem(shopConfigId: Int64? = nil) throws -> Self {
        try Self(.itemShopGetItem, ["shopConfigId": shopConfigId])
    }

    static func activityGetActivityById(id: Int64? = nil) throws -> Self {
        try Self(.activityGetActivityById, ["id": id])
    }

    static func leaderboardGetRealTimeRanking(subActivityId: Int64) throws -> Self {
        try Self(.leaderboardGetRealTimeRanking, ["subActivityId": subActivityId])
    }

    static func leaderboardGetUserRanking(subActivityId: Int64? = nil) throws -> Self {
        try Self(.leaderboardGetUserRanking, ["subActivityId": subActivityId])
    }

    static func weeklyStarGiftRack() throws -> Self {
        try Self(.weeklyStarGiftRack, [:])
    }

    static func partyUserGet(userId: Int64) throws -> Self {
        try Self(.partyUserGet, ["userId": userId])
    }

    static func partyUserPrivilegeList(targetUserId: Int64, type: Int) throws -> Self {
        try Self(.partyUserPrivilegeList, ["targetUserId": targetUserId, "type": type])
    }

    static func partyUserVehicleCard(targetUserId: Int64) throws -> Self {
        try Self(.partyUserVehicleCard, ["targetUserId": targetUserId])
    }

    static func gemExchangeRecord(pageIndex: Int? = nil, pageSize: Int? = nil, offset: Int64? = nil) throws -> Self {
        try Self(.gemExchangeRecord, ["pageIndex": pageIndex, "pageSize": pageSize, "offset": offset])
    }

    static func partyGiftGetPartyRoomGift(showType: String? = nil,
        apiVersion: Int? = nil,
        roomId: Int64? = nil,
        showMysteryBox: Bool? = nil) throws -> Self {
        try Self(.partyGiftGetPartyRoomGift, ["showType": showType,
            "apiVersion": apiVersion,
            "roomId": roomId,
            "showMysteryBox": showMysteryBox])
    }

    static func partyGiftQuickGiftList(roomId: Int64? = nil) throws -> Self {
        try Self(.partyGiftQuickGiftList, ["roomId": roomId])
    }

    static func partyEventCreateConfig() throws -> Self {
        try Self(.partyEventCreateConfig, [:])
    }

    static func partyEventDetail(eventId: Int64) throws -> Self {
        try Self(.partyEventDetail, ["eventId": eventId])
    }

    static func partyEventList(page: Int? = nil, size: Int? = nil) throws -> Self {
        try Self(.partyEventList, ["page": page, "size": size])
    }

    static func partyEventMyCreated(page: Int? = nil, size: Int? = nil) throws -> Self {
        try Self(.partyEventMyCreated, ["page": page, "size": size])
    }

    static func partyEventMySubscribed(page: Int? = nil, size: Int? = nil) throws -> Self {
        try Self(.partyEventMySubscribed, ["page": page, "size": size])
    }

    static func vehicleWall(userId: Int64) throws -> Self {
        try Self(.vehicleWall, ["userId": userId])
    }

    static func vehicleUnread() throws -> Self {
        try Self(.vehicleUnread, [:])
    }

    static func clubMyApplications() throws -> Self {
        try Self(.clubMyApplications, [:])
    }

    static func clubTaskPanel(clubId: Int64? = nil, imTeamId: String? = nil) throws -> Self {
        try Self(.clubTaskPanel, ["clubId": clubId, "imTeamId": imTeamId])
    }

    static func clubCard(clubId: Int64? = nil, imTeamId: String? = nil, ownerUserId: Int64? = nil) throws -> Self {
        try Self(.clubCard, ["clubId": clubId, "imTeamId": imTeamId, "ownerUserId": ownerUserId])
    }

    static func clubMembers(clubId: Int64? = nil,
        imTeamId: String? = nil,
        page: Int? = nil,
        size: Int? = nil) throws -> Self {
        try Self(.clubMembers, ["clubId": clubId,
            "imTeamId": imTeamId,
            "page": page,
            "size": size])
    }

    static func clubMemberCard(userId: Int64? = nil,
        yxAccid: String? = nil,
        clubId: Int64? = nil,
        imTeamId: String? = nil) throws -> Self {
        try Self(.clubMemberCard, ["userId": userId,
            "yxAccid": yxAccid,
            "clubId": clubId,
            "imTeamId": imTeamId])
    }

    static func itemMarkRead() throws -> Self {
        try Self(.itemMarkRead, [:])
    }

    static func vehicleMarkRead() throws -> Self {
        try Self(.vehicleMarkRead, [:])
    }

    static func itemOps(type: Int, id: Int64) throws -> Self {
        try Self(.itemOps, ["type": type, "id": id])
    }

    static func partyMusicLike(songId: Int64, type: Int, musicType: Int? = nil) throws -> Self {
        try Self(.partyMusicLike, ["songId": songId, "type": type, "musicType": musicType])
    }

    static func partyMusicRemoveLocalMusic(musicIdList: [Int64]) throws -> Self {
        try Self(.partyMusicRemoveLocalMusic, ["musicIdList": musicIdList])
    }

    static func partyRoomRemoveKickOutBlacklist(roomId: Int64, targetUserId: Int64) throws -> Self {
        try Self(.partyRoomRemoveKickOutBlacklist, ["roomId": roomId, "targetUserId": targetUserId])
    }

    static func partyEventUnsubscribe(eventId: Int64) throws -> Self {
        try Self(.partyEventUnsubscribe, ["eventId": eventId])
    }

    static func partyUserWearMedal(medalIds: [Int64]? = nil, wearStatus: Int) throws -> Self {
        try Self(.partyUserWearMedal, ["medalIds": medalIds, "wearStatus": wearStatus])
    }

    static func partyRoomEditAnnouncement(roomId: Int64, announcement: String? = nil) throws -> Self {
        try Self(.partyRoomEditAnnouncement, ["roomId": roomId, "announcement": announcement])
    }

    static func partyRoomSetBgImages(roomId: Int64, bgImgId: Int64) throws -> Self {
        try Self(.partyRoomSetBgImages, ["roomId": roomId, "bgImgId": bgImgId])
    }

    static func partyRoomInviteUserRoom(inviteYxAccIds: [String], roomId: Int64) throws -> Self {
        try Self(.partyRoomInviteUserRoom, ["inviteYxAccIds": inviteYxAccIds, "roomId": roomId])
    }

    static func partyRoomOpenEffect(type: Int? = nil, roomId: Int64) throws -> Self {
        try Self(.partyRoomOpenEffect, ["type": type, "roomId": roomId])
    }

    static func mountQuickConfig(yxRoomId: String? = nil) throws -> Self {
        try Self(.mountQuickConfig, ["yxRoomId": yxRoomId])
    }

    static func partyMsgDelete(roomId: Int64,
        msgIdServer: String,
        msgTimetag: Int64,
        fromAccid: String) throws -> Self {
        try Self(.partyMsgDelete, ["roomId": roomId,
            "msgIdServer": msgIdServer,
            "msgTimetag": msgTimetag,
            "fromAccid": fromAccid])
    }

    static func partyEventShare(eventId: Int64, inviteYxAccIds: [String]) throws -> Self {
        try Self(.partyEventShare, ["eventId": eventId, "inviteYxAccIds": inviteYxAccIds])
    }

    static func partyEventCreate(partyRoomId: Int64,
        title: String,
        description: String? = nil,
        coverUrl: String,
        startTimeMs: Int64,
        endTimeMs: Int64) throws -> Self {
        try Self(.partyEventCreate, ["partyRoomId": partyRoomId,
            "title": title,
            "description": description,
            "coverUrl": coverUrl,
            "startTimeMs": startTimeMs,
            "endTimeMs": endTimeMs])
    }

    static func partyEventEdit(eventId: Int64,
        title: String? = nil,
        description: String? = nil,
        coverUrl: String? = nil,
        startTimeMs: Int64? = nil,
        endTimeMs: Int64? = nil) throws -> Self {
        try Self(.partyEventEdit, ["eventId": eventId,
            "title": title,
            "description": description,
            "coverUrl": coverUrl,
            "startTimeMs": startTimeMs,
            "endTimeMs": endTimeMs])
    }

    static func partyEventCancel(eventId: Int64) throws -> Self {
        try Self(.partyEventCancel, ["eventId": eventId])
    }

    static func partyEventSubscribe(eventId: Int64) throws -> Self {
        try Self(.partyEventSubscribe, ["eventId": eventId])
    }

    static func clubApply(clubId: Int64) throws -> Self {
        try Self(.clubApply, ["clubId": clubId])
    }

    static func clubExitRequest(clubId: Int64) throws -> Self {
        try Self(.clubExitRequest, ["clubId": clubId])
    }

    static func partyRoomCreate(roomName: String,
        roomAvatar: String? = nil,
        greetingMessage: String,
        roomLanguage: String,
        roomTempId: Int64? = nil,
        roomType: String? = nil,
        bgImgId: Int64? = nil) throws -> Self {
        try Self(.partyRoomCreate, ["roomName": roomName,
            "roomAvatar": roomAvatar,
            "greetingMessage": greetingMessage,
            "roomLanguage": roomLanguage,
            "roomTempId": roomTempId,
            "roomType": roomType,
            "bgImgId": bgImgId])
    }

    static func partyRoomUpdateRoom(roomId: Int64,
        roomName: String? = nil,
        greetingMessage: String? = nil,
        roomLanguage: String? = nil,
        roomAvatar: String? = nil,
        roomType: String? = nil) throws -> Self {
        try Self(.partyRoomUpdateRoom, ["roomId": roomId,
            "roomName": roomName,
            "greetingMessage": greetingMessage,
            "roomLanguage": roomLanguage,
            "roomAvatar": roomAvatar,
            "roomType": roomType])
    }

    static func partyRoomLockRoom(roomId: Int64, lockRoomFlag: Int, password: String? = nil) throws -> Self {
        try Self(.partyRoomLockRoom, ["roomId": roomId, "lockRoomFlag": lockRoomFlag, "password": password])
    }

    static func partyMusicPlay(songId: Int64? = nil,
        roomId: Int64,
        musicType: Int? = nil,
        playMode: Int? = nil,
        volume: Int? = nil,
        actionType: Int) throws -> Self {
        try Self(.partyMusicPlay, ["songId": songId,
            "roomId": roomId,
            "musicType": musicType,
            "playMode": playMode,
            "volume": volume,
            "actionType": actionType])
    }

    static func partyMusicUpdate(roomId: Int64,
        songId: Int64? = nil,
        volume: Int? = nil,
        playMode: Int? = nil,
        playStatus: Int? = nil) throws -> Self {
        try Self(.partyMusicUpdate, ["roomId": roomId,
            "songId": songId,
            "volume": volume,
            "playMode": playMode,
            "playStatus": playStatus])
    }

    static func partyMusicEnableMusic(roomId: Int64, isEnable: Int, yxRoomId: String) throws -> Self {
        try Self(.partyMusicEnableMusic, ["roomId": roomId, "isEnable": isEnable, "yxRoomId": yxRoomId])
    }

    static func partyRoomUpdateOnSeatEnable(roomId: Int64, enable: Int) throws -> Self {
        try Self(.partyRoomUpdateOnSeatEnable, ["roomId": roomId, "enable": enable])
    }

    static func partySeatCloseHostSeat(roomId: Int64,
        yxRoomId: String,
        seatIndex: Int? = nil,
        roomTempId: Int64? = nil) throws -> Self {
        try Self(.partySeatCloseHostSeat, ["roomId": roomId,
            "yxRoomId": yxRoomId,
            "seatIndex": seatIndex,
            "roomTempId": roomTempId])
    }

    static func partySeatGiveUpQueueSeat(roomId: Int64, yxRoomId: String) throws -> Self {
        try Self(.partySeatGiveUpQueueSeat, ["roomId": roomId, "yxRoomId": yxRoomId])
    }

    static func partySeatLockSeat(roomId: Int64,
        seatIndex: Int,
        yxRoomId: String,
        operatorType: Int,
        roomTempId: Int64? = nil) throws -> Self {
        try Self(.partySeatLockSeat, ["roomId": roomId,
            "seatIndex": seatIndex,
            "yxRoomId": yxRoomId,
            "operatorType": operatorType,
            "roomTempId": roomTempId])
    }

    static func partySeatRefuseQueueSeat(roomId: Int64, targetUserId: Int64, yxRoomId: String) throws -> Self {
        try Self(.partySeatRefuseQueueSeat, ["roomId": roomId, "targetUserId": targetUserId, "yxRoomId": yxRoomId])
    }

    static func partySeatAgreeSeat(roomId: Int64,
        seatIndex: Int,
        targetUserId: Int64,
        operatorType: Int,
        yxRoomId: String,
        roomTempId: Int64? = nil) throws -> Self {
        try Self(.partySeatAgreeSeat, ["roomId": roomId,
            "seatIndex": seatIndex,
            "targetUserId": targetUserId,
            "operatorType": operatorType,
            "yxRoomId": yxRoomId,
            "roomTempId": roomTempId])
    }

    static func partySeatDownSeat(roomId: Int64,
        seatIndex: Int,
        yxRoomId: String,
        isSelf: Bool? = nil,
        roomTempId: Int64? = nil,
        isAdmin: Bool? = nil) throws -> Self {
        try Self(.partySeatDownSeat, ["roomId": roomId,
            "seatIndex": seatIndex,
            "yxRoomId": yxRoomId,
            "isSelf": isSelf,
            "roomTempId": roomTempId,
            "isAdmin": isAdmin])
    }

    static func partySeatHoldSeat(roomId: Int64,
        seatIndex: Int,
        targetUserId: Int64,
        operatorType: Int,
        yxRoomId: String,
        roomTempId: Int64? = nil) throws -> Self {
        try Self(.partySeatHoldSeat, ["roomId": roomId,
            "seatIndex": seatIndex,
            "targetUserId": targetUserId,
            "operatorType": operatorType,
            "yxRoomId": yxRoomId,
            "roomTempId": roomTempId])
    }

    static func partySeatOnSeat(roomId: Int64,
        seatIndex: Int,
        yxRoomId: String,
        isSelf: Bool? = nil,
        roomTempId: Int64? = nil,
        isAdmin: Bool? = nil) throws -> Self {
        try Self(.partySeatOnSeat, ["roomId": roomId,
            "seatIndex": seatIndex,
            "yxRoomId": yxRoomId,
            "isSelf": isSelf,
            "roomTempId": roomTempId,
            "isAdmin": isAdmin])
    }

    static func partySeatProhibitSeat(roomId: Int64,
        seatIndex: Int,
        yxRoomId: String,
        operatorType: Int,
        roomTempId: Int64? = nil) throws -> Self {
        try Self(.partySeatProhibitSeat, ["roomId": roomId,
            "seatIndex": seatIndex,
            "yxRoomId": yxRoomId,
            "operatorType": operatorType,
            "roomTempId": roomTempId])
    }

    static func partySeatUpdateMedia(roomId: Int64,
        seatIndex: Int,
        type: Int,
        enable: Int,
        yxRoomId: String) throws -> Self {
        try Self(.partySeatUpdateMedia, ["roomId": roomId,
            "seatIndex": seatIndex,
            "type": type,
            "enable": enable,
            "yxRoomId": yxRoomId])
    }

    static func partyRoomEnter(roomId: Int64,
        password: String? = nil,
        roomTempId: Int64? = nil,
        isAnchor: Bool? = nil) throws -> Self {
        try Self(.partyRoomEnter, ["roomId": roomId,
            "password": password,
            "roomTempId": roomTempId,
            "isAnchor": isAnchor])
    }

    static func partyRoomExitRoom(roomId: Int64, seatIndex: Int, yxRoomId: String) throws -> Self {
        try Self(.partyRoomExitRoom, ["roomId": roomId, "seatIndex": seatIndex, "yxRoomId": yxRoomId])
    }

    static func partyRoomKickOutRoom(roomId: Int64,
        seatIndex: Int,
        targetUserId: Int64,
        yxRoomId: String,
        banType: Int? = nil) throws -> Self {
        try Self(.partyRoomKickOutRoom, ["roomId": roomId,
            "seatIndex": seatIndex,
            "targetUserId": targetUserId,
            "yxRoomId": yxRoomId,
            "banType": banType])
    }

    static func partyRoomSetAdmin(roomId: Int64, userId: Int64, operationType: Int) throws -> Self {
        try Self(.partyRoomSetAdmin, ["roomId": roomId, "userId": userId, "operationType": operationType])
    }

    static func partySeatExchangeSeat(roomId: Int64,
        seatIndex: Int,
        yxRoomId: String,
        operatorType: Int,
        seatType: Int,
        roomTempId: Int64) throws -> Self {
        try Self(.partySeatExchangeSeat, ["roomId": roomId,
            "seatIndex": seatIndex,
            "yxRoomId": yxRoomId,
            "operatorType": operatorType,
            "seatType": seatType,
            "roomTempId": roomTempId])
    }

    static func partySeatInviteOnSeat(roomId: Int64,
        seatIndex: Int,
        targetUserId: Int64,
        operatorType: Int,
        yxRoomId: String,
        roomTempId: Int64) throws -> Self {
        try Self(.partySeatInviteOnSeat, ["roomId": roomId,
            "seatIndex": seatIndex,
            "targetUserId": targetUserId,
            "operatorType": operatorType,
            "yxRoomId": yxRoomId,
            "roomTempId": roomTempId])
    }

    static func partySeatRespondInvite(roomId: Int64,
        yxRoomId: String,
        seatIndex: Int,
        inviteId: String,
        action: Int,
        roomTempId: Int64? = nil) throws -> Self {
        try Self(.partySeatRespondInvite, ["roomId": roomId,
            "yxRoomId": yxRoomId,
            "seatIndex": seatIndex,
            "inviteId": inviteId,
            "action": action,
            "roomTempId": roomTempId])
    }

    static func partySeatSetHostSeat(roomId: Int64,
        seatIndex: Int,
        yxRoomId: String,
        roomTempId: Int64? = nil) throws -> Self {
        try Self(.partySeatSetHostSeat, ["roomId": roomId,
            "seatIndex": seatIndex,
            "yxRoomId": yxRoomId,
            "roomTempId": roomTempId])
    }

    static func partySeatSwitchRoomTemp(roomId: Int64,
        yxRoomId: String,
        roomTempId: Int64,
        oldTempId: Int64? = nil) throws -> Self {
        try Self(.partySeatSwitchRoomTemp, ["roomId": roomId,
            "yxRoomId": yxRoomId,
            "roomTempId": roomTempId,
            "oldTempId": oldTempId])
    }

    static func gemExchangeDiamond(gemNum: Decimal) throws -> Self {
        try Self(.gemExchangeDiamond, ["gemNum": gemNum])
    }

    static func itemShopPurchase(shopConfigId: Int64, skuId: Int64, quantity: Int) throws -> Self {
        try Self(.itemShopPurchase, ["shopConfigId": shopConfigId, "skuId": skuId, "quantity": quantity])
    }

    static func partyBulletSend(roomId: Int64,
        content: String,
        bulletScope: Int,
        originBillId: Int64? = nil,
        yxRoomId: String,
        hostUserId: Int64) throws -> Self {
        try Self(.partyBulletSend, ["roomId": roomId,
            "content": content,
            "bulletScope": bulletScope,
            "originBillId": originBillId,
            "yxRoomId": yxRoomId,
            "hostUserId": hostUserId])
    }

    static func partyGiftSendGiftFromBackpack(giftId: Int,
        num: Int,
        yxAccidList: [String],
        roomId: Int64) throws -> Self {
        try Self(.partyGiftSendGiftFromBackpack, ["giftId": giftId,
            "num": num,
            "yxAccidList": yxAccidList,
            "roomId": roomId])
    }

    static func partyGiftSendGift(yxAccidList: [String],
        giftId: Int64,
        num: Int,
        scene: String? = nil,
        roomId: Int64,
        hitTargetUserId: Int64? = nil,
        hitTargetYxAccid: String? = nil) throws -> Self {
        try Self(.partyGiftSendGift, ["yxAccidList": yxAccidList,
            "giftId": giftId,
            "num": num,
            "scene": scene,
            "roomId": roomId,
            "hitTargetUserId": hitTargetUserId,
            "hitTargetYxAccid": hitTargetYxAccid])
    }

    static func partyBattleTemplates() throws -> Self {
        try Self(.partyBattleTemplates, [:])
    }

    static func partyBattleSettlement(pkId: String) throws -> Self {
        try Self(.partyBattleSettlement, ["pkId": pkId])
    }

    static func partyBattleApplications(roomId: Int64) throws -> Self {
        try Self(.partyBattleApplications, ["roomId": roomId])
    }

    static func partyBattleState(roomId: Int64) throws -> Self {
        try Self(.partyBattleState, ["roomId": roomId])
    }

    static func partyBattleStart(roomId: Int64,
        templateId: Int64,
        durationSec: Int,
        hostInitialTeam: Int? = nil) throws -> Self {
        try Self(.partyBattleStart, ["roomId": roomId,
            "templateId": templateId,
            "durationSec": durationSec,
            "hostInitialTeam": hostInitialTeam])
    }

    static func partyBattleStartNow(pkId: String) throws -> Self {
        try Self(.partyBattleStartNow, ["pkId": pkId])
    }

    static func partyBattleForceEnd(pkId: String) throws -> Self {
        try Self(.partyBattleForceEnd, ["pkId": pkId])
    }

    static func partyBattleApproveApply(pkId: String, applyId: Int64, approve: Bool) throws -> Self {
        try Self(.partyBattleApproveApply, ["pkId": pkId, "applyId": applyId, "approve": approve])
    }

    static func partyProgramList(roomId: Int64, mode: String? = nil) throws -> Self {
        try Self(.partyProgramList, ["roomId": roomId, "mode": mode])
    }

    static func partyProgramPerformers(roomId: Int64) throws -> Self {
        try Self(.partyProgramPerformers, ["roomId": roomId])
    }

    static func partyProgramCreate(roomId: Int64,
        programName: String,
        performerId: Int64,
        requestId: String,
        mode: String? = nil) throws -> Self {
        try Self(.partyProgramCreate, ["roomId": roomId,
            "programName": programName,
            "performerId": performerId,
            "requestId": requestId,
            "mode": mode])
    }

    static func partyProgramUpdate(roomId: Int64,
        programId: Int64,
        programName: String,
        performerId: Int64,
        expectedEditVersion: Int64,
        mode: String? = nil) throws -> Self {
        try Self(.partyProgramUpdate, ["roomId": roomId,
            "programId": programId,
            "programName": programName,
            "performerId": performerId,
            "expectedEditVersion": expectedEditVersion,
            "mode": mode])
    }

    static func partyProgramDelete(roomId: Int64,
        programId: Int64,
        expectedEditVersion: Int64? = nil,
        mode: String? = nil) throws -> Self {
        try Self(.partyProgramDelete, ["roomId": roomId,
            "programId": programId,
            "expectedEditVersion": expectedEditVersion,
            "mode": mode])
    }

    static func partyProgramSetEnabled(roomId: Int64,
        enabled: Bool,
        expectedRoomRevision: Int64? = nil,
        mode: String? = nil) throws -> Self {
        try Self(.partyProgramSetEnabled, ["roomId": roomId,
            "enabled": enabled,
            "expectedRoomRevision": expectedRoomRevision,
            "mode": mode])
    }

    static func partyProgramWant(roomId: Int64, programId: Int64, mode: String? = nil) throws -> Self {
        try Self(.partyProgramWant, ["roomId": roomId, "programId": programId, "mode": mode])
    }

    static func partyProgramRead(roomId: Int64, seenCreationVersion: Int64, mode: String? = nil) throws -> Self {
        try Self(.partyProgramRead, ["roomId": roomId, "seenCreationVersion": seenCreationVersion, "mode": mode])
    }

    static func partyProgramSponsorStatus(roomId: Int64, requestId: String) throws -> Self {
        try Self(.partyProgramSponsorStatus, ["roomId": roomId, "requestId": requestId])
    }

    static func payRechargeList() throws -> Self {
        try Self(.payRechargeList, [:])
    }

    static func payCreateOrder(vipFlag: Int,
        skuInfoId: Int64,
        productId: String,
        paymentMethodType: String,
        showType: Int? = nil) throws -> Self {
        try Self(.payCreateOrder, ["vipFlag": vipFlag,
            "skuInfoId": skuInfoId,
            "productId": productId,
            "paymentMethodType": paymentMethodType,
            "showType": showType])
    }

    static func payOrderStatus(orderCode: String) throws -> Self {
        try Self(.payOrderStatus, ["orderCode": orderCode])
    }

    static func payVerifyIosPurchase(transactionId: String, payload: String, callbackResult: String) throws -> Self {
        try Self(.payVerifyIosPurchase, ["transactionId": transactionId, "payload": payload, "callbackResult": callbackResult])
    }

    static func payCommonRecharge() throws -> Self {
        try Self(.payCommonRecharge, [:])
    }

    static func payPartyRoomRecharge(roomTempLevel: String? = nil) throws -> Self {
        try Self(.payPartyRoomRecharge, ["roomTempLevel": roomTempLevel])
    }

    static func rechargeIncentiveInfo() throws -> Self {
        try Self(.rechargeIncentiveInfo, [:])
    }

    static func rechargeIncentiveClaim(recordId: Int64) throws -> Self {
        try Self(.rechargeIncentiveClaim, ["recordId": recordId])
    }

    static func firstPackGetEntryInfo(source: String? = nil) throws -> Self {
        try Self(.firstPackGetEntryInfo, ["source": source])
    }

    static func firstPackClaim(rewardDay: Int, source: String? = nil) throws -> Self {
        try Self(.firstPackClaim, ["rewardDay": rewardDay, "source": source])
    }

    static func rebateHasUnclaimed() throws -> Self {
        try Self(.rebateHasUnclaimed, [:])
    }

    static func rebateInvestPlans(searchValue: String? = nil) throws -> Self {
        try Self(.rebateInvestPlans, ["searchValue": searchValue])
    }

    static func rebateClaim() throws -> Self {
        try Self(.rebateClaim, [:])
    }

    static func rebateRebateHistory() throws -> Self {
        try Self(.rebateRebateHistory, [:])
    }

    static func rebateToday() throws -> Self {
        try Self(.rebateToday, [:])
    }

    static func rebatePlans() throws -> Self {
        try Self(.rebatePlans, [:])
    }

    static func rebateHistory(page: Int? = nil, size: Int? = nil) throws -> Self {
        try Self(.rebateHistory, ["page": page, "size": size])
    }

    static func rocketState(roomId: Int64, roomType: String? = nil) throws -> Self {
        try Self(.rocketState, ["roomId": roomId, "roomType": roomType])
    }

    static func rocketGiftPanel(roomType: String? = nil, roomId: Int64? = nil) throws -> Self {
        try Self(.rocketGiftPanel, ["roomType": roomType, "roomId": roomId])
    }

    static func rocketClaimList(roomId: Int64, roomType: String? = nil) throws -> Self {
        try Self(.rocketClaimList, ["roomId": roomId, "roomType": roomType])
    }

    static func rocketClaimEligibility(roomId: Int64, periodNo: String? = nil, roomType: String? = nil) throws -> Self {
        try Self(.rocketClaimEligibility, ["roomId": roomId, "periodNo": periodNo, "roomType": roomType])
    }

    static func rocketClaim(claimId: Int64) throws -> Self {
        try Self(.rocketClaim, ["claimId": claimId])
    }

    static func taskMarquee() throws -> Self {
        try Self(.taskMarquee, [:])
    }

    static func taskReportPublicChat(content: String) throws -> Self {
        try Self(.taskReportPublicChat, ["content": content])
    }

    static func taskReportPartyPublicChat(content: String) throws -> Self {
        try Self(.taskReportPartyPublicChat, ["content": content])
    }

    static func taskSupportPoolLiveRoom() throws -> Self {
        try Self(.taskSupportPoolLiveRoom, [:])
    }

    static func taskPartyRoom() throws -> Self {
        try Self(.taskPartyRoom, [:])
    }

    static func popupMergeAllPopupV2() throws -> Self {
        try Self(.popupMergeAllPopupV2, [:])
    }

    static func userInfo() throws -> Self {
        try Self(.userInfo, [:])
    }

    static func userUpdate(countryId: String? = nil,
        nickname: String? = nil,
        signature: String? = nil,
        gender: Int? = nil,
        birthday: String? = nil,
        icon: String? = nil) throws -> Self {
        try Self(.userUpdate, ["countryId": countryId,
            "nickname": nickname,
            "signature": signature,
            "gender": gender,
            "birthday": birthday,
            "icon": icon])
    }

    static func userOssParam() throws -> Self {
        try Self(.userOssParam, [:])
    }

    static func userRelations(currentPage: Int? = nil, pageSize: Int? = nil, type: Int) throws -> Self {
        try Self(.userRelations, ["currentPage": currentPage, "pageSize": pageSize, "type": type])
    }

    static func userFollowUser(followUserId: Int64, followType: Int) throws -> Self {
        try Self(.userFollowUser, ["followUserId": followUserId, "followType": followType])
    }

    static func userFollowAnchorsOnline() throws -> Self {
        try Self(.userFollowAnchorsOnline, [:])
    }

    static func userCustomerService() throws -> Self {
        try Self(.userCustomerService, [:])
    }

    static func userCustomerProblems() throws -> Self {
        try Self(.userCustomerProblems, [:])
    }

    static func userLevelInfo() throws -> Self {
        try Self(.userLevelInfo, [:])
    }

    static func userPersonalCard(userId: Int64) throws -> Self {
        try Self(.userPersonalCard, ["userId": userId])
    }

    static func taskList() throws -> Self {
        try Self(.taskList, [:])
    }

    static func taskClaim(taskCode: String) throws -> Self {
        try Self(.taskClaim, ["taskCode": taskCode])
    }

    static func userFollowAnchorsLive(currentPage: Int? = nil, pageSize: Int? = nil) throws -> Self {
        try Self(.userFollowAnchorsLive, ["currentPage": currentPage, "pageSize": pageSize])
    }

    static func userBlockAdd(userId: Int64? = nil, yxAccid: String? = nil, type: Int? = nil) throws -> Self {
        try Self(.userBlockAdd, ["userId": userId, "yxAccid": yxAccid, "type": type])
    }

    static func userBlockRemove(userId: Int64? = nil, yxAccid: String? = nil, type: Int? = nil) throws -> Self {
        try Self(.userBlockRemove, ["userId": userId, "yxAccid": yxAccid, "type": type])
    }

    static func userBlockList(currentPage: Int? = nil, pageSize: Int? = nil) throws -> Self {
        try Self(.userBlockList, ["currentPage": currentPage, "pageSize": pageSize])
    }

    static func userBlockIds() throws -> Self {
        try Self(.userBlockIds, [:])
    }

    static func userBlockStatus(userId: Int64? = nil, yxAccid: String? = nil) throws -> Self {
        try Self(.userBlockStatus, ["userId": userId, "yxAccid": yxAccid])
    }

    static func userBlockAnchorCheck(userId: Int64? = nil, yxAccid: String? = nil) throws -> Self {
        try Self(.userBlockAnchorCheck, ["userId": userId, "yxAccid": yxAccid])
    }

    static func userBlockSelfCheck(userId: Int64? = nil, yxAccid: String? = nil) throws -> Self {
        try Self(.userBlockSelfCheck, ["userId": userId, "yxAccid": yxAccid])
    }

    static func userProfile(userId: Int64) throws -> Self {
        try Self(.userProfile, ["userId": userId])
    }

    static func userGiftWall(userId: Int64, tab: String) throws -> Self {
        try Self(.userGiftWall, ["userId": userId, "tab": tab])
    }

    static func userReportContact(anchorId: Int64, messageId: String) throws -> Self {
        try Self(.userReportContact, ["anchorId": anchorId, "messageId": messageId])
    }

    static func userMedalSummary(userId: Int64? = nil) throws -> Self {
        try Self(.userMedalSummary, ["userId": userId])
    }

    static func userMedalWall(userId: Int64? = nil) throws -> Self {
        try Self(.userMedalWall, ["userId": userId])
    }

    static func userMedalDetail(userId: Int64? = nil, seriesId: String) throws -> Self {
        try Self(.userMedalDetail, ["userId": userId, "seriesId": seriesId])
    }

    static func userMedalProgress(seriesId: String) throws -> Self {
        try Self(.userMedalProgress, ["seriesId": seriesId])
    }

    static func userMedalWearEquip(userMedalId: Int64, slotNo: Int) throws -> Self {
        try Self(.userMedalWearEquip, ["userMedalId": userMedalId, "slotNo": slotNo])
    }

    static func userMedalWearUnequip(slotNo: Int) throws -> Self {
        try Self(.userMedalWearUnequip, ["slotNo": slotNo])
    }

    static func userMedalWearReplace(userMedalId: Int64, slotNo: Int) throws -> Self {
        try Self(.userMedalWearReplace, ["userMedalId": userMedalId, "slotNo": slotNo])
    }

    static func userMedalWearSwap(userMedalId: Int64, slotNo: Int) throws -> Self {
        try Self(.userMedalWearSwap, ["userMedalId": userMedalId, "slotNo": slotNo])
    }

    static func inviteFissionDisplayConfig() throws -> Self {
        try Self(.inviteFissionDisplayConfig, [:])
    }

    static func inviteFissionMyCode() throws -> Self {
        try Self(.inviteFissionMyCode, [:])
    }

    static func inviteFissionMyInvitees() throws -> Self {
        try Self(.inviteFissionMyInvitees, [:])
    }

    static func inviteFissionMarquee() throws -> Self {
        try Self(.inviteFissionMarquee, [:])
    }

    static func inviteFissionLeaderboard() throws -> Self {
        try Self(.inviteFissionLeaderboard, [:])
    }

    static func inviteFissionBindInfo() throws -> Self {
        try Self(.inviteFissionBindInfo, [:])
    }

    static func inviteFissionBind(inviteCode: String) throws -> Self {
        try Self(.inviteFissionBind, ["inviteCode": inviteCode])
    }

    static func userLevelDetail() throws -> Self {
        try Self(.userLevelDetail, [:])
    }

    static func userLevelBenefitClaim(userLevel: Int, benefitType: String, propId: Int64) throws -> Self {
        try Self(.userLevelBenefitClaim, ["userLevel": userLevel, "benefitType": benefitType, "propId": propId])
    }

    static func userAccountInfoSend(accountName: String, accountType: Int, areaCode: String? = nil) throws -> Self {
        try Self(.userAccountInfoSend, ["accountName": accountName, "accountType": accountType, "areaCode": areaCode])
    }

    static func userAccountInfoBind(accountName: String,
        accountType: Int,
        areaCode: String? = nil,
        code: String) throws -> Self {
        try Self(.userAccountInfoBind, ["accountName": accountName,
            "accountType": accountType,
            "areaCode": areaCode,
            "code": code])
    }

    static func vipInfo() throws -> Self {
        try Self(.vipInfo, [:])
    }

    static func vipPackages() throws -> Self {
        try Self(.vipPackages, [:])
    }

    static func walletDiamondFlowList(pageNum: Int, pageSize: Int) throws -> Self {
        try Self(.walletDiamondFlowList, ["pageNum": pageNum, "pageSize": pageSize])
    }
}
