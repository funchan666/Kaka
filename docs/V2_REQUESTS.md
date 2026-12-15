# Vava V2 请求索引

源文档 414 条。排除设备登录、快速登录、视频通话、拨号匹配和 Android 专用接口后，iOS 保留 383 条。

由 `tools/import_kaka_api.py` 读取 HTML 导出生成。星号表示必填。每行对应一个 Swift 请求构造方法，页面接入进度另见 [后端能力核对](BACKEND_COVERAGE.md)。四条测试路径和审核专用目录仅编入 Debug。

最后一列链接到各 Swift 文件中首个请求方法、路径或 Party 分发命令的引用，包含后台流程。排除生成的客户端、注释行和单独的枚举比较。仅客户端表示未找到业务引用。源码索引不代表已完成线上联调。

| 接口 | 方法 | 原始路径 | Swift | 请求字段 | 引用位置 |
| --- | --- | --- | --- | --- | --- |
| 主播详情 | POST | `/_v2/anchor/detail` | `anchorDetail` | `userId`、`yxAccid` | [KakaRoomChat:165](../ios/Kaka/KakaRoomChat.swift#L165)、[KakaServiceBridge:78](../ios/Kaka/KakaServiceBridge.swift#L78) |
| 批量查询主播云信状态(by yxAccid) | POST | `/_v2/anchor/batchQueryYxStat` | `anchorBatchQueryYxStat` | `yxAccIds` | [KakaMemberCenter:527](../ios/Kaka/KakaMemberCenter.swift#L527) |
| 批量查询主播云信状态(by userId) | POST | `/_v2/anchor/batchQueryYxStatByUid` | `anchorBatchQueryYxStatByUid` | `userIds` | [KakaServiceBridge:79](../ios/Kaka/KakaServiceBridge.swift#L79) |
| 刷新访问令牌 | POST | `/_v2/auth/token/refresh` | `authTokenRefresh` | `refreshToken*` | [KakaAccountStore:456](../ios/Kaka/KakaAccountStore.swift#L456) |
| 退出登录 | POST | `/_v2/auth/logout` | `authLogout` | 无 | [KakaAccountStore:406](../ios/Kaka/KakaAccountStore.swift#L406) |
| 苹果登录(Sign in with Apple) | POST | `/_v2/auth/apple/login` | `authAppleLogin` | `identityToken*`、`rawNonce*`、`appleUserId`、`nickname`、`adId`、`adjustInviteCode` | [KakaRemoteClient:243](../ios/Kaka/KakaRemoteClient.swift#L243) |
| 邮箱登录(邮箱+密码,注册登录合流) | POST | `/_v2/auth/email/login` | `authEmailLogin` | `email*`、`password*`、`adId`、`adjustInviteCode` | [KakaRemoteClient:238](../ios/Kaka/KakaRemoteClient.swift#L238) |
| 注销当前账号 | POST | `/_v2/auth/account/delete` | `authAccountDelete` | 无 | [KakaAccountStore:415](../ios/Kaka/KakaAccountStore.swift#L415) |
| 查询聊天卡余额 | POST | `/_v2/chatcard/balance` | `chatcardBalance` | 无 | [KakaMemberCenter:443](../ios/Kaka/KakaMemberCenter.swift#L443) |
| 查询聊天卡新手礼包状态 | POST | `/_v2/chatcard/newbie/status` | `chatcardNewbieStatus` | 无 | [KakaMemberCenter:503](../ios/Kaka/KakaMemberCenter.swift#L503) |
| 领取聊天卡新手礼包 | POST | `/_v2/chatcard/newbie/claim` | `chatcardNewbieClaim` | 无 | [KakaMemberCenter:615](../ios/Kaka/KakaMemberCenter.swift#L615) |
| 查询聊天卡任务进度 | POST | `/_v2/chatcard/task/status` | `chatcardTaskStatus` | 无 | [KakaMemberCenter:505](../ios/Kaka/KakaMemberCenter.swift#L505) |
| 领取聊天卡任务奖励 | POST | `/_v2/chatcard/task/claim` | `chatcardTaskClaim` | 无 | [KakaMemberCenter:625](../ios/Kaka/KakaMemberCenter.swift#L625) |
| 查询聊天卡签到信息 | POST | `/_v2/chatcard/signin/info` | `chatcardSigninInfo` | `domain` | [KakaCommerce:241](../ios/Kaka/KakaCommerce.swift#L241)、[KakaMemberCenter:504](../ios/Kaka/KakaMemberCenter.swift#L504) |
| 领取普通签到聊天卡 | POST | `/_v2/chatcard/signin/perform` | `chatcardSigninPerform` | 无 | [KakaMemberCenter:618](../ios/Kaka/KakaMemberCenter.swift#L618) |
| 领取 VIP 签到聊天卡 | POST | `/_v2/chatcard/signin/vip` | `chatcardSigninVip` | 无 | [KakaMemberCenter:621](../ios/Kaka/KakaMemberCenter.swift#L621) |
| 签到详情(7天+今日状态) | POST | `/_v2/checkin/detail` | `checkinDetail` | 无 | [KakaCommerce:134](../ios/Kaka/KakaCommerce.swift#L134)、[KakaMemberCenter:500](../ios/Kaka/KakaMemberCenter.swift#L500) |
| 执行签到(领取今日奖励) | POST | `/_v2/checkin/perform` | `checkinPerform` | 无 | [KakaCommerce:141](../ios/Kaka/KakaCommerce.swift#L141) |
| 领取签到充值宝箱 | POST | `/_v2/checkin/bonus/perform` | `checkinBonusPerform` | 无 | [KakaMemberCenter:692](../ios/Kaka/KakaMemberCenter.swift#L692) |
| App 启动一站式 | POST | `/_v2/config/open` | `configOpen` | `useSimCard`、`networkOperator`、`useVpn`、`useProxy`、`language`、`debug`、`otherAppNames`、`timezone`、`keyboards`、`channel`、`ajResult`、`adId` | [KakaAccountStore:194](../ios/Kaka/KakaAccountStore.swift#L194) |
| 进包配置(CDN 域名替换) | POST | `/_v2/config/entry` | `configEntry` | 无 | [KakaAccountStore:368](../ios/Kaka/KakaAccountStore.swift#L368) |
| 系统配置下发 | POST | `/_v2/config/sysParams` | `configSysParams` | 无 | [KakaRoomChat:958](../ios/Kaka/KakaRoomChat.swift#L958) |
| 根据Key批量查询系统配置 | POST | `/_v2/config/queryByKeys` | `configQueryByKeys` | `keys*` | [KakaMemberCenter:520](../ios/Kaka/KakaMemberCenter.swift#L520) |
| 规则页配置 | POST | `/_v2/config/ruleConfig` | `configRuleConfig` | `belongAct*` | [KakaRoomActivity:799](../ios/Kaka/KakaRoomActivity.swift#L799) |
| CP Space(双人板块+CP List预览) | POST | `/_v2/cp/space` | `cpSpace` | `targetUserId*`、`previewSize` | [KakaMemberCenter:477](../ios/Kaka/KakaMemberCenter.swift#L477) |
| CP List分页 | POST | `/_v2/cp/list` | `cpList` | `targetUserId*`、`pageNum`、`pageSize` | [KakaMemberCenter:392](../ios/Kaka/KakaMemberCenter.swift#L392) |
| CP关系详情 | POST | `/_v2/cp/detail` | `cpDetail` | `relationId`、`userId`、`anchorId` | [KakaMemberCenter:1409](../ios/Kaka/KakaMemberCenter.swift#L1409) |
| CP静态配置 | POST | `/_v2/cp/config` | `cpConfig` | 无 | [KakaMemberCenter:391](../ios/Kaka/KakaMemberCenter.swift#L391) |
| 设置CP Space展示开关 | POST | `/_v2/cp/space/switch` | `cpSpaceSwitch` | `visible*` | [KakaMemberCenter:677](../ios/Kaka/KakaMemberCenter.swift#L677) |
| 钻石福袋档位配置 | POST | `/_v2/diamondGift/tierConfig` | `diamondGiftTierConfig` | 无 | [KakaRoomActivity:816](../ios/Kaka/KakaRoomActivity.swift#L816) |
| 房间进行中钻石福袋 | POST | `/_v2/diamondGift/roomCurrent` | `diamondGiftRoomCurrent` | `roomId*` | [KakaRoomActivity:813](../ios/Kaka/KakaRoomActivity.swift#L813) |
| 发送钻石福袋 | POST | `/_v2/diamondGift/send` | `diamondGiftSend` | `roomId*`、`tierId*`、`giftCount*`、`warmupMode` | [KakaRoomActivity:927](../ios/Kaka/KakaRoomActivity.swift#L927) |
| 抢钻石福袋 | POST | `/_v2/diamondGift/claim` | `diamondGiftClaim` | `giftId*` | [KakaRoomActivity:918](../ios/Kaka/KakaRoomActivity.swift#L918) |
| 钻石福袋详情 | POST | `/_v2/diamondGift/detail` | `diamondGiftDetail` | `giftId*` | [KakaRoomActivity:987](../ios/Kaka/KakaRoomActivity.swift#L987) |
| 钻石福袋中奖名单 | POST | `/_v2/diamondGift/winners` | `diamondGiftWinners` | `giftId*` | [KakaRoomActivity:988](../ios/Kaka/KakaRoomActivity.swift#L988) |
| 直播间列表(精简) | POST | `/_v2/discover/live/list` | `discoverLiveList` | `currentPage`、`pageSize`、`keyword`、`ids`、`isMiddleEast`、`ignoreAnchorIds`、`countryIds` | [KakaServiceBridge:22](../ios/Kaka/KakaServiceBridge.swift#L22) |
| 直播间详情(精简) | POST | `/_v2/discover/live/room/get` | `discoverLiveRoomGet` | `type`、`roomId*` | [KakaAccountStore:203](../ios/Kaka/KakaAccountStore.swift#L203)、[KakaLiveGifts:97](../ios/Kaka/KakaLiveGifts.swift#L97)、[KakaRealtimeMedia:754](../ios/Kaka/KakaRealtimeMedia.swift#L754)、[KakaRoomChat:1256](../ios/Kaka/KakaRoomChat.swift#L1256)、[KakaServiceBridge:25](../ios/Kaka/KakaServiceBridge.swift#L25) |
| 上报直播间入场特效 | POST | `/_v2/discover/live/openEffect` | `discoverLiveOpenEffect` | `anchorUserId*` | [KakaServiceBridge:27](../ios/Kaka/KakaServiceBridge.swift#L27) |
| 直播间 PK 详情/比分 | POST | `/_v2/discover/live/pk/detail` | `discoverLivePkDetail` | `roomId*`、`pkId` | [KakaRealtimeMedia:61](../ios/Kaka/KakaRealtimeMedia.swift#L61)、[KakaRoomActivity:326](../ios/Kaka/KakaRoomActivity.swift#L326) |
| 直播间 Agora RTC token | POST | `/_v2/discover/live/rtc/token` | `discoverLiveRtcToken` | `roomId*` | [KakaRealtimeMedia:764](../ios/Kaka/KakaRealtimeMedia.swift#L764) |
| 用户级 RTC token(频道无关) | POST | `/_v2/discover/rtc/user-token` | `discoverRtcUserToken` | 无 | [KakaRealtimeMedia:794](../ios/Kaka/KakaRealtimeMedia.swift#L794) |
| 礼物列表(精简) | POST | `/_v2/discover/live/gift/list` | `discoverLiveGiftList` | 无 | [KakaRoomActivity:818](../ios/Kaka/KakaRoomActivity.swift#L818) |
| 直播间送礼 | POST | `/_v2/discover/live/gift/send` | `discoverLiveGiftSend` | `roomId*`、`anchorYxAccid*`、`giftId*`、`num*`、`pkState`、`tempId` | [KakaLiveGifts:152](../ios/Kaka/KakaLiveGifts.swift#L152) |
| IM 送礼 | POST | `/_v2/discover/im/gift/send` | `discoverImGiftSend` | `yxAccid*`、`giftId*`、`num*`、`channelId`、`tempId`、`pkState`、`isFirst`、`isPay` | [KakaLiveGifts:362](../ios/Kaka/KakaLiveGifts.swift#L362) |
| 直播间心愿单(精简) | POST | `/_v2/discover/live/wishlist` | `discoverLiveWishlist` | `roomId*` | [KakaServiceBridge:98](../ios/Kaka/KakaServiceBridge.swift#L98) |
| 直播间送礼排行(精简) | POST | `/_v2/discover/live/rank` | `discoverLiveRank` | `roomId*`、`rankType*` | [KakaServiceBridge:86](../ios/Kaka/KakaServiceBridge.swift#L86) |
| 首页全站排行榜(精简) | POST | `/_v2/discover/home/rank` | `discoverHomeRank` | `boardType*`、`period*` | [KakaServiceBridge:85](../ios/Kaka/KakaServiceBridge.swift#L85) |
| 直播间在线观众(精简) | POST | `/_v2/discover/live/audience` | `discoverLiveAudience` | `roomId*` | [KakaServiceBridge:93](../ios/Kaka/KakaServiceBridge.swift#L93) |
| 在线主播列表(首页墙 All) | POST | `/_v2/discover/anchor/online` | `discoverAnchorOnline` | `tagId`、`awardId`、`currentPage`、`pageSize`、`onlineStatus`、`countryIds`、`isFollow`、`isInviteVersion`、`inviterId` | [KakaMemberCenter:389](../ios/Kaka/KakaMemberCenter.swift#L389) |
| 直播主播列表(首页墙 Live 特定包使用) | POST | `/_v2/discover/anchor/live` | `discoverAnchorLive` | `tagId`、`awardId`、`currentPage`、`pageSize`、`onlineStatus`、`countryIds`、`isFollow`、`isInviteVersion`、`inviterId` | [KakaMemberCenter:387](../ios/Kaka/KakaMemberCenter.swift#L387) |
| 搜索主播(昵称/UID) | POST | `/_v2/discover/search` | `discoverSearch` | `condition`、`pageNum`、`pageSize`、`type` | [KakaServiceBridge:96](../ios/Kaka/KakaServiceBridge.swift#L96) |
| 搜索页推荐主播 | POST | `/_v2/discover/search/recommend` | `discoverSearchRecommend` | `condition`、`pageNum`、`pageSize`、`type` | [KakaServiceBridge:95](../ios/Kaka/KakaServiceBridge.swift#L95) |
| 国家/地区列表 | POST | `/_v2/discover/country` | `discoverCountry` | `type` | [KakaServiceBridge:24](../ios/Kaka/KakaServiceBridge.swift#L24) |
| 完整版直播列表(v3 迁移-通用版) | POST | `/_v2/discover/live/pool` | `discoverLivePool` | `currentPage`、`pageSize`、`ids`、`ignoreAnchorIds`、`isMiddleEast`、`countryIds` | [KakaServiceBridge:23](../ios/Kaka/KakaServiceBridge.swift#L23) |
| 查询 PK 贡献值排行榜 top30 | POST | `/_v2/discover/live/pk/rank` | `discoverLivePkRank` | `pkId*`、`anchorId*` | [KakaRoomActivity:331](../ios/Kaka/KakaRoomActivity.swift#L331) |
| 查询用户排行榜(魅力/财富/CP) | POST | `/_v2/discover/user/rank` | `discoverUserRank` | `boardType*`、`period*` | [KakaMemberCenter:393](../ios/Kaka/KakaMemberCenter.swift#L393) |
| 点赞或取消点赞朋友圈 | POST | `/_v2/moments/like` | `momentsLike` | `id*`、`optionType*` | [VavaMoments:167](../ios/Kaka/VavaMoments.swift#L167) |
| 获取朋友圈评论 | POST | `/_v2/moments/getComments` | `momentsGetComments` | `friendsCircleId*`、`currentPage`、`pageSize` | [VavaMoments:961](../ios/Kaka/VavaMoments.swift#L961) |
| 评论朋友圈 | POST | `/_v2/moments/comment` | `momentsComment` | `friendsCircleId*`、`commentContent*`、`parentCommentId` | [VavaMoments:979](../ios/Kaka/VavaMoments.swift#L979) |
| 用户发布朋友圈 | POST | `/_v2/moments/create` | `momentsCreate` | `textContent*`、`imgUrls`、`displayRange` | [VavaMoments:734](../ios/Kaka/VavaMoments.swift#L734) |
| 审核态主播列表 | POST | `/_v2/discover/anchor/review` | `discoverAnchorReview` | `currentPage`、`pageSize` | 仅 Debug · [KakaMemberCenter:382](../ios/Kaka/KakaMemberCenter.swift#L382) |
| 关注主播列表(首页墙 Follow 标签) | POST | `/_v2/discover/anchor/follow` | `discoverAnchorFollow` | `currentPage`、`pageSize` | [KakaMemberCenter:388](../ios/Kaka/KakaMemberCenter.swift#L388) |
| 新主播列表(首页墙 New 标签) | POST | `/_v2/discover/anchor/new` | `discoverAnchorNew` | `currentPage`、`pageSize`、`countryIds` | [KakaServiceBridge:97](../ios/Kaka/KakaServiceBridge.swift#L97) |
| 朋友圈图片上传审核 | POST | `/_v2/moments/imgCheck` | `momentsImgCheck` | `imgUrls` | [VavaMoments:716](../ios/Kaka/VavaMoments.swift#L716) |
| 朋友圈发布配置 | POST | `/_v2/moments/publishConfig` | `momentsPublishConfig` | 无 | [VavaMoments:402](../ios/Kaka/VavaMoments.swift#L402) |
| 主播收礼周榜 | POST | `/_v2/discover/live/receiveRank` | `discoverLiveReceiveRank` | `rankType*`、`anchorUserId*` | [KakaRoomActivity:322](../ios/Kaka/KakaRoomActivity.swift#L322) |
| 本场贡献榜 | POST | `/_v2/discover/live/contributionRank` | `discoverLiveContributionRank` | `anchorId*`、`roomId*` | [KakaRoomActivity:315](../ios/Kaka/KakaRoomActivity.swift#L315) |
| 本场礼物记录 | POST | `/_v2/discover/live/giftRecord` | `discoverLiveGiftRecord` | `roomId*`、`currentPage`、`pageSize` | [KakaRoomActivity:316](../ios/Kaka/KakaRoomActivity.swift#L316) |
| 心愿单本场TOP6送礼人 | POST | `/_v2/discover/live/wish/top6` | `discoverLiveWishTop6` | `roomId*`、`anchorId*` | [KakaRoomActivity:319](../ios/Kaka/KakaRoomActivity.swift#L319) |
| 心愿单TOP6评价 | POST | `/_v2/discover/live/wish/rate` | `discoverLiveWishRate` | `roomId*`、`rating*` | [KakaRoomActivity:167](../ios/Kaka/KakaRoomActivity.swift#L167) |
| 直播间活动面板 | POST | `/_v2/discover/live/activity/panel` | `discoverLiveActivityPanel` | 无 | [KakaRoomActivity:343](../ios/Kaka/KakaRoomActivity.swift#L343) |
| 直播间活动配置列表 | POST | `/_v2/discover/live/activity/config` | `discoverLiveActivityConfig` | 无 | [KakaRoomActivity:345](../ios/Kaka/KakaRoomActivity.swift#L345) |
| 直播间送礼提示 | POST | `/_v2/discover/live/giftTip` | `discoverLiveGiftTip` | `roomId*` | [KakaRoomActivity:349](../ios/Kaka/KakaRoomActivity.swift#L349) |
| 幸运私语配置 | POST | `/_v2/discover/live/luckyWhisper` | `discoverLiveLuckyWhisper` | `roomId` | [KakaRoomActivity:351](../ios/Kaka/KakaRoomActivity.swift#L351) |
| 获取上下直播间(滑动切房) | POST | `/_v2/discover/live/room/recommend` | `discoverLiveRoomRecommend` | `anchorId*` | [KakaNativeStore:189](../ios/Kaka/KakaNativeStore.swift#L189) |
| 举报/反馈提交 | POST | `/_v2/feedback/save` | `feedbackSave` | `feedbackType*`、`targetUserId`、`roomId`、`suggestion`、`email`、`pics` | [KakaNativeStore:318](../ios/Kaka/KakaNativeStore.swift#L318) |
| 投诉类型列表 | POST | `/_v2/feedback/getFeedbackType` | `feedbackGetFeedbackType` | 无 | [KakaInbox:536](../ios/Kaka/KakaInbox.swift#L536)、[KakaNativeRooms:6013](../ios/Kaka/KakaNativeRooms.swift#L6013) |
| 我的反馈列表 | POST | `/_v2/feedback/myList` | `feedbackMyList` | `language`、`page`、`size` | [KakaMemberCenter:428](../ios/Kaka/KakaMemberCenter.swift#L428) |
| GAME Tab 全屏游戏列表 | POST | `/_v2/game/full/list` | `gameFullList` | `lang` | [KakaMemberCenter:396](../ios/Kaka/KakaMemberCenter.swift#L396) |
| 半屏游戏列表(分组+全量) | POST | `/_v2/game/half/list` | `gameHalfList` | 无 | [KakaMemberCenter:395](../ios/Kaka/KakaMemberCenter.swift#L395) |
| vvvapis 进入游戏(URL 透传) | POST | `/_v2/game/vvvapis/enter` | `gameVvvapisEnter` | `gameId*` | [KakaMemberCenter:1706](../ios/Kaka/KakaMemberCenter.swift#L1706) |
| yomi 鉴权 code | POST | `/_v2/game/yomi/code` | `gameYomiCode` | 无 | [KakaMemberCenter:1694](../ios/Kaka/KakaMemberCenter.swift#L1694) |
| 查询直播间转盘配置 | POST | `/_v2/game/wheel/config` | `gameWheelConfig` | `anchorId*` | [KakaRoomActivity:769](../ios/Kaka/KakaRoomActivity.swift#L769) |
| 旋转直播间转盘 | POST | `/_v2/game/wheel/rotate` | `gameWheelRotate` | `anchorId*` | [KakaRoomActivity:1104](../ios/Kaka/KakaRoomActivity.swift#L1104) |
| 查询直播间小游戏配置 | POST | `/_v2/game/live/config` | `gameLiveConfig` | 无 | [KakaRoomActivity:774](../ios/Kaka/KakaRoomActivity.swift#L774) |
| 创建直播间小游戏订单 | POST | `/_v2/game/live/order/create` | `gameLiveOrderCreate` | `gameType*`、`anchorId*`、`roomId*` | [KakaRoomActivity:1098](../ios/Kaka/KakaRoomActivity.swift#L1098) |
| 直播间小游戏单局出拳 | POST | `/_v2/game/live/play` | `gameLivePlay` | `orderId*`、`smallRoundNo*`、`userMove*` | [KakaRoomActivity:1082](../ios/Kaka/KakaRoomActivity.swift#L1082) |
| 退出直播间小游戏 | POST | `/_v2/game/live/exit` | `gameLiveExit` | `orderId*` | [KakaRoomActivity:1085](../ios/Kaka/KakaRoomActivity.swift#L1085) |
| 直播间礼物面板-权重列表 | POST | `/_v2/gift/list-by-weight` | `giftListByWeight` | `anchorUserId*` | [KakaRoomActivity:868](../ios/Kaka/KakaRoomActivity.swift#L868) |
| 背包礼物列表 | POST | `/_v2/gift/backpack/list` | `giftBackpackList` | `scene`、`page`、`pageSize` | [KakaRoomActivity:858](../ios/Kaka/KakaRoomActivity.swift#L858)、[KakaServiceBridge:84](../ios/Kaka/KakaServiceBridge.swift#L84) |
| 背包送礼 | POST | `/_v2/gift/backpack/send` | `giftBackpackSend` | `yxAccidList*`、`giftId*`、`num*`、`scene*`、`liveRoomId`、`channelId`、`tempId`、`unlockType`、`pkState` | [KakaRoomActivity:962](../ios/Kaka/KakaRoomActivity.swift#L962) |
| 背包批量送礼 | POST | `/_v2/gift/backpack/send-batch` | `giftBackpackSendBatch` | `items*`、`items.giftId*`、`items.num*`、`yxAccidList*`、`scene*`、`liveRoomId`、`channelId`、`tempId`、`unlockType`、`pkState` | [KakaRoomActivity:889](../ios/Kaka/KakaRoomActivity.swift#L889) |
| 背包红点 | POST | `/_v2/gift/backpack/has-items` | `giftBackpackHasItems` | 无 | [KakaRoomActivity:850](../ios/Kaka/KakaRoomActivity.swift#L850) |
| 礼物列表V4(分类Tab+角标，Live专用) | POST | `/_v2/gift/list-v4` | `giftListV4` | `scene*`、`anchorId`、`roomTempLevel` | [KakaLiveGifts:120](../ios/Kaka/KakaLiveGifts.swift#L120) |
| 礼物列表V3(IM/私call场景) | POST | `/_v2/gift/list-v3` | `giftListV3` | `scene*`、`anchorId`、`roomTempLevel` | [KakaLiveGifts:305](../ios/Kaka/KakaLiveGifts.swift#L305) |
| 礼物博物馆 | POST | `/_v2/gift/museum` | `giftMuseum` | `anchorId*`、`type` | [KakaRoomActivity:339](../ios/Kaka/KakaRoomActivity.swift#L339) |
| 获取快捷送礼推荐 | POST | `/_v2/gift/giftDelivery` | `giftGiftDelivery` | 无 | [KakaRoomActivity:353](../ios/Kaka/KakaRoomActivity.swift#L353) |
| 守护面板聚合 | POST | `/_v2/guardian/panel` | `guardianPanel` | `anchorId*`、`source` | [KakaRoomActivity:821](../ios/Kaka/KakaRoomActivity.swift#L821) |
| 购买续费升级守护 | POST | `/_v2/guardian/purchase` | `guardianPurchase` | `anchorId*`、`levelCode*`、`durationDays*` | [KakaRoomActivity:938](../ios/Kaka/KakaRoomActivity.swift#L938) |
| 守护者列表 | POST | `/_v2/guardian/list` | `guardianList` | `anchorId*`、`pageNum`、`pageSize` | [KakaRoomActivity:336](../ios/Kaka/KakaRoomActivity.swift#L336) |
| 我的守护状态 | POST | `/_v2/guardian/my-status` | `guardianMyStatus` | `anchorId*` | [KakaRoomActivity:334](../ios/Kaka/KakaRoomActivity.swift#L334) |
| 守护等级权益 | POST | `/_v2/guardian/level-privilege` | `guardianLevelPrivilege` | `levelCode*` | [KakaRoomActivity:983](../ios/Kaka/KakaRoomActivity.swift#L983) |
| 发送消息聊天气泡 | POST | `/_v2/guardian/chat-bubble` | `guardianChatBubble` | `scene*`、`targetUserId` | [KakaRoomActivity:825](../ios/Kaka/KakaRoomActivity.swift#L825) |
| 当前生效守护等级 | POST | `/_v2/guardian/active-levels` | `guardianActiveLevels` | 无 | [KakaMemberCenter:544](../ios/Kaka/KakaMemberCenter.swift#L544) |
| 守护勋章显隐切换 | POST | `/_v2/guardian/display` | `guardianDisplay` | `anchorId*`、`displayFlag*` | [KakaRoomActivity:895](../ios/Kaka/KakaRoomActivity.swift#L895) |
| 主播守护数据 | POST | `/_v2/guardian/anchor-data` | `guardianAnchorData` | `anchorId*` | [KakaRoomActivity:827](../ios/Kaka/KakaRoomActivity.swift#L827) |
| 首页装饰位列表(banner/挂件) | POST | `/_v2/home/banner/list` | `homeBannerList` | `types*` | [KakaServiceBridge:94](../ios/Kaka/KakaServiceBridge.swift#L94) |
| 首页标签配置 | POST | `/_v2/home/tags` | `homeTags` | 无 | [KakaMemberCenter:386](../ios/Kaka/KakaMemberCenter.swift#L386) |
| 全服公共聊天室 ID | POST | `/_v2/im/publicChatroomId` | `imPublicChatroomId` | 无 | [KakaRoomChat:1250](../ios/Kaka/KakaRoomChat.swift#L1250) |
| 查询私密消息状态 | POST | `/_v2/im/private/check` | `imPrivateCheck` | `privateIds*` | [KakaNativeRooms:8218](../ios/Kaka/KakaNativeRooms.swift#L8218) |
| 解锁私密消息 | POST | `/_v2/im/private/unlock` | `imPrivateUnlock` | `recordId*`、`privateId*` | [KakaNativeRooms:8224](../ios/Kaka/KakaNativeRooms.swift#L8224) |
| 破冰消息列表 | POST | `/_v2/im/breakIce` | `imBreakIce` | 无 | [KakaNativeRooms:5021](../ios/Kaka/KakaNativeRooms.swift#L5021) |
| 普通聊天消息发送前扣费 | POST | `/_v2/im/cost` | `imCost` | `anchorId*` | [KakaRoomChat:1038](../ios/Kaka/KakaRoomChat.swift#L1038) |
| 补偿发送失败的免费消息额度 | POST | `/_v2/im/restoreFreeUsageLimit` | `imRestoreFreeUsageLimit` | `userYxAccid*` | [KakaRoomChat:1062](../ios/Kaka/KakaRoomChat.swift#L1062) |
| 消息页高价值关系主播 | POST | `/_v2/im/connection/list` | `imConnectionList` | 无 | [KakaMemberCenter:413](../ios/Kaka/KakaMemberCenter.swift#L413) |
| 消息页补位直播主播 | POST | `/_v2/im/live/list` | `imLiveList` | 无 | [KakaMemberCenter:414](../ios/Kaka/KakaMemberCenter.swift#L414) |
| 获取或创建专属客服群 | POST | `/_v2/customer-service/channel` | `customerServiceChannel` | 无 | [KakaMemberCenter:498](../ios/Kaka/KakaMemberCenter.swift#L498) |
| 查询最新待评分客服工单 | POST | `/_v2/customer-service/tickets/pending-rating` | `customerServiceTicketsPendingRating` | 无 | [KakaMemberCenter:407](../ios/Kaka/KakaMemberCenter.swift#L407) |
| 查询指定客服工单评分 | POST | `/_v2/customer-service/tickets/rating` | `customerServiceTicketsRating` | `ticketId*` | [KakaMemberCenter:495](../ios/Kaka/KakaMemberCenter.swift#L495) |
| 提交客服工单评分 | POST | `/_v2/customer-service/tickets/rating/submit` | `customerServiceTicketsRatingSubmit` | `ticketId*`、`score*`、`reason` | [KakaMemberCenter:731](../ios/Kaka/KakaMemberCenter.swift#L731) |
| 直播间开播状态查询 | POST | `/_v2/live/room-status` | `liveRoomStatus` | `channelId*` | [KakaAccountStore:219](../ios/Kaka/KakaAccountStore.swift#L219)、[KakaServiceBridge:26](../ios/Kaka/KakaServiceBridge.swift#L26) |
| 幸运宝箱本周列表 | POST | `/_v2/luckyBox/list` | `luckyBoxList` | 无 | [KakaRoomActivity:809](../ios/Kaka/KakaRoomActivity.swift#L809) |
| 领取幸运宝箱 | POST | `/_v2/luckyBox/claim` | `luckyBoxClaim` | `boxId*` | [KakaRoomActivity:909](../ios/Kaka/KakaRoomActivity.swift#L909) |
| LuckySlots活动详情 | POST | `/_v2/luckySlots/activityDetail` | `luckySlotsActivityDetail` | `liveRoomId` | [KakaRoomActivity:794](../ios/Kaka/KakaRoomActivity.swift#L794) |
| LuckySlots挂件信息 | POST | `/_v2/luckySlots/widgetInfo` | `luckySlotsWidgetInfo` | `liveRoomId` | [KakaRoomActivity:796](../ios/Kaka/KakaRoomActivity.swift#L796) |
| LuckySlots抽奖 | POST | `/_v2/luckySlots/draw` | `luckySlotsDraw` | `ladderSeq*`、`drawCount*`、`liveRoomId` | [KakaRoomActivity:913](../ios/Kaka/KakaRoomActivity.swift#L913) |
| LuckySlots本人中奖记录 | POST | `/_v2/luckySlots/myWinRecords` | `luckySlotsMyWinRecords` | `page`、`size` | [KakaRoomActivity:806](../ios/Kaka/KakaRoomActivity.swift#L806) |
| LuckySlots跑马灯 | POST | `/_v2/luckySlots/marqueeRecords` | `luckySlotsMarqueeRecords` | `activityId` | [KakaRoomActivity:807](../ios/Kaka/KakaRoomActivity.swift#L807) |
| LuckySlots离开挽留弹窗 | POST | `/_v2/luckySlots/retainPopup` | `luckySlotsRetainPopup` | 无 | [KakaNativeRooms:2724](../ios/Kaka/KakaNativeRooms.swift#L2724) |
| LuckySlots推荐主播 | POST | `/_v2/luckySlots/recommendAnchors` | `luckySlotsRecommendAnchors` | `limit` | [KakaMemberCenter:385](../ios/Kaka/KakaMemberCenter.swift#L385) |
| LuckySlots进入直播间智能跳转 | POST | `/_v2/luckySlots/enterLiveRoom` | `luckySlotsEnterLiveRoom` | 无 | [KakaNativeRooms:1680](../ios/Kaka/KakaNativeRooms.swift#L1680) |
| Moments 信息流 | POST | `/_v2/moments/feed` | `momentsFeed` | `cursorId`、`size` | [VavaMoments:25](../ios/Kaka/VavaMoments.swift#L25) |
| 分页查询朋友圈列表 | POST | `/_v2/moments/queryList` | `momentsQueryList` | `officalType*`、`keyword`、`currentPage`、`pageSize`、`onlyImgFlag`、`friendsCircleType` | [VavaMoments:33](../ios/Kaka/VavaMoments.swift#L33) |
| 查询朋友圈单帖详情 | POST | `/_v2/moments/detail` | `momentsDetail` | `id*` | [VavaMoments:943](../ios/Kaka/VavaMoments.swift#L943) |
| 删除本人发布的朋友圈 | POST | `/_v2/moments/delete` | `momentsDelete` | `id*` | [VavaMoments:999](../ios/Kaka/VavaMoments.swift#L999) |
| 盲盒介绍页 | POST | `/_v2/mysteryBox/intro` | `mysteryBoxIntro` | `configId*` | [KakaRoomActivity:876](../ios/Kaka/KakaRoomActivity.swift#L876) |
| 直播间开盲盒 | POST | `/_v2/mysteryBox/draw` | `mysteryBoxDraw` | `configId*`、`count*`、`batchId*`、`roomId` | [KakaRoomActivity:952](../ios/Kaka/KakaRoomActivity.swift#L952) |
| Party房开盲盒 | POST | `/_v2/mysteryBox/party/draw` | `mysteryBoxPartyDraw` | `configId*`、`count*`、`batchId*`、`roomId*` | [KakaRoomActivity:950](../ios/Kaka/KakaRoomActivity.swift#L950) |
| 创建订单 | POST | `/_v2/test/order/create` | `testOrderCreate` | `productId*`、`quantity*`、`couponCode`、`addressId`、`receiver`、`receiver.name`、`receiver.phone`、`receiver.address` | 仅 Debug · [KakaMemberCenter:1993](../ios/Kaka/KakaMemberCenter.swift#L1993) |
| Party 房语言列表 | POST | `/_v2/party/room/language/list` | `partyRoomLanguageList` | 无 | [KakaServiceBridge:36](../ios/Kaka/KakaServiceBridge.swift#L36) |
| Party 房类型列表 | POST | `/_v2/party/room/getRoomTypeList` | `partyRoomGetRoomTypeList` | 无 | [KakaServiceBridge:34](../ios/Kaka/KakaServiceBridge.swift#L34) |
| Party 房麦位模版列表 | POST | `/_v2/party/room/getRoomTempList` | `partyRoomGetRoomTempList` | `type*` | [KakaServiceBridge:38](../ios/Kaka/KakaServiceBridge.swift#L38) |
| Party 房基础配置 | POST | `/_v2/party/room/getPartyBaseConfig` | `partyRoomGetPartyBaseConfig` | 无 | [KakaVoiceCreation:451](../ios/Kaka/KakaVoiceCreation.swift#L451) |
| Party 创房条件 | POST | `/_v2/party/room/getCreateRoomConditions` | `partyRoomGetCreateRoomConditions` | 无 | [KakaServiceBridge:35](../ios/Kaka/KakaServiceBridge.swift#L35) |
| Party 房一键发送词条 | POST | `/_v2/party/room/getQuickPhrases` | `partyRoomGetQuickPhrases` | `audienceType` | [KakaServiceBridge:33](../ios/Kaka/KakaServiceBridge.swift#L33) |
| 活动规则页 | POST | `/_v2/party/room/getRulePageConfigByAct` | `partyRoomGetRulePageConfigByAct` | `belongAct*` | [KakaRoomActivity:802](../ios/Kaka/KakaRoomActivity.swift#L802) |
| 付费弹幕配置 | POST | `/_v2/party/bullet/config` | `partyBulletConfig` | 无 | [KakaRoomActivity:417](../ios/Kaka/KakaRoomActivity.swift#L417) |
| Party 房公告 | POST | `/_v2/party/room/getAnnouncement` | `partyRoomGetAnnouncement` | `roomId*` | [KakaServiceBridge:47](../ios/Kaka/KakaServiceBridge.swift#L47) |
| Party 房麦位列表 | POST | `/_v2/party/seat/list` | `partySeatList` | `roomId*` | [KakaRealtimeMedia:291](../ios/Kaka/KakaRealtimeMedia.swift#L291) |
| Party 房排麦队列 | POST | `/_v2/party/seat/getQueueSeatList` | `partySeatGetQueueSeatList` | `roomId*`、`pageSize`、`offset` | [KakaServiceBridge:52](../ios/Kaka/KakaServiceBridge.swift#L52) |
| Party 房音乐列表 | POST | `/_v2/party/music/list` | `partyMusicList` | `musicType*`、`pageSize`、`offset` | [KakaVoiceRoomMusic:81](../ios/Kaka/KakaVoiceRoomMusic.swift#L81) |
| Party 房音乐设置 | POST | `/_v2/party/music/settings` | `partyMusicSettings` | `roomId*` | [KakaVoiceRoomMusic:89](../ios/Kaka/KakaVoiceRoomMusic.swift#L89) |
| Charm 榜 | POST | `/_v2/party/room/rank/getCharmRanks` | `partyRoomRankGetCharmRanks` | `rankType*` | [KakaServiceBridge:89](../ios/Kaka/KakaServiceBridge.swift#L89) |
| UserRich 榜 | POST | `/_v2/party/room/rank/getUserRichRanks` | `partyRoomRankGetUserRichRanks` | `rankType*` | [KakaServiceBridge:91](../ios/Kaka/KakaServiceBridge.swift#L91) |
| PartyRich 榜 | POST | `/_v2/party/room/rank/getPartyRichRanks` | `partyRoomRankGetPartyRichRanks` | `rankType*`、`periodType` | [KakaServiceBridge:92](../ios/Kaka/KakaServiceBridge.swift#L92) |
| 房间贡献榜 | POST | `/_v2/party/room/rank/getContributionRanks` | `partyRoomRankGetContributionRanks` | `rankType*`、`roomId*`、`periodType` | [KakaServiceBridge:88](../ios/Kaka/KakaServiceBridge.swift#L88) |
| 榜单前三名头像 | POST | `/_v2/party/room/rank/getTop3RanksAvatar` | `partyRoomRankGetTop3RanksAvatar` | 无 | [KakaNativeRooms:7557](../ios/Kaka/KakaNativeRooms.swift#L7557) |
| Room 榜 | POST | `/_v2/party/room/rank/getRoomRanks` | `partyRoomRankGetRoomRanks` | `rankType*`、`periodType` | [KakaServiceBridge:90](../ios/Kaka/KakaServiceBridge.swift#L90) |
| 房间 Honor 榜 | POST | `/_v2/party/room/rank/getHonorRanks` | `partyRoomRankGetHonorRanks` | `rankType*`、`roomId*`、`periodType` | [KakaServiceBridge:87](../ios/Kaka/KakaServiceBridge.swift#L87) |
| Party 房列表 | POST | `/_v2/party/room/list` | `partyRoomList` | `pageSize`、`offset`、`languageCode`、`snapshotId`、`queryParam`、`version` | [KakaServiceBridge:28](../ios/Kaka/KakaServiceBridge.swift#L28) |
| 最近进入的 Party 房 | POST | `/_v2/party/room/recent/list` | `partyRoomRecentList` | `pageSize`、`offset` | [KakaServiceBridge:31](../ios/Kaka/KakaServiceBridge.swift#L31) |
| 关注的人的 Party 房 | POST | `/_v2/party/room/followed/list` | `partyRoomFollowedList` | `pageSize`、`offset` | [KakaServiceBridge:30](../ios/Kaka/KakaServiceBridge.swift#L30) |
| 我的 Party 房 | POST | `/_v2/party/room/getMyRoomAndFamilyInfo` | `partyRoomGetMyRoomAndFamilyInfo` | 无 | [KakaServiceBridge:39](../ios/Kaka/KakaServiceBridge.swift#L39) |
| 热度第一的 Party 房 | POST | `/_v2/party/room/top1/roomId` | `partyRoomTop1RoomId` | 无 | [KakaNativeRooms:1670](../ios/Kaka/KakaNativeRooms.swift#L1670) |
| Party 房上麦任务弹窗 | POST | `/_v2/party/room/getUserTaskPopInfo` | `partyRoomGetUserTaskPopInfo` | `roomId*` | [KakaRoomActivity:374](../ios/Kaka/KakaRoomActivity.swift#L374) |
| Party 首页 Banner | POST | `/_v2/party/room/homeBanner/list` | `partyRoomHomeBannerList` | 无 | [KakaServiceBridge:32](../ios/Kaka/KakaServiceBridge.swift#L32) |
| Party 房在线列表 | POST | `/_v2/party/room/getViewers` | `partyRoomGetViewers` | `roomId*`、`pageSize`、`offset`、`type` | [KakaServiceBridge:57](../ios/Kaka/KakaServiceBridge.swift#L57) |
| Party 房推荐邀请列表 | POST | `/_v2/party/room/getRecommendInviteList` | `partyRoomGetRecommendInviteList` | `roomId*`、`pageSize`、`offset`、`isHostSeat` | [KakaServiceBridge:74](../ios/Kaka/KakaServiceBridge.swift#L74) |
| Party 房资料卡 | POST | `/_v2/party/room/getRoomInfoCard` | `partyRoomGetRoomInfoCard` | `userId*`、`roomId` | [KakaServiceBridge:46](../ios/Kaka/KakaServiceBridge.swift#L46) |
| Party 房关注 / 粉丝列表 | POST | `/_v2/party/room/getFollowInfoList` | `partyRoomGetFollowInfoList` | `followType`、`pageIndex`、`pageSize` | [KakaMemberCenter:417](../ios/Kaka/KakaMemberCenter.swift#L417) |
| Party 房踢出黑名单 | POST | `/_v2/party/room/getKickOutBlacklist` | `partyRoomGetKickOutBlacklist` | `roomId*` | [KakaServiceBridge:58](../ios/Kaka/KakaServiceBridge.swift#L58) |
| Party 房表情 | POST | `/_v2/party/room/getPartyRoomEmojis` | `partyRoomGetPartyRoomEmojis` | 无 | [KakaRoomChat:1332](../ios/Kaka/KakaRoomChat.swift#L1332) |
| Party 房背景图（V1） | POST | `/_v2/party/room/getBgImages` | `partyRoomGetBgImages` | `pageSize`、`offset` | [KakaVoiceRoomManagement:106](../ios/Kaka/KakaVoiceRoomManagement.swift#L106) |
| Party 房背景图（V2） | POST | `/_v2/party/room/v2/getBgImages` | `partyRoomV2GetBgImages` | 无 | [KakaServiceBridge:37](../ios/Kaka/KakaServiceBridge.swift#L37) |
| Party 房当前背景图 | POST | `/_v2/party/room/getRoomBgImage` | `partyRoomGetRoomBgImage` | `roomId*` | [KakaRealtimeMedia:837](../ios/Kaka/KakaRealtimeMedia.swift#L837) |
| 道具背包分页（背包 + 商城合并） | POST | `/_v2/item/page` | `itemPage` | `type`、`pageIndex`、`pageSize`、`needTotalCount` | [KakaMemberCenter:434](../ios/Kaka/KakaMemberCenter.swift#L434) |
| 「我的背包」红点 | POST | `/_v2/item/redDot` | `itemRedDot` | 无 | [KakaMemberCenter:543](../ios/Kaka/KakaMemberCenter.swift#L543) |
| 道具商城详情 | POST | `/_v2/itemShop/detail` | `itemShopDetail` | `shopConfigId` | [KakaMemberCenter:1428](../ios/Kaka/KakaMemberCenter.swift#L1428) |
| 道具商城 SKU | POST | `/_v2/itemShop/getItem` | `itemShopGetItem` | `shopConfigId` | [KakaMemberCenter:1364](../ios/Kaka/KakaMemberCenter.swift#L1364) |
| 活动详情 | POST | `/_v2/activity/getActivityById` | `activityGetActivityById` | `id` | [KakaMemberCenter:884](../ios/Kaka/KakaMemberCenter.swift#L884) |
| 活动实时榜（前 100） | POST | `/_v2/leaderboard/getRealTimeRanking` | `leaderboardGetRealTimeRanking` | `subActivityId*` | [KakaMemberCenter:1404](../ios/Kaka/KakaMemberCenter.swift#L1404) |
| 活动榜我的排名 | POST | `/_v2/leaderboard/getUserRanking` | `leaderboardGetUserRanking` | `subActivityId` | [KakaMemberCenter:1405](../ios/Kaka/KakaMemberCenter.swift#L1405) |
| 礼物架周星 | POST | `/_v2/weeklyStar/giftRack` | `weeklyStarGiftRack` | 无 | [KakaMemberCenter:399](../ios/Kaka/KakaMemberCenter.swift#L399) |
| 游戏留存随机游戏 | POST | `/_v2/gameRetention/go` | `gameRetentionGo` | `gameSize` | [KakaMemberCenter:1724](../ios/Kaka/KakaMemberCenter.swift#L1724) |
| 游戏留存任务面板 | POST | `/_v2/gameRetention/panel` | `gameRetentionPanel` | 无 | [KakaMemberCenter:398](../ios/Kaka/KakaMemberCenter.swift#L398) |
| 游戏留存投注榜 | POST | `/_v2/gameRetention/rank` | `gameRetentionRank` | `type` | [KakaMemberCenter:397](../ios/Kaka/KakaMemberCenter.swift#L397) |
| Party 用户资料 | POST | `/_v2/party/user/get` | `partyUserGet` | `userId*` | [KakaMemberCenter:432](../ios/Kaka/KakaMemberCenter.swift#L432)、[KakaRoomActivity:836](../ios/Kaka/KakaRoomActivity.swift#L836) |
| 用户主页权益列表 | POST | `/_v2/party/user/privilegeList` | `partyUserPrivilegeList` | `targetUserId*`、`type*` | [KakaRoomActivity:843](../ios/Kaka/KakaRoomActivity.swift#L843) |
| 用户主页座驾卡片 | POST | `/_v2/party/user/vehicleCard` | `partyUserVehicleCard` | `targetUserId*` | [KakaRoomActivity:838](../ios/Kaka/KakaRoomActivity.swift#L838) |
| 宝石流水记录 | POST | `/_v2/gem/exchange/record` | `gemExchangeRecord` | `pageIndex`、`pageSize`、`offset` | [KakaMemberCenter:445](../ios/Kaka/KakaMemberCenter.swift#L445) |
| Party 礼物架 | POST | `/_v2/party/gift/getPartyRoomGift` | `partyGiftGetPartyRoomGift` | `showType`、`apiVersion`、`roomId`、`showMysteryBox` | [KakaLiveGifts:461](../ios/Kaka/KakaLiveGifts.swift#L461)、[KakaRoomActivity:864](../ios/Kaka/KakaRoomActivity.swift#L864) |
| Party 快捷送礼礼物 | POST | `/_v2/party/gift/quickGiftList` | `partyGiftQuickGiftList` | `roomId` | [KakaRoomActivity:372](../ios/Kaka/KakaRoomActivity.swift#L372) |
| Party 活动创建页配置 | POST | `/_v2/party/event/createConfig` | `partyEventCreateConfig` | 无 | [KakaMemberCenter:1574](../ios/Kaka/KakaMemberCenter.swift#L1574) |
| Party 活动详情 | POST | `/_v2/party/event/detail` | `partyEventDetail` | `eventId*` | [KakaMemberCenter:1433](../ios/Kaka/KakaMemberCenter.swift#L1433) |
| Party 活动 Event Center 列表 | POST | `/_v2/party/event/list` | `partyEventList` | `page`、`size` | [KakaMemberCenter:411](../ios/Kaka/KakaMemberCenter.swift#L411) |
| Party 活动 I Created 列表 | POST | `/_v2/party/event/my/created` | `partyEventMyCreated` | `page`、`size` | [KakaMemberCenter:410](../ios/Kaka/KakaMemberCenter.swift#L410) |
| Party 活动 I Subscribed 列表 | POST | `/_v2/party/event/my/subscribed` | `partyEventMySubscribed` | `page`、`size` | [KakaMemberCenter:409](../ios/Kaka/KakaMemberCenter.swift#L409) |
| 主页座驾墙 | POST | `/_v2/vehicle/wall` | `vehicleWall` | `userId*` | [KakaMemberCenter:435](../ios/Kaka/KakaMemberCenter.swift#L435) |
| 座驾墙未读红点 | POST | `/_v2/vehicle/unread` | `vehicleUnread` | 无 | [KakaMemberCenter:546](../ios/Kaka/KakaMemberCenter.swift#L546) |
| 我的 Club 申请 | POST | `/_v2/club/myApplications` | `clubMyApplications` | 无 | [KakaMemberCenter:426](../ios/Kaka/KakaMemberCenter.swift#L426) |
| Club 任务面板 | POST | `/_v2/club/task/panel` | `clubTaskPanel` | `clubId`、`imTeamId` | [KakaMemberCenter:1417](../ios/Kaka/KakaMemberCenter.swift#L1417) |
| Club 卡片 | POST | `/_v2/club/card` | `clubCard` | `clubId`、`imTeamId`、`ownerUserId` | [KakaMemberCenter:1416](../ios/Kaka/KakaMemberCenter.swift#L1416) |
| Club 成员列表 | POST | `/_v2/club/members` | `clubMembers` | `clubId`、`imTeamId`、`page`、`size` | [KakaMemberCenter:1421](../ios/Kaka/KakaMemberCenter.swift#L1421) |
| Club 成员资料卡 | POST | `/_v2/club/memberCard` | `clubMemberCard` | `userId`、`yxAccid`、`clubId`、`imTeamId` | [KakaMemberCenter:1277](../ios/Kaka/KakaMemberCenter.swift#L1277) |
| Party 房幸运数字配置 | POST | `/_v2/party/luckyNumber/getConfig` | `partyLuckyNumberGetConfig` | `roomId*` | [KakaRoomActivity:381](../ios/Kaka/KakaRoomActivity.swift#L381) |
| Party 房幸运数字中奖记录 | POST | `/_v2/party/luckyNumber/history` | `partyLuckyNumberHistory` | `roomId*`、`pageNo`、`pageSize` | [KakaRoomActivity:386](../ios/Kaka/KakaRoomActivity.swift#L386) |
| 「我的背包」已读 | POST | `/_v2/item/markRead` | `itemMarkRead` | 无 | [KakaMemberCenter:706](../ios/Kaka/KakaMemberCenter.swift#L706) |
| 主页座驾墙已读 | POST | `/_v2/vehicle/markRead` | `vehicleMarkRead` | 无 | [KakaMemberCenter:711](../ios/Kaka/KakaMemberCenter.swift#L711) |
| 游戏留存心跳 | POST | `/_v2/gameRetention/heartbeat` | `gameRetentionHeartbeat` | `seconds*` | [KakaMemberCenter:1785](../ios/Kaka/KakaMemberCenter.swift#L1785) |
| 道具穿戴 / 卸下 | POST | `/_v2/item/ops` | `itemOps` | `type*`、`id*` | [KakaMemberCenter:898](../ios/Kaka/KakaMemberCenter.swift#L898) |
| 收藏 / 取消收藏音乐 | POST | `/_v2/party/music/like` | `partyMusicLike` | `songId*`、`type*`、`musicType` | [KakaVoiceRoomMusic:108](../ios/Kaka/KakaVoiceRoomMusic.swift#L108) |
| 上传本地音乐 | POST | `/_v2/party/music/uploadLocalMusic` | `partyMusicUploadLocalMusic` | `roomId*`、`musicList*`、`musicList.songName`、`musicList.musicUrl`、`musicList.durationSeconds`、`musicList.fileFormat` | [KakaVoiceRoomMusic:167](../ios/Kaka/KakaVoiceRoomMusic.swift#L167) |
| 删除本地音乐 | POST | `/_v2/party/music/removeLocalMusic` | `partyMusicRemoveLocalMusic` | `musicIdList*` | [KakaVoiceRoomMusic:128](../ios/Kaka/KakaVoiceRoomMusic.swift#L128) |
| 解除踢出拉黑 | POST | `/_v2/party/room/removeKickOutBlacklist` | `partyRoomRemoveKickOutBlacklist` | `roomId*`、`targetUserId*` | [KakaServiceBridge:63](../ios/Kaka/KakaServiceBridge.swift#L63) |
| Party 活动取消预约 | POST | `/_v2/party/event/unsubscribe` | `partyEventUnsubscribe` | `eventId*` | [KakaMemberCenter:1160](../ios/Kaka/KakaMemberCenter.swift#L1160) |
| 保存 Party 房幸运数字配置 | POST | `/_v2/party/luckyNumber/saveConfig` | `partyLuckyNumberSaveConfig` | `roomId*`、`numberRangeCode`、`luckyNumber`、`adminCanSet` | [KakaRoomActivity:497](../ios/Kaka/KakaRoomActivity.swift#L497) |
| Party 佩戴 / 取消佩戴勋章 | POST | `/_v2/party/user/wearMedal` | `partyUserWearMedal` | `medalIds`、`wearStatus*` | [KakaMemberCenter:904](../ios/Kaka/KakaMemberCenter.swift#L904) |
| 修改 Party 房公告 | POST | `/_v2/party/room/editAnnouncement` | `partyRoomEditAnnouncement` | `roomId*`、`announcement` | [KakaServiceBridge:48](../ios/Kaka/KakaServiceBridge.swift#L48) |
| 设置 Party 房背景图 | POST | `/_v2/party/room/setBgImages` | `partyRoomSetBgImages` | `roomId*`、`bgImgId*` | [KakaServiceBridge:51](../ios/Kaka/KakaServiceBridge.swift#L51) |
| 邀请进 Party 房 | POST | `/_v2/party/room/inviteUserRoom` | `partyRoomInviteUserRoom` | `inviteYxAccIds*`、`roomId*` | [KakaServiceBridge:75](../ios/Kaka/KakaServiceBridge.swift#L75) |
| Party 房进场特效 | POST | `/_v2/party/room/openEffect` | `partyRoomOpenEffect` | `type`、`roomId*` | [KakaNativeRooms:2484](../ios/Kaka/KakaNativeRooms.swift#L2484) |
| 同款坐骑快捷推送配置 | POST | `/_v2/mount/quick/config` | `mountQuickConfig` | `yxRoomId` | [KakaMemberCenter:547](../ios/Kaka/KakaMemberCenter.swift#L547) |
| 撤回 Party 房公屏消息 | POST | `/_v2/party/msg/delete` | `partyMsgDelete` | `roomId*`、`msgIdServer*`、`msgTimetag*`、`fromAccid*` | [KakaNativeRooms:5613](../ios/Kaka/KakaNativeRooms.swift#L5613) |
| Party 房幸运数字抽数 | POST | `/_v2/party/luckyNumber/generate` | `partyLuckyNumberGenerate` | `roomId*` | [KakaRoomActivity:488](../ios/Kaka/KakaRoomActivity.swift#L488) |
| Party 活动分享 | POST | `/_v2/party/event/share` | `partyEventShare` | `eventId*`、`inviteYxAccIds*` | [KakaMemberCenter:1654](../ios/Kaka/KakaMemberCenter.swift#L1654) |
| Party 活动创建 | POST | `/_v2/party/event/create` | `partyEventCreate` | `partyRoomId*`、`title*`、`description`、`coverUrl*`、`startTimeMs*`、`endTimeMs*` | [KakaMemberCenter:1598](../ios/Kaka/KakaMemberCenter.swift#L1598) |
| Party 活动编辑 | POST | `/_v2/party/event/edit` | `partyEventEdit` | `eventId*`、`title`、`description`、`coverUrl`、`startTimeMs`、`endTimeMs` | [KakaMemberCenter:1603](../ios/Kaka/KakaMemberCenter.swift#L1603) |
| Party 活动取消 | POST | `/_v2/party/event/cancel` | `partyEventCancel` | `eventId*` | [KakaMemberCenter:1154](../ios/Kaka/KakaMemberCenter.swift#L1154) |
| Party 活动预约 | POST | `/_v2/party/event/subscribe` | `partyEventSubscribe` | `eventId*` | [KakaMemberCenter:1161](../ios/Kaka/KakaMemberCenter.swift#L1161) |
| Club 申请加入 | POST | `/_v2/club/apply` | `clubApply` | `clubId*` | [KakaMemberCenter:1243](../ios/Kaka/KakaMemberCenter.swift#L1243) |
| Club 申请退出 | POST | `/_v2/club/exit/request` | `clubExitRequest` | `clubId*` | [KakaMemberCenter:1247](../ios/Kaka/KakaMemberCenter.swift#L1247) |
| 创建 Party 房 | POST | `/_v2/party/room/create` | `partyRoomCreate` | `roomName*`、`roomAvatar`、`greetingMessage*`、`roomLanguage*`、`roomTempId`、`roomType`、`bgImgId` | [KakaServiceBridge:43](../ios/Kaka/KakaServiceBridge.swift#L43) |
| 修改 Party 房资料 | POST | `/_v2/party/room/updateRoom` | `partyRoomUpdateRoom` | `roomId*`、`roomName`、`greetingMessage`、`roomLanguage`、`roomAvatar`、`roomType` | [KakaServiceBridge:40](../ios/Kaka/KakaServiceBridge.swift#L40) |
| Party 房锁房 / 解锁 | POST | `/_v2/party/room/lockRoom` | `partyRoomLockRoom` | `roomId*`、`lockRoomFlag*`、`password` | [KakaServiceBridge:49](../ios/Kaka/KakaServiceBridge.swift#L49) |
| 播放 / 暂停音乐 | POST | `/_v2/party/music/play` | `partyMusicPlay` | `songId`、`roomId*`、`musicType`、`playMode`、`volume`、`actionType*` | [KakaVoiceRoomMusic:114](../ios/Kaka/KakaVoiceRoomMusic.swift#L114) |
| 修改音乐播放设置 | POST | `/_v2/party/music/update` | `partyMusicUpdate` | `roomId*`、`songId`、`volume`、`playMode`、`playStatus` | [KakaVoiceRoomMusic:125](../ios/Kaka/KakaVoiceRoomMusic.swift#L125) |
| 开启 / 关闭音乐 | POST | `/_v2/party/music/enableMusic` | `partyMusicEnableMusic` | `roomId*`、`isEnable*`、`yxRoomId*` | [KakaVoiceRoomMusic:106](../ios/Kaka/KakaVoiceRoomMusic.swift#L106) |
| 修改 Party 申请上麦开关 | POST | `/_v2/party/room/updateOnSeatEnable` | `partyRoomUpdateOnSeatEnable` | `roomId*`、`enable*` | [KakaServiceBridge:50](../ios/Kaka/KakaServiceBridge.swift#L50) |
| 关闭 Party 接待位 | POST | `/_v2/party/seat/closeHostSeat` | `partySeatCloseHostSeat` | `roomId*`、`yxRoomId*`、`seatIndex`、`roomTempId` | [KakaServiceBridge:68](../ios/Kaka/KakaServiceBridge.swift#L68) |
| 放弃 Party 排麦申请 | POST | `/_v2/party/seat/giveUpQueueSeat` | `partySeatGiveUpQueueSeat` | `roomId*`、`yxRoomId*` | [KakaRealtimeMedia:620](../ios/Kaka/KakaRealtimeMedia.swift#L620) |
| 锁定或解锁 Party 麦位 | POST | `/_v2/party/seat/lockSeat` | `partySeatLockSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`operatorType*`、`roomTempId` | [KakaServiceBridge:70](../ios/Kaka/KakaServiceBridge.swift#L70) |
| 拒绝 Party 排麦申请 | POST | `/_v2/party/seat/refuseQueueSeat` | `partySeatRefuseQueueSeat` | `roomId*`、`targetUserId*`、`yxRoomId*` | [KakaServiceBridge:55](../ios/Kaka/KakaServiceBridge.swift#L55) |
| 同意 Party 上麦申请 | POST | `/_v2/party/seat/agreeSeat` | `partySeatAgreeSeat` | `roomId*`、`seatIndex*`、`targetUserId*`、`operatorType*`、`yxRoomId*`、`roomTempId` | [KakaServiceBridge:53](../ios/Kaka/KakaServiceBridge.swift#L53) |
| Party 下麦 | POST | `/_v2/party/seat/downSeat` | `partySeatDownSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`isSelf`、`roomTempId`、`isAdmin` | [KakaRealtimeMedia:627](../ios/Kaka/KakaRealtimeMedia.swift#L627) |
| Party 抱上麦或抱下麦 | POST | `/_v2/party/seat/holdSeat` | `partySeatHoldSeat` | `roomId*`、`seatIndex*`、`targetUserId*`、`operatorType*`、`yxRoomId*`、`roomTempId` | [KakaServiceBridge:72](../ios/Kaka/KakaServiceBridge.swift#L72) |
| 申请 Party 上麦 | POST | `/_v2/party/seat/onSeat` | `partySeatOnSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`isSelf`、`roomTempId`、`isAdmin` | [KakaRealtimeMedia:591](../ios/Kaka/KakaRealtimeMedia.swift#L591) |
| 禁用或解禁 Party 麦克风 | POST | `/_v2/party/seat/prohibitSeat` | `partySeatProhibitSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`operatorType*`、`roomTempId` | [KakaServiceBridge:64](../ios/Kaka/KakaServiceBridge.swift#L64) |
| 更新 Party 麦位媒体开关 | POST | `/_v2/party/seat/updateMedia` | `partySeatUpdateMedia` | `roomId*`、`seatIndex*`、`type*`、`enable*`、`yxRoomId*` | [KakaRealtimeMedia:642](../ios/Kaka/KakaRealtimeMedia.swift#L642) |
| 进入 Party 房间 | POST | `/_v2/party/room/enter` | `partyRoomEnter` | `roomId*`、`password`、`roomTempId`、`isAnchor` | [KakaAccountStore:210](../ios/Kaka/KakaAccountStore.swift#L210)、[KakaRealtimeMedia:775](../ios/Kaka/KakaRealtimeMedia.swift#L775) |
| 退出 Party 房间 | POST | `/_v2/party/room/exitRoom` | `partyRoomExitRoom` | `roomId*`、`seatIndex*`、`yxRoomId*` | [KakaRealtimeMedia:806](../ios/Kaka/KakaRealtimeMedia.swift#L806) |
| 将用户踢出 Party 房间 | POST | `/_v2/party/room/kickOutRoom` | `partyRoomKickOutRoom` | `roomId*`、`seatIndex*`、`targetUserId*`、`yxRoomId*`、`banType` | [KakaServiceBridge:61](../ios/Kaka/KakaServiceBridge.swift#L61) |
| 设置或撤销 Party 房管 | POST | `/_v2/party/room/setAdmin` | `partyRoomSetAdmin` | `roomId*`、`userId*`、`operationType*` | [KakaServiceBridge:59](../ios/Kaka/KakaServiceBridge.swift#L59) |
| 切换麦位 | POST | `/_v2/party/seat/exchangeSeat` | `partySeatExchangeSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`operatorType*`、`seatType*`、`roomTempId*` | [KakaRealtimeMedia:605](../ios/Kaka/KakaRealtimeMedia.swift#L605) |
| 邀请用户上麦 | POST | `/_v2/party/seat/inviteOnSeat` | `partySeatInviteOnSeat` | `roomId*`、`seatIndex*`、`targetUserId*`、`operatorType*`、`yxRoomId*`、`roomTempId*` | [KakaVoiceRoomModeration:568](../ios/Kaka/KakaVoiceRoomModeration.swift#L568) |
| 响应视频位邀请 | POST | `/_v2/party/seat/respondInvite` | `partySeatRespondInvite` | `roomId*`、`yxRoomId*`、`seatIndex*`、`inviteId*`、`action*`、`roomTempId` | [KakaNativeRooms:4091](../ios/Kaka/KakaNativeRooms.swift#L4091) |
| 设置接待位 | POST | `/_v2/party/seat/setHostSeat` | `partySeatSetHostSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`roomTempId` | [KakaServiceBridge:66](../ios/Kaka/KakaServiceBridge.swift#L66) |
| 切换房间模板 | POST | `/_v2/party/seat/switchRoomTemp` | `partySeatSwitchRoomTemp` | `roomId*`、`yxRoomId*`、`roomTempId*`、`oldTempId` | [KakaRealtimeMedia:312](../ios/Kaka/KakaRealtimeMedia.swift#L312) |
| 宝石兑换钻石 | POST | `/_v2/gem/exchangeDiamond` | `gemExchangeDiamond` | `gemNum*` | [KakaMemberCenter:655](../ios/Kaka/KakaMemberCenter.swift#L655) |
| 购买商城道具 | POST | `/_v2/itemShop/purchase` | `itemShopPurchase` | `shopConfigId*`、`skuId*`、`quantity*` | [KakaMemberCenter:1371](../ios/Kaka/KakaMemberCenter.swift#L1371) |
| 领取游戏留存任务奖励 | POST | `/_v2/gameRetention/claim` | `gameRetentionClaim` | `taskId*` | [KakaMemberCenter:893](../ios/Kaka/KakaMemberCenter.swift#L893) |
| 领取全部已完成的游戏留存任务奖励 | POST | `/_v2/gameRetention/claimAll` | `gameRetentionClaimAll` | 无 | [KakaMemberCenter:688](../ios/Kaka/KakaMemberCenter.swift#L688) |
| 发送付费弹幕 | POST | `/_v2/party/bullet/send` | `partyBulletSend` | `roomId*`、`content*`、`bulletScope*`、`originBillId`、`yxRoomId*`、`hostUserId*` | [KakaRoomActivity:622](../ios/Kaka/KakaRoomActivity.swift#L622) |
| Party背包送礼 | POST | `/_v2/party/gift/sendGiftFromBackpack` | `partyGiftSendGiftFromBackpack` | `giftId*`、`num*`、`yxAccidList*`、`roomId*` | [KakaRoomActivity:960](../ios/Kaka/KakaRoomActivity.swift#L960) |
| Party付费及幸运送礼 | POST | `/_v2/party/gift/sendGift` | `partyGiftSendGift` | `yxAccidList*`、`giftId*`、`num*`、`scene`、`roomId*`、`hitTargetUserId`、`hitTargetYxAccid` | [KakaLiveGifts:507](../ios/Kaka/KakaLiveGifts.swift#L507) |
| 派对 PK 模板列表 | POST | `/_v2/party/battle/templates` | `partyBattleTemplates` | 无 | [KakaRoomActivity:395](../ios/Kaka/KakaRoomActivity.swift#L395) |
| 派对 PK 结算详情 | POST | `/_v2/party/battle/settlement` | `partyBattleSettlement` | `pkId*` | [KakaRoomActivity:402](../ios/Kaka/KakaRoomActivity.swift#L402) |
| 派对 PK 上麦申请列表 | POST | `/_v2/party/battle/applications` | `partyBattleApplications` | `roomId*` | [KakaRoomActivity:406](../ios/Kaka/KakaRoomActivity.swift#L406) |
| 派对 PK 状态 | POST | `/_v2/party/battle/state` | `partyBattleState` | `roomId*` | [KakaRoomActivity:389](../ios/Kaka/KakaRoomActivity.swift#L389) |
| 发起派对 PK | POST | `/_v2/party/battle/start` | `partyBattleStart` | `roomId*`、`templateId*`、`durationSec*`、`hostInitialTeam` | [KakaRoomActivity:640](../ios/Kaka/KakaRoomActivity.swift#L640) |
| 立即开始派对 PK | POST | `/_v2/party/battle/startNow` | `partyBattleStartNow` | `pkId*` | [KakaRoomActivity:646](../ios/Kaka/KakaRoomActivity.swift#L646) |
| 强制结束派对 PK | POST | `/_v2/party/battle/forceEnd` | `partyBattleForceEnd` | `pkId*` | [KakaRoomActivity:657](../ios/Kaka/KakaRoomActivity.swift#L657) |
| 审核派对 PK 上麦申请 | POST | `/_v2/party/battle/approveApply` | `partyBattleApproveApply` | `pkId*`、`applyId*`、`approve*` | [KakaRoomActivity:652](../ios/Kaka/KakaRoomActivity.swift#L652) |
| 宝箱领奖状态确认 | POST | `/_v2/party/megaJackpot/rewardConfirm` | `partyMegaJackpotRewardConfirm` | `boxId*` | [KakaRoomActivity:740](../ios/Kaka/KakaRoomActivity.swift#L740) |
| 宝箱离房兼容接口 | POST | `/_v2/party/megaJackpot/leave` | `partyMegaJackpotLeave` | `boxId*` | [KakaRoomActivity:756](../ios/Kaka/KakaRoomActivity.swift#L756) |
| 宝箱房间状态 | POST | `/_v2/party/megaJackpot/roomState` | `partyMegaJackpotRoomState` | `roomId*` | [KakaRoomActivity:429](../ios/Kaka/KakaRoomActivity.swift#L429) |
| 宝箱详情 | POST | `/_v2/party/megaJackpot/detail` | `partyMegaJackpotDetail` | `boxId*` | [KakaRoomActivity:432](../ios/Kaka/KakaRoomActivity.swift#L432) |
| 宝箱开奖结果 | POST | `/_v2/party/megaJackpot/result` | `partyMegaJackpotResult` | `boxId*` | [KakaRoomActivity:435](../ios/Kaka/KakaRoomActivity.swift#L435) |
| 宝箱购票 | POST | `/_v2/party/megaJackpot/buyTicket` | `partyMegaJackpotBuyTicket` | `boxId*`、`ticketCount*`、`requestId*` | [KakaRoomActivity:746](../ios/Kaka/KakaRoomActivity.swift#L746) |
| 幸运转盘配置 | POST | `/_v2/party/superWheel/config` | `partySuperWheelConfig` | 无 | [KakaRoomActivity:422](../ios/Kaka/KakaRoomActivity.swift#L422) |
| 幸运转盘状态 | POST | `/_v2/party/superWheel/state` | `partySuperWheelState` | `roomId*` | [KakaRoomActivity:425](../ios/Kaka/KakaRoomActivity.swift#L425) |
| 开启幸运转盘 | POST | `/_v2/party/superWheel/open` | `partySuperWheelOpen` | `roomId*`、`entryFee*` | [KakaRoomActivity:724](../ios/Kaka/KakaRoomActivity.swift#L724) |
| 加入幸运转盘 | POST | `/_v2/party/superWheel/join` | `partySuperWheelJoin` | `roundId*` | [KakaRoomActivity:727](../ios/Kaka/KakaRoomActivity.swift#L727) |
| 幸运转盘加注 | POST | `/_v2/party/superWheel/bet` | `partySuperWheelBet` | `roundId*`、`amount*` | [KakaRoomActivity:732](../ios/Kaka/KakaRoomActivity.swift#L732) |
| Party 房可选游戏列表 | POST | `/_v2/party/room/game/list` | `partyRoomGameList` | `roomId*` | [KakaRoomActivity:444](../ios/Kaka/KakaRoomActivity.swift#L444) |
| Party 房游戏状态 | POST | `/_v2/party/room/game/status` | `partyRoomGameStatus` | `roomId*` | [KakaRoomActivity:440](../ios/Kaka/KakaRoomActivity.swift#L440) |
| 开启 Party 房游戏 | POST | `/_v2/party/room/game/start` | `partyRoomGameStart` | `roomId*`、`expectedVersion*`、`operationId*`、`gameId*` | [KakaRoomActivity:708](../ios/Kaka/KakaRoomActivity.swift#L708) |
| 切换 Party 房游戏 | POST | `/_v2/party/room/game/change` | `partyRoomGameChange` | `roomId*`、`expectedVersion*`、`operationId*`、`gameId*` | [KakaRoomActivity:712](../ios/Kaka/KakaRoomActivity.swift#L712) |
| 关闭 Party 房游戏 | POST | `/_v2/party/room/game/close` | `partyRoomGameClose` | `roomId*`、`expectedVersion*`、`operationId*` | [KakaRoomActivity:604](../ios/Kaka/KakaRoomActivity.swift#L604) |
| 查询 Party 房节目单 | POST | `/_v2/party/program/list` | `partyProgramList` | `roomId*`、`mode` | [KakaRoomActivity:359](../ios/Kaka/KakaRoomActivity.swift#L359) |
| 查询节目候选表演者 | POST | `/_v2/party/program/performers` | `partyProgramPerformers` | `roomId*` | [KakaRoomActivity:363](../ios/Kaka/KakaRoomActivity.swift#L363) |
| 创建 Party 房节目 | POST | `/_v2/party/program/create` | `partyProgramCreate` | `roomId*`、`programName*`、`performerId*`、`requestId*`、`mode` | [KakaRoomActivity:539](../ios/Kaka/KakaRoomActivity.swift#L539) |
| 编辑 Party 房节目 | POST | `/_v2/party/program/update` | `partyProgramUpdate` | `roomId*`、`programId*`、`programName*`、`performerId*`、`expectedEditVersion*`、`mode` | [KakaRoomActivity:534](../ios/Kaka/KakaRoomActivity.swift#L534) |
| 删除 Party 房节目 | POST | `/_v2/party/program/delete` | `partyProgramDelete` | `roomId*`、`programId*`、`expectedEditVersion`、`mode` | [KakaRoomActivity:564](../ios/Kaka/KakaRoomActivity.swift#L564) |
| 启用或停用 Party 房节目单 | POST | `/_v2/party/program/setEnabled` | `partyProgramSetEnabled` | `roomId*`、`enabled*`、`expectedRoomRevision`、`mode` | [KakaRoomActivity:513](../ios/Kaka/KakaRoomActivity.swift#L513) |
| 记录节目想看 | POST | `/_v2/party/program/want` | `partyProgramWant` | `roomId*`、`programId*`、`mode` | [KakaRoomActivity:551](../ios/Kaka/KakaRoomActivity.swift#L551) |
| 标记 Party 房节目单已读 | POST | `/_v2/party/program/read` | `partyProgramRead` | `roomId*`、`seenCreationVersion*`、`mode` | [KakaRoomActivity:368](../ios/Kaka/KakaRoomActivity.swift#L368) |
| 查询节目赞助订单状态 | POST | `/_v2/party/program/sponsorStatus` | `partyProgramSponsorStatus` | `roomId*`、`requestId*` | [KakaRoomActivity:1160](../ios/Kaka/KakaRoomActivity.swift#L1160) |
| 充值钻石套餐列表 | POST | `/_v2/pay/rechargeList` | `payRechargeList` | 无 | [KakaCommerce:156](../ios/Kaka/KakaCommerce.swift#L156) |
| 创建充值订单 | POST | `/_v2/pay/createOrder` | `payCreateOrder` | `vipFlag*`、`skuInfoId*`、`productId*`、`paymentMethodType*`、`showType` | [KakaCommerce:279](../ios/Kaka/KakaCommerce.swift#L279) |
| 订单状态(轮询) | POST | `/_v2/pay/orderStatus` | `payOrderStatus` | `orderCode*` | [KakaCommerce:354](../ios/Kaka/KakaCommerce.swift#L354) |
| iOS 内购验单 | POST | `/_v2/pay/verifyIosPurchase` | `payVerifyIosPurchase` | `transactionId*`、`payload*`、`callbackResult*` | [KakaCommerce:330](../ios/Kaka/KakaCommerce.swift#L330) |
| 引导用常用充值档 | POST | `/_v2/pay/commonRecharge` | `payCommonRecharge` | 无 | [KakaCommerce:173](../ios/Kaka/KakaCommerce.swift#L173) |
| Special Offer 状态与配置 | POST | `/_v2/pay/special-offer/state` | `paySpecialOfferState` | 无 | [KakaNativeStudio:2258](../ios/Kaka/KakaNativeStudio.swift#L2258) |
| Special Offer 触发上报 | POST | `/_v2/pay/special-offer/trigger` | `paySpecialOfferTrigger` | 无 | [KakaNativeStudio:2275](../ios/Kaka/KakaNativeStudio.swift#L2275) |
| Special Offer 重置 | POST | `/_v2/pay/special-offer/reset` | `paySpecialOfferReset` | 无 | [KakaCommerce:347](../ios/Kaka/KakaCommerce.swift#L347) |
| 根据目标等级获取充值挡位 | POST | `/_v2/pay/partyRoomRecharge` | `payPartyRoomRecharge` | `roomTempLevel` | [KakaVoiceCreation:328](../ios/Kaka/KakaVoiceCreation.swift#L328) |
| 查询充值返奖记录 | POST | `/_v2/rechargeIncentive/info` | `rechargeIncentiveInfo` | 无 | [KakaMemberCenter:448](../ios/Kaka/KakaMemberCenter.swift#L448) |
| 领取一笔充值返奖 | POST | `/_v2/rechargeIncentive/claim` | `rechargeIncentiveClaim` | `recordId*` | [KakaMemberCenter:919](../ios/Kaka/KakaMemberCenter.swift#L919) |
| 代充服务商列表 | POST | `/_v2/agent/getAgentUserList` | `agentGetAgentUserList` | `keyword` | [KakaMemberCenter:447](../ios/Kaka/KakaMemberCenter.swift#L447) |
| 查询首充礼包入口及档位 | POST | `/_v2/firstPack/getEntryInfo` | `firstPackGetEntryInfo` | `source` | [KakaCommerce:244](../ios/Kaka/KakaCommerce.swift#L244)、[KakaMemberCenter:406](../ios/Kaka/KakaMemberCenter.swift#L406) |
| 领取首充礼包分日奖励 | POST | `/_v2/firstPack/claim` | `firstPackClaim` | `rewardDay*`、`source` | [KakaMemberCenter:895](../ios/Kaka/KakaMemberCenter.swift#L895) |
| 获取金库入口状态 | POST | `/_v2/rebate/hasUnclaimed` | `rebateHasUnclaimed` | 无 | [KakaMemberCenter:540](../ios/Kaka/KakaMemberCenter.swift#L540) |
| 获取金库投资计划 | POST | `/_v2/rebate/investPlans` | `rebateInvestPlans` | `searchValue` | [KakaCommerce:239](../ios/Kaka/KakaCommerce.swift#L239)、[KakaMemberCenter:453](../ios/Kaka/KakaMemberCenter.swift#L453) |
| 一键领取今日金库返利 | POST | `/_v2/rebate/claim` | `rebateClaim` | 无 | [KakaMemberCenter:672](../ios/Kaka/KakaMemberCenter.swift#L672) |
| 获取金库历史计划 | POST | `/_v2/rebate/rebateHistory` | `rebateRebateHistory` | 无 | [KakaMemberCenter:452](../ios/Kaka/KakaMemberCenter.swift#L452) |
| 获取今日金库返利详情 | POST | `/_v2/rebate/today` | `rebateToday` | 无 | [KakaMemberCenter:454](../ios/Kaka/KakaMemberCenter.swift#L454) |
| 获取进行中的金库计划 | POST | `/_v2/rebate/plans` | `rebatePlans` | 无 | [KakaMemberCenter:451](../ios/Kaka/KakaMemberCenter.swift#L451) |
| 获取金库领取流水 | POST | `/_v2/rebate/history` | `rebateHistory` | `page`、`size` | [KakaMemberCenter:450](../ios/Kaka/KakaMemberCenter.swift#L450) |
| 房间火箭当前状态 | POST | `/_v2/rocket/state` | `rocketState` | `roomId*`、`roomType` | [KakaRoomActivity:780](../ios/Kaka/KakaRoomActivity.swift#L780) |
| 火箭礼物面板 | POST | `/_v2/rocket/giftPanel` | `rocketGiftPanel` | `roomType`、`roomId` | [KakaRoomActivity:783](../ios/Kaka/KakaRoomActivity.swift#L783) |
| 火箭可领奖列表 | POST | `/_v2/rocket/claim/list` | `rocketClaimList` | `roomId*`、`roomType` | [KakaRoomActivity:788](../ios/Kaka/KakaRoomActivity.swift#L788) |
| 火箭瓜分资格 | POST | `/_v2/rocket/claim/eligibility` | `rocketClaimEligibility` | `roomId*`、`periodNo`、`roomType` | [KakaRoomActivity:790](../ios/Kaka/KakaRoomActivity.swift#L790) |
| 火箭开奖宝箱领奖 | POST | `/_v2/rocket/claim` | `rocketClaim` | `claimId*` | [KakaRoomActivity:905](../ios/Kaka/KakaRoomActivity.swift#L905) |
| 动态列表 | POST | `/_v2/test/feed/list` | `testFeedList` | `pageNum*`、`pageSize*`、`tagFilter`、`onlyVip` | 仅 Debug · [KakaMemberCenter:1982](../ios/Kaka/KakaMemberCenter.swift#L1982) |
| 回声测试 | GET | `/_v2/test/echo` | `testEcho` | `msg`、`times` | 仅 Debug · [KakaMemberCenter:1969](../ios/Kaka/KakaMemberCenter.swift#L1969) |
| 提交五星好评截图 | POST | `/_v2/task/submitReview` | `taskSubmitReview` | `imgUrl*` | [KakaMemberCenter:1941](../ios/Kaka/KakaMemberCenter.swift#L1941) |
| 任务奖励跑马灯 | POST | `/_v2/task/marquee` | `taskMarquee` | 无 | [KakaMemberCenter:437](../ios/Kaka/KakaMemberCenter.swift#L437) |
| 评价弹窗展示决策 | POST | `/_v2/ratingPopup/decide` | `ratingPopupDecide` | 无 | [KakaMemberCenter:1913](../ios/Kaka/KakaMemberCenter.swift#L1913) |
| 上报实际展示的评价或任务弹窗 | POST | `/_v2/ratingPopup/report` | `ratingPopupReport` | `popupType` | [KakaMemberCenter:1869](../ios/Kaka/KakaMemberCenter.swift#L1869) |
| 查询普通商店评价审核结果 | POST | `/_v2/ratingPopup/evaluation/status` | `ratingPopupEvaluationStatus` | 无 | [KakaMemberCenter:1904](../ios/Kaka/KakaMemberCenter.swift#L1904) |
| 查询商店评价资格与审核详情 | POST | `/_v2/appstore/evaluation/record/queryForceEvaluationV2` | `appstoreEvaluationRecordQueryForceEvaluationV2` | 无 | [KakaMemberCenter:1905](../ios/Kaka/KakaMemberCenter.swift#L1905) |
| 上报 Live 公屏任务 | POST | `/_v2/task/reportPublicChat` | `taskReportPublicChat` | `content*` | [KakaRoomChat:1311](../ios/Kaka/KakaRoomChat.swift#L1311) |
| 上报 Party 公屏任务 | POST | `/_v2/task/reportPartyPublicChat` | `taskReportPartyPublicChat` | `content*` | [KakaRoomChat:1310](../ios/Kaka/KakaRoomChat.swift#L1310) |
| 选择任务跳转直播间 | POST | `/_v2/task/supportPoolLiveRoom` | `taskSupportPoolLiveRoom` | 无 | [KakaNativeRooms:1676](../ios/Kaka/KakaNativeRooms.swift#L1676) |
| 选择福利任务 Party 房 | POST | `/_v2/task/partyRoom` | `taskPartyRoom` | 无 | [KakaNativeRooms:1669](../ios/Kaka/KakaNativeRooms.swift#L1669) |
| 查询任务引导弹窗配置 | POST | `/_v2/popup/mergeAllPopupV2` | `popupMergeAllPopupV2` | 无 | [KakaMemberCenter:403](../ios/Kaka/KakaMemberCenter.swift#L403) |
| 获取用户资料 | GET | `/_v2/test/user/profile` | `testUserProfile` | `userId*` | 仅 Debug · [KakaMemberCenter:1976](../ios/Kaka/KakaMemberCenter.swift#L1976) |
| 获取我的资料 | POST | `/_v2/user/info` | `userInfo` | 无 | [AppDelegate:234](../ios/Kaka/AppDelegate.swift#L234)、[KakaAccountStore:306](../ios/Kaka/KakaAccountStore.swift#L306)、[KakaCommerce:130](../ios/Kaka/KakaCommerce.swift#L130)、[KakaLiveGifts:178](../ios/Kaka/KakaLiveGifts.swift#L178)、[KakaMemberCenter:524](../ios/Kaka/KakaMemberCenter.swift#L524)、[KakaNativeStudio:2267](../ios/Kaka/KakaNativeStudio.swift#L2267)、[KakaServiceBridge:81](../ios/Kaka/KakaServiceBridge.swift#L81) |
| 更新我的资料 | POST | `/_v2/user/update` | `userUpdate` | `countryId`、`nickname`、`signature`、`gender`、`birthday`、`icon` | [KakaAvatarUpload:62](../ios/Kaka/KakaAvatarUpload.swift#L62)、[KakaServiceBridge:82](../ios/Kaka/KakaServiceBridge.swift#L82) |
| OSS 直传签名(头像/图片) | POST | `/_v2/user/ossParam` | `userOssParam` | 无 | [KakaAvatarUpload:112](../ios/Kaka/KakaAvatarUpload.swift#L112) |
| 关系列表(关注/粉丝/朋友) | POST | `/_v2/user/relations` | `userRelations` | `currentPage`、`pageSize`、`type*` | [KakaMemberCenter:420](../ios/Kaka/KakaMemberCenter.swift#L420)、[KakaNativeStore:395](../ios/Kaka/KakaNativeStore.swift#L395)、[KakaServiceBridge:76](../ios/Kaka/KakaServiceBridge.swift#L76) |
| 关注/取消关注/拉黑 | POST | `/_v2/user/followUser` | `userFollowUser` | `followUserId*`、`followType*` | [KakaServiceBridge:80](../ios/Kaka/KakaServiceBridge.swift#L80) |
| 关注中在线主播(消息页直播栏) | POST | `/_v2/user/follow/anchors-online` | `userFollowAnchorsOnline` | 无 | [KakaMemberCenter:415](../ios/Kaka/KakaMemberCenter.swift#L415) |
| 客服账号列表 | POST | `/_v2/user/customer-service` | `userCustomerService` | 无 | [KakaRoomChat:1143](../ios/Kaka/KakaRoomChat.swift#L1143) |
| 客服常见问题 | POST | `/_v2/user/customer/problems` | `userCustomerProblems` | 无 | [KakaServiceBridge:83](../ios/Kaka/KakaServiceBridge.swift#L83) |
| 等级详情(成长值+阶梯) | POST | `/_v2/user/levelInfo` | `userLevelInfo` | 无 | [KakaCommerce:145](../ios/Kaka/KakaCommerce.swift#L145) |
| 用户/主播个人名片 | POST | `/_v2/user/personalCard` | `userPersonalCard` | `userId*` | [KakaRoomActivity:851](../ios/Kaka/KakaRoomActivity.swift#L851)、[KakaRoomChat:1116](../ios/Kaka/KakaRoomChat.swift#L1116)、[KakaServiceBridge:77](../ios/Kaka/KakaServiceBridge.swift#L77) |
| 获取用户任务列表 | POST | `/_v2/task/list` | `taskList` | 无 | [KakaMemberCenter:438](../ios/Kaka/KakaMemberCenter.swift#L438) |
| 领取用户任务奖励 | POST | `/_v2/task/claim` | `taskClaim` | `taskCode*` | [KakaMemberCenter:912](../ios/Kaka/KakaMemberCenter.swift#L912) |
| 获取关注中直播主播 | POST | `/_v2/user/follow/anchors-live` | `userFollowAnchorsLive` | `currentPage`、`pageSize` | [KakaNativeRooms:1734](../ios/Kaka/KakaNativeRooms.swift#L1734) |
| 拉黑用户 | POST | `/_v2/user/block/add` | `userBlockAdd` | `userId`、`yxAccid`、`type` | [KakaRoomChat:1875](../ios/Kaka/KakaRoomChat.swift#L1875) |
| 解除拉黑 | POST | `/_v2/user/block/remove` | `userBlockRemove` | `userId`、`yxAccid`、`type` | [KakaRoomChat:1876](../ios/Kaka/KakaRoomChat.swift#L1876) |
| 我拉黑的用户列表 | POST | `/_v2/user/block/list` | `userBlockList` | `currentPage`、`pageSize` | [KakaMemberCenter:427](../ios/Kaka/KakaMemberCenter.swift#L427) |
| 我拉黑的用户ID集合 | POST | `/_v2/user/block/ids` | `userBlockIds` | 无 | [KakaNativeRooms:4712](../ios/Kaka/KakaNativeRooms.swift#L4712)、[VavaMoments:143](../ios/Kaka/VavaMoments.swift#L143) |
| 对方是否拉黑我(不区分type) | POST | `/_v2/user/block/status` | `userBlockStatus` | `userId`、`yxAccid` | [KakaRoomChat:938](../ios/Kaka/KakaRoomChat.swift#L938) |
| 是否被指定主播正式拉黑 | POST | `/_v2/user/block/anchor-check` | `userBlockAnchorCheck` | `userId`、`yxAccid` | [KakaRoomChat:922](../ios/Kaka/KakaRoomChat.swift#L922) |
| 我是否拉黑了对方 | POST | `/_v2/user/block/self-check` | `userBlockSelfCheck` | `userId`、`yxAccid` | [KakaRoomChat:923](../ios/Kaka/KakaRoomChat.swift#L923) |
| 用户主页详情 | POST | `/_v2/user/profile` | `userProfile` | `userId*` | [KakaMemberCenter:1320](../ios/Kaka/KakaMemberCenter.swift#L1320) |
| 个人主页礼物墙(按Tab) | POST | `/_v2/user/giftWall` | `userGiftWall` | `userId*`、`tab*` | [KakaMemberCenter:429](../ios/Kaka/KakaMemberCenter.swift#L429) |
| 精品包用户主动联系上报 | POST | `/_v2/user/reportContact` | `userReportContact` | `anchorId*`、`messageId*` | [KakaRoomChat:1079](../ios/Kaka/KakaRoomChat.swift#L1079) |
| 勋章穿戴摘要 | POST | `/_v2/user/medal/summary` | `userMedalSummary` | `userId` | [KakaMemberCenter:433](../ios/Kaka/KakaMemberCenter.swift#L433) |
| 勋章墙列表 | POST | `/_v2/user/medal/wall` | `userMedalWall` | `userId` | [KakaMemberCenter:431](../ios/Kaka/KakaMemberCenter.swift#L431) |
| 勋章系列详情 | POST | `/_v2/user/medal/detail` | `userMedalDetail` | `userId`、`seriesId*` | [KakaMemberCenter:1440](../ios/Kaka/KakaMemberCenter.swift#L1440) |
| 本人勋章任务进度 | POST | `/_v2/user/medal/progress` | `userMedalProgress` | `seriesId*` | [KakaMemberCenter:1441](../ios/Kaka/KakaMemberCenter.swift#L1441) |
| 佩戴勋章 | POST | `/_v2/user/medal/wear/equip` | `userMedalWearEquip` | `userMedalId*`、`slotNo*` | [KakaMemberCenter:1207](../ios/Kaka/KakaMemberCenter.swift#L1207) |
| 卸下勋章 | POST | `/_v2/user/medal/wear/unequip` | `userMedalWearUnequip` | `slotNo*` | [KakaMemberCenter:1195](../ios/Kaka/KakaMemberCenter.swift#L1195) |
| 替换佩戴勋章 | POST | `/_v2/user/medal/wear/replace` | `userMedalWearReplace` | `userMedalId*`、`slotNo*` | [KakaMemberCenter:1203](../ios/Kaka/KakaMemberCenter.swift#L1203) |
| 交换佩戴勋章位置 | POST | `/_v2/user/medal/wear/swap` | `userMedalWearSwap` | `userMedalId*`、`slotNo*` | [KakaMemberCenter:1199](../ios/Kaka/KakaMemberCenter.swift#L1199) |
| 邀请活动展示配置 | POST | `/_v2/invite/fission/displayConfig` | `inviteFissionDisplayConfig` | 无 | [KakaMemberCenter:511](../ios/Kaka/KakaMemberCenter.swift#L511) |
| 本人邀请码和分享内容 | POST | `/_v2/invite/fission/myCode` | `inviteFissionMyCode` | 无 | [KakaMemberCenter:425](../ios/Kaka/KakaMemberCenter.swift#L425) |
| 我的邀请奖励和近七天记录 | POST | `/_v2/invite/fission/myInvitees` | `inviteFissionMyInvitees` | 无 | [KakaMemberCenter:422](../ios/Kaka/KakaMemberCenter.swift#L422) |
| 邀请奖励滚动播报 | POST | `/_v2/invite/fission/marquee` | `inviteFissionMarquee` | 无 | [KakaMemberCenter:424](../ios/Kaka/KakaMemberCenter.swift#L424) |
| 累计邀请奖励排行榜 | POST | `/_v2/invite/fission/leaderboard` | `inviteFissionLeaderboard` | 无 | [KakaMemberCenter:423](../ios/Kaka/KakaMemberCenter.swift#L423) |
| 邀请码绑定预探测 | POST | `/_v2/invite/fission/bindInfo` | `inviteFissionBindInfo` | 无 | [KakaMemberCenter:510](../ios/Kaka/KakaMemberCenter.swift#L510) |
| 填写邀请码绑定邀请人 | POST | `/_v2/invite/fission/bind` | `inviteFissionBind` | `inviteCode*` | [KakaMemberCenter:643](../ios/Kaka/KakaMemberCenter.swift#L643) |
| 用户等级权益详情 | POST | `/_v2/user/level/detail` | `userLevelDetail` | 无 | [KakaMemberCenter:439](../ios/Kaka/KakaMemberCenter.swift#L439) |
| 领取用户等级权益 | POST | `/_v2/user/level/benefit/claim` | `userLevelBenefitClaim` | `userLevel*`、`benefitType*`、`propId*` | [KakaMemberCenter:915](../ios/Kaka/KakaMemberCenter.swift#L915) |
| 发送账号绑定验证码 | POST | `/_v2/user/account/info/send` | `userAccountInfoSend` | `accountName*`、`accountType*`、`areaCode` | [KakaNativeStudio:2743](../ios/Kaka/KakaNativeStudio.swift#L2743) |
| 提交账号绑定 | POST | `/_v2/user/account/info/bind` | `userAccountInfoBind` | `accountName*`、`accountType*`、`areaCode`、`code*` | [KakaNativeStudio:2740](../ios/Kaka/KakaNativeStudio.swift#L2740) |
| VIP 特权 + 当前状态 | POST | `/_v2/vip/info` | `vipInfo` | 无 | [KakaMemberCenter:442](../ios/Kaka/KakaMemberCenter.swift#L442) |
| 获取VIP支付模板 | POST | `/_v2/vip/packages` | `vipPackages` | 无 | [KakaCommerce:237](../ios/Kaka/KakaCommerce.swift#L237)、[KakaMemberCenter:441](../ios/Kaka/KakaMemberCenter.swift#L441) |
| VIP首购弹窗信息 | POST | `/_v2/vip/firstPurchase/popup` | `vipFirstPurchasePopup` | 无 | [KakaMemberCenter:515](../ios/Kaka/KakaMemberCenter.swift#L515) |
| 查询钻石消费明细 | POST | `/_v2/wallet/diamond/flow/list` | `walletDiamondFlowList` | `pageNum*`、`pageSize*` | [KakaMemberCenter:444](../ios/Kaka/KakaMemberCenter.swift#L444) |
