# Vava V2 请求索引

正式文档 384 条。排除设备登录、快速登录、视频通话、拨号匹配和 Android 专用接口后，iOS 保留 357 条。另有 26 条旧版声明，当前环境不调用。

由 `tools/import_kaka_api.py` 读取原模板与正式原名 HTML 快照生成。表中使用业务原名，正式映射由 Supabase 中转从 Secrets 读取。星号表示必填。每行对应一个 Swift 请求构造方法，页面接入进度另见 [后端能力核对](BACKEND_COVERAGE.md)。四条测试路径和审核专用目录仅编入 Debug。

最后一列链接到各 Swift 文件中首个请求方法、路径或 Party 分发命令的引用，包含后台流程。排除生成的客户端、注释行和单独的枚举比较。仅客户端表示未找到业务引用。源码索引不代表已完成线上联调。

| 接口 | 方法 | 原始路径 | Swift | 请求字段 | 引用位置 |
| --- | --- | --- | --- | --- | --- |
| 主播详情 | POST | `/_v2/anchor/detail` | `anchorDetail` | `userId`、`yxAccid` | [KakaRoomChat:173](../ios/Kaka/KakaRoomChat.swift#L173)、[KakaServiceBridge:78](../ios/Kaka/KakaServiceBridge.swift#L78)、[VavaMoments:45](../ios/Kaka/VavaMoments.swift#L45) |
| 批量查询主播云信状态(by yxAccid) | POST | `/_v2/anchor/batchQueryYxStat` | `anchorBatchQueryYxStat` | `yxAccIds` | [KakaMemberCenter:595](../ios/Kaka/KakaMemberCenter.swift#L595) |
| 批量查询主播云信状态(by userId) | POST | `/_v2/anchor/batchQueryYxStatByUid` | `anchorBatchQueryYxStatByUid` | `userIds` | [KakaServiceBridge:79](../ios/Kaka/KakaServiceBridge.swift#L79) |
| 刷新访问令牌 | POST | `/_v2/auth/token/refresh` | `authTokenRefresh` | `refreshToken*` | [KakaAccountStore:459](../ios/Kaka/KakaAccountStore.swift#L459) |
| 退出登录 | POST | `/_v2/auth/logout` | `authLogout` | 无 | [KakaAccountStore:408](../ios/Kaka/KakaAccountStore.swift#L408) |
| 苹果登录(Sign in with Apple) | POST | `/_v2/auth/apple/login` | `authAppleLogin` | `identityToken*`、`rawNonce*`、`appleUserId`、`nickname`、`adId`、`adjustInviteCode` | [KakaRemoteClient:222](../ios/Kaka/KakaRemoteClient.swift#L222) |
| 邮箱登录(邮箱+密码,注册登录合流) | POST | `/_v2/auth/email/login` | `authEmailLogin` | `email*`、`password*`、`adId`、`adjustInviteCode` | [KakaRemoteClient:217](../ios/Kaka/KakaRemoteClient.swift#L217) |
| 注销当前账号 | POST | `/_v2/auth/account/delete` | `authAccountDelete` | 无 | [KakaAccountStore:417](../ios/Kaka/KakaAccountStore.swift#L417) |
| 查询聊天卡余额 | POST | `/_v2/chatcard/balance` | `chatcardBalance` | 无 | [KakaMemberCenter:511](../ios/Kaka/KakaMemberCenter.swift#L511) |
| 查询聊天卡新手礼包状态 | POST | `/_v2/chatcard/newbie/status` | `chatcardNewbieStatus` | 无 | [KakaMemberCenter:571](../ios/Kaka/KakaMemberCenter.swift#L571) |
| 领取聊天卡新手礼包 | POST | `/_v2/chatcard/newbie/claim` | `chatcardNewbieClaim` | 无 | [KakaMemberCenter:683](../ios/Kaka/KakaMemberCenter.swift#L683) |
| 查询聊天卡任务进度 | POST | `/_v2/chatcard/task/status` | `chatcardTaskStatus` | 无 | [KakaMemberCenter:573](../ios/Kaka/KakaMemberCenter.swift#L573) |
| 领取聊天卡任务奖励 | POST | `/_v2/chatcard/task/claim` | `chatcardTaskClaim` | 无 | [KakaMemberCenter:693](../ios/Kaka/KakaMemberCenter.swift#L693) |
| 查询聊天卡签到信息 | POST | `/_v2/chatcard/signin/info` | `chatcardSigninInfo` | `domain` | [KakaCommerce:290](../ios/Kaka/KakaCommerce.swift#L290)、[KakaMemberCenter:572](../ios/Kaka/KakaMemberCenter.swift#L572) |
| 领取普通签到聊天卡 | POST | `/_v2/chatcard/signin/perform` | `chatcardSigninPerform` | 无 | [KakaMemberCenter:686](../ios/Kaka/KakaMemberCenter.swift#L686) |
| 领取 VIP 签到聊天卡 | POST | `/_v2/chatcard/signin/vip` | `chatcardSigninVip` | 无 | [KakaMemberCenter:689](../ios/Kaka/KakaMemberCenter.swift#L689) |
| 签到详情(7天+今日状态) | POST | `/_v2/checkin/detail` | `checkinDetail` | 无 | [KakaCommerce:144](../ios/Kaka/KakaCommerce.swift#L144)、[KakaMemberCenter:568](../ios/Kaka/KakaMemberCenter.swift#L568) |
| 执行签到(领取今日奖励) | POST | `/_v2/checkin/perform` | `checkinPerform` | 无 | [KakaCommerce:151](../ios/Kaka/KakaCommerce.swift#L151) |
| 领取签到充值宝箱 | POST | `/_v2/checkin/bonus/perform` | `checkinBonusPerform` | 无 | [KakaMemberCenter:760](../ios/Kaka/KakaMemberCenter.swift#L760) |
| App 启动一站式 | POST | `/_v2/config/open` | `configOpen` | `useSimCard`、`networkOperator`、`useVpn`、`useProxy`、`language`、`debug`、`otherAppNames`、`timezone`、`keyboards`、`channel`、`ajResult`、`adId` | [KakaAccountStore:193](../ios/Kaka/KakaAccountStore.swift#L193)、[KakaRemoteClient:66](../ios/Kaka/KakaRemoteClient.swift#L66) |
| 进包配置(CDN 域名替换) | POST | `/_v2/config/entry` | `configEntry` | 无 | [KakaAccountStore:391](../ios/Kaka/KakaAccountStore.swift#L391) |
| 系统配置下发 | POST | `/_v2/config/sysParams` | `configSysParams` | 无 | [KakaRoomChat:1010](../ios/Kaka/KakaRoomChat.swift#L1010) |
| 根据Key批量查询系统配置 | POST | `/_v2/config/queryByKeys` | `configQueryByKeys` | `keys*` | [KakaMemberCenter:588](../ios/Kaka/KakaMemberCenter.swift#L588) |
| 规则页配置 | POST | `/_v2/config/ruleConfig` | `configRuleConfig` | `belongAct*` | [KakaRoomActivity:866](../ios/Kaka/KakaRoomActivity.swift#L866) |
| CP Space(双人板块+CP List预览) | POST | `/_v2/cp/space` | `cpSpace` | `targetUserId*`、`previewSize` | [KakaMemberCenter:545](../ios/Kaka/KakaMemberCenter.swift#L545) |
| CP List分页 | POST | `/_v2/cp/list` | `cpList` | `targetUserId*`、`pageNum`、`pageSize` | [KakaMemberCenter:460](../ios/Kaka/KakaMemberCenter.swift#L460) |
| CP关系详情 | POST | `/_v2/cp/detail` | `cpDetail` | `relationId`、`userId`、`anchorId` | [KakaMemberCenter:1682](../ios/Kaka/KakaMemberCenter.swift#L1682) |
| CP静态配置 | POST | `/_v2/cp/config` | `cpConfig` | 无 | [KakaMemberCenter:459](../ios/Kaka/KakaMemberCenter.swift#L459) |
| 设置CP Space展示开关 | POST | `/_v2/cp/space/switch` | `cpSpaceSwitch` | `visible*` | [KakaMemberCenter:745](../ios/Kaka/KakaMemberCenter.swift#L745) |
| 钻石福袋档位配置 | POST | `/_v2/diamondGift/tierConfig` | `diamondGiftTierConfig` | 无 | [KakaRoomActivity:883](../ios/Kaka/KakaRoomActivity.swift#L883) |
| 房间进行中钻石福袋 | POST | `/_v2/diamondGift/roomCurrent` | `diamondGiftRoomCurrent` | `roomId*` | [KakaRoomActivity:880](../ios/Kaka/KakaRoomActivity.swift#L880) |
| 发送钻石福袋 | POST | `/_v2/diamondGift/send` | `diamondGiftSend` | `roomId*`、`tierId*`、`giftCount*`、`warmupMode` | [KakaRoomActivity:994](../ios/Kaka/KakaRoomActivity.swift#L994) |
| 抢钻石福袋 | POST | `/_v2/diamondGift/claim` | `diamondGiftClaim` | `giftId*` | [KakaRoomActivity:985](../ios/Kaka/KakaRoomActivity.swift#L985) |
| 钻石福袋详情 | POST | `/_v2/diamondGift/detail` | `diamondGiftDetail` | `giftId*` | [KakaRoomActivity:1055](../ios/Kaka/KakaRoomActivity.swift#L1055) |
| 钻石福袋中奖名单 | POST | `/_v2/diamondGift/winners` | `diamondGiftWinners` | `giftId*` | [KakaRoomActivity:1056](../ios/Kaka/KakaRoomActivity.swift#L1056) |
| 直播间列表(精简) | POST | `/_v2/discover/live/list` | `discoverLiveList` | `currentPage`、`pageSize`、`keyword`、`ids`、`isMiddleEast`、`ignoreAnchorIds`、`countryIds` | [KakaServiceBridge:22](../ios/Kaka/KakaServiceBridge.swift#L22) |
| 直播间详情(精简) | POST | `/_v2/discover/live/room/get` | `discoverLiveRoomGet` | `type`、`roomId*` | [KakaAccountStore:203](../ios/Kaka/KakaAccountStore.swift#L203)、[KakaLiveGifts:97](../ios/Kaka/KakaLiveGifts.swift#L97)、[KakaRealtimeMedia:779](../ios/Kaka/KakaRealtimeMedia.swift#L779)、[KakaRoomChat:1308](../ios/Kaka/KakaRoomChat.swift#L1308)、[KakaServiceBridge:25](../ios/Kaka/KakaServiceBridge.swift#L25) |
| 上报直播间入场特效 | POST | `/_v2/discover/live/openEffect` | `discoverLiveOpenEffect` | `anchorUserId*` | [KakaServiceBridge:27](../ios/Kaka/KakaServiceBridge.swift#L27) |
| 直播间 PK 详情/比分 | POST | `/_v2/discover/live/pk/detail` | `discoverLivePkDetail` | `roomId*`、`pkId` | [KakaRealtimeMedia:63](../ios/Kaka/KakaRealtimeMedia.swift#L63)、[KakaRoomActivity:379](../ios/Kaka/KakaRoomActivity.swift#L379) |
| 直播间 Agora RTC token | POST | `/_v2/discover/live/rtc/token` | `discoverLiveRtcToken` | `roomId*` | [KakaRealtimeMedia:789](../ios/Kaka/KakaRealtimeMedia.swift#L789) |
| 用户级 RTC token(频道无关) | POST | `/_v2/discover/rtc/user-token` | `discoverRtcUserToken` | 无 | [KakaRealtimeMedia:819](../ios/Kaka/KakaRealtimeMedia.swift#L819) |
| 礼物列表(精简) | POST | `/_v2/discover/live/gift/list` | `discoverLiveGiftList` | 无 | [KakaRoomActivity:885](../ios/Kaka/KakaRoomActivity.swift#L885) |
| 直播间送礼 | POST | `/_v2/discover/live/gift/send` | `discoverLiveGiftSend` | `roomId*`、`anchorYxAccid*`、`giftId*`、`num*`、`pkState` | [KakaLiveGifts:152](../ios/Kaka/KakaLiveGifts.swift#L152) |
| IM 送礼 | POST | `/_v2/discover/im/gift/send` | `discoverImGiftSend` | `yxAccid*`、`giftId*`、`num*`、`channelId`、`tempId`、`pkState`、`isFirst`、`isPay` | [KakaLiveGifts:362](../ios/Kaka/KakaLiveGifts.swift#L362) |
| 直播间心愿单(精简) | POST | `/_v2/discover/live/wishlist` | `discoverLiveWishlist` | `roomId*` | [KakaServiceBridge:98](../ios/Kaka/KakaServiceBridge.swift#L98) |
| 直播间送礼排行(精简) | POST | `/_v2/discover/live/rank` | `discoverLiveRank` | `roomId*`、`rankType*` | [KakaServiceBridge:86](../ios/Kaka/KakaServiceBridge.swift#L86) |
| 首页全站排行榜(精简) | POST | `/_v2/discover/home/rank` | `discoverHomeRank` | `boardType*`、`period*` | [KakaServiceBridge:85](../ios/Kaka/KakaServiceBridge.swift#L85) |
| 直播间在线观众(精简) | POST | `/_v2/discover/live/audience` | `discoverLiveAudience` | `roomId*` | [KakaServiceBridge:93](../ios/Kaka/KakaServiceBridge.swift#L93) |
| 在线主播列表(首页墙 All) | POST | `/_v2/discover/anchor/online` | `discoverAnchorOnline` | `tagId`、`awardId`、`currentPage`、`pageSize`、`onlineStatus`、`countryIds`、`isFollow`、`isInviteVersion`、`inviterId` | [KakaMemberCenter:457](../ios/Kaka/KakaMemberCenter.swift#L457) |
| 直播主播列表(首页墙 Live 特定包使用) | POST | `/_v2/discover/anchor/live` | `discoverAnchorLive` | `tagId`、`awardId`、`currentPage`、`pageSize`、`onlineStatus`、`countryIds`、`isFollow`、`isInviteVersion`、`inviterId` | [KakaMemberCenter:455](../ios/Kaka/KakaMemberCenter.swift#L455) |
| 搜索主播(昵称/UID) | POST | `/_v2/discover/search` | `discoverSearch` | `condition`、`pageNum`、`pageSize`、`type` | [KakaServiceBridge:96](../ios/Kaka/KakaServiceBridge.swift#L96) |
| 搜索页推荐主播 | POST | `/_v2/discover/search/recommend` | `discoverSearchRecommend` | `condition`、`pageNum`、`pageSize`、`type` | [KakaServiceBridge:95](../ios/Kaka/KakaServiceBridge.swift#L95) |
| 国家/地区列表 | POST | `/_v2/discover/country` | `discoverCountry` | `type` | [KakaServiceBridge:24](../ios/Kaka/KakaServiceBridge.swift#L24) |
| 完整版直播列表(v3 迁移-通用版) | POST | `/_v2/discover/live/pool` | `discoverLivePool` | `currentPage`、`pageSize`、`ids`、`ignoreAnchorIds`、`isMiddleEast`、`countryIds` | [KakaServiceBridge:23](../ios/Kaka/KakaServiceBridge.swift#L23) |
| 查询 PK 贡献值排行榜 top30 | POST | `/_v2/discover/live/pk/rank` | `discoverLivePkRank` | `pkId*`、`anchorId*` | [KakaRoomActivity:384](../ios/Kaka/KakaRoomActivity.swift#L384) |
| 查询用户排行榜(魅力/财富/CP) | POST | `/_v2/discover/user/rank` | `discoverUserRank` | `boardType*`、`period*` | [KakaMemberCenter:461](../ios/Kaka/KakaMemberCenter.swift#L461) |
| 点赞或取消点赞朋友圈 | POST | `/_v2/moments/like` | `momentsLike` | `id*`、`optionType*` | [VavaMoments:231](../ios/Kaka/VavaMoments.swift#L231) |
| 获取朋友圈评论 | POST | `/_v2/moments/getComments` | `momentsGetComments` | `friendsCircleId*`、`currentPage`、`pageSize` | [VavaMoments:1236](../ios/Kaka/VavaMoments.swift#L1236) |
| 评论朋友圈 | POST | `/_v2/moments/comment` | `momentsComment` | `friendsCircleId*`、`commentContent*`、`parentCommentId` | [VavaMoments:1254](../ios/Kaka/VavaMoments.swift#L1254) |
| 用户发布朋友圈 | POST | `/_v2/moments/create` | `momentsCreate` | `textContent*`、`imgUrls`、`displayRange` | [VavaMoments:951](../ios/Kaka/VavaMoments.swift#L951) |
| 审核态主播列表 | POST | `/_v2/discover/anchor/review` | `discoverAnchorReview` | `currentPage`、`pageSize` | 仅 Debug · [KakaMemberCenter:450](../ios/Kaka/KakaMemberCenter.swift#L450) |
| 关注主播列表(首页墙 Follow 标签) | POST | `/_v2/discover/anchor/follow` | `discoverAnchorFollow` | `currentPage`、`pageSize` | [KakaMemberCenter:456](../ios/Kaka/KakaMemberCenter.swift#L456) |
| 新主播列表(首页墙 New 标签) | POST | `/_v2/discover/anchor/new` | `discoverAnchorNew` | `currentPage`、`pageSize`、`countryIds` | [KakaServiceBridge:97](../ios/Kaka/KakaServiceBridge.swift#L97) |
| 朋友圈图片上传审核 | POST | `/_v2/moments/imgCheck` | `momentsImgCheck` | `imgUrls` | [VavaMoments:932](../ios/Kaka/VavaMoments.swift#L932) |
| 朋友圈发布配置 | POST | `/_v2/moments/publishConfig` | `momentsPublishConfig` | 无 | [VavaMoments:587](../ios/Kaka/VavaMoments.swift#L587) |
| 主播收礼周榜 | POST | `/_v2/discover/live/receiveRank` | `discoverLiveReceiveRank` | `rankType*`、`anchorUserId*` | [KakaRoomActivity:375](../ios/Kaka/KakaRoomActivity.swift#L375) |
| 本场贡献榜 | POST | `/_v2/discover/live/contributionRank` | `discoverLiveContributionRank` | `anchorId*`、`roomId*` | [KakaRoomActivity:368](../ios/Kaka/KakaRoomActivity.swift#L368) |
| 本场礼物记录 | POST | `/_v2/discover/live/giftRecord` | `discoverLiveGiftRecord` | `roomId*`、`currentPage`、`pageSize` | [KakaRoomActivity:369](../ios/Kaka/KakaRoomActivity.swift#L369) |
| 心愿单本场TOP6送礼人 | POST | `/_v2/discover/live/wish/top6` | `discoverLiveWishTop6` | `roomId*`、`anchorId*` | [KakaRoomActivity:372](../ios/Kaka/KakaRoomActivity.swift#L372) |
| 心愿单TOP6评价 | POST | `/_v2/discover/live/wish/rate` | `discoverLiveWishRate` | `roomId*`、`rating*` | [KakaRoomActivity:190](../ios/Kaka/KakaRoomActivity.swift#L190) |
| 直播间活动面板 | POST | `/_v2/discover/live/activity/panel` | `discoverLiveActivityPanel` | 无 | [KakaRoomActivity:396](../ios/Kaka/KakaRoomActivity.swift#L396) |
| 直播间活动配置列表 | POST | `/_v2/discover/live/activity/config` | `discoverLiveActivityConfig` | 无 | [KakaRoomActivity:398](../ios/Kaka/KakaRoomActivity.swift#L398) |
| 直播间送礼提示 | POST | `/_v2/discover/live/giftTip` | `discoverLiveGiftTip` | `roomId*` | [KakaRoomActivity:402](../ios/Kaka/KakaRoomActivity.swift#L402) |
| 幸运私语配置 | POST | `/_v2/discover/live/luckyWhisper` | `discoverLiveLuckyWhisper` | `roomId` | [KakaRoomActivity:404](../ios/Kaka/KakaRoomActivity.swift#L404) |
| 获取上下直播间(滑动切房) | POST | `/_v2/discover/live/room/recommend` | `discoverLiveRoomRecommend` | `anchorId*` | [KakaNativeStore:228](../ios/Kaka/KakaNativeStore.swift#L228) |
| 举报/反馈提交 | POST | `/_v2/feedback/save` | `feedbackSave` | `feedbackType*`、`targetUserId`、`roomId`、`suggestion`、`email`、`pics` | [KakaNativeStore:373](../ios/Kaka/KakaNativeStore.swift#L373) |
| 投诉类型列表 | POST | `/_v2/feedback/getFeedbackType` | `feedbackGetFeedbackType` | 无 | [KakaInbox:782](../ios/Kaka/KakaInbox.swift#L782) |
| 我的反馈列表 | POST | `/_v2/feedback/myList` | `feedbackMyList` | `language`、`page`、`size` | [KakaMemberCenter:496](../ios/Kaka/KakaMemberCenter.swift#L496) |
| GAME Tab 全屏游戏列表 | POST | `/_v2/game/full/list` | `gameFullList` | `lang` | [KakaMemberCenter:464](../ios/Kaka/KakaMemberCenter.swift#L464) |
| 半屏游戏列表(分组+全量) | POST | `/_v2/game/half/list` | `gameHalfList` | 无 | [KakaMemberCenter:463](../ios/Kaka/KakaMemberCenter.swift#L463) |
| vvvapis 进入游戏(URL 透传) | POST | `/_v2/game/vvvapis/enter` | `gameVvvapisEnter` | `gameId*` | [KakaMemberCenter:2044](../ios/Kaka/KakaMemberCenter.swift#L2044) |
| yomi 鉴权 code | POST | `/_v2/game/yomi/code` | `gameYomiCode` | 无 | [KakaMemberCenter:2032](../ios/Kaka/KakaMemberCenter.swift#L2032) |
| 查询直播间转盘配置 | POST | `/_v2/game/wheel/config` | `gameWheelConfig` | `anchorId*` | [KakaRoomActivity:836](../ios/Kaka/KakaRoomActivity.swift#L836) |
| 旋转直播间转盘 | POST | `/_v2/game/wheel/rotate` | `gameWheelRotate` | `anchorId*` | [KakaRoomActivity:1172](../ios/Kaka/KakaRoomActivity.swift#L1172) |
| 查询直播间小游戏配置 | POST | `/_v2/game/live/config` | `gameLiveConfig` | 无 | [KakaRoomActivity:841](../ios/Kaka/KakaRoomActivity.swift#L841) |
| 创建直播间小游戏订单 | POST | `/_v2/game/live/order/create` | `gameLiveOrderCreate` | `gameType*`、`anchorId*`、`roomId*` | [KakaRoomActivity:1166](../ios/Kaka/KakaRoomActivity.swift#L1166) |
| 直播间小游戏单局出拳 | POST | `/_v2/game/live/play` | `gameLivePlay` | `orderId*`、`smallRoundNo*`、`userMove*` | [KakaRoomActivity:1150](../ios/Kaka/KakaRoomActivity.swift#L1150) |
| 退出直播间小游戏 | POST | `/_v2/game/live/exit` | `gameLiveExit` | `orderId*` | [KakaRoomActivity:1153](../ios/Kaka/KakaRoomActivity.swift#L1153) |
| 直播间礼物面板-权重列表 | POST | `/_v2/gift/list-by-weight` | `giftListByWeight` | `anchorUserId*` | [KakaRoomActivity:935](../ios/Kaka/KakaRoomActivity.swift#L935) |
| 背包礼物列表 | POST | `/_v2/gift/backpack/list` | `giftBackpackList` | `scene`、`page`、`pageSize` | [KakaRoomActivity:925](../ios/Kaka/KakaRoomActivity.swift#L925)、[KakaServiceBridge:84](../ios/Kaka/KakaServiceBridge.swift#L84) |
| 背包送礼 | POST | `/_v2/gift/backpack/send` | `giftBackpackSend` | `yxAccidList*`、`giftId*`、`num*`、`scene*`、`liveRoomId`、`channelId`、`tempId`、`unlockType`、`pkState` | [KakaRoomActivity:1029](../ios/Kaka/KakaRoomActivity.swift#L1029) |
| 背包批量送礼 | POST | `/_v2/gift/backpack/send-batch` | `giftBackpackSendBatch` | `items*`、`items.giftId*`、`items.num*`、`yxAccidList*`、`scene*`、`liveRoomId`、`channelId`、`tempId`、`unlockType`、`pkState` | [KakaRoomActivity:956](../ios/Kaka/KakaRoomActivity.swift#L956) |
| 背包红点 | POST | `/_v2/gift/backpack/has-items` | `giftBackpackHasItems` | 无 | [KakaRoomActivity:917](../ios/Kaka/KakaRoomActivity.swift#L917) |
| 礼物列表V4(分类Tab+角标，Live专用) | POST | `/_v2/gift/list-v4` | `giftListV4` | `scene*`、`anchorId`、`roomTempLevel` | [KakaLiveGifts:120](../ios/Kaka/KakaLiveGifts.swift#L120) |
| 礼物列表V3(IM/私call场景) | POST | `/_v2/gift/list-v3` | `giftListV3` | `scene*`、`anchorId`、`roomTempLevel` | [KakaLiveGifts:305](../ios/Kaka/KakaLiveGifts.swift#L305) |
| 礼物博物馆 | POST | `/_v2/gift/museum` | `giftMuseum` | `anchorId*`、`type` | [KakaRoomActivity:392](../ios/Kaka/KakaRoomActivity.swift#L392) |
| 获取快捷送礼推荐 | POST | `/_v2/gift/giftDelivery` | `giftGiftDelivery` | 无 | [KakaRoomActivity:406](../ios/Kaka/KakaRoomActivity.swift#L406) |
| 守护面板聚合 | POST | `/_v2/guardian/panel` | `guardianPanel` | `anchorId*`、`source` | [KakaRoomActivity:888](../ios/Kaka/KakaRoomActivity.swift#L888) |
| 购买续费升级守护 | POST | `/_v2/guardian/purchase` | `guardianPurchase` | `anchorId*`、`levelCode*`、`durationDays*` | [KakaRoomActivity:1005](../ios/Kaka/KakaRoomActivity.swift#L1005) |
| 守护者列表 | POST | `/_v2/guardian/list` | `guardianList` | `anchorId*`、`pageNum`、`pageSize` | [KakaRoomActivity:389](../ios/Kaka/KakaRoomActivity.swift#L389) |
| 我的守护状态 | POST | `/_v2/guardian/my-status` | `guardianMyStatus` | `anchorId*` | [KakaRoomActivity:387](../ios/Kaka/KakaRoomActivity.swift#L387) |
| 守护等级权益 | POST | `/_v2/guardian/level-privilege` | `guardianLevelPrivilege` | `levelCode*` | [KakaRoomActivity:1051](../ios/Kaka/KakaRoomActivity.swift#L1051) |
| 发送消息聊天气泡 | POST | `/_v2/guardian/chat-bubble` | `guardianChatBubble` | `scene*`、`targetUserId` | [KakaRoomActivity:892](../ios/Kaka/KakaRoomActivity.swift#L892) |
| 当前生效守护等级 | POST | `/_v2/guardian/active-levels` | `guardianActiveLevels` | 无 | [KakaMemberCenter:612](../ios/Kaka/KakaMemberCenter.swift#L612) |
| 守护勋章显隐切换 | POST | `/_v2/guardian/display` | `guardianDisplay` | `anchorId*`、`displayFlag*` | [KakaRoomActivity:962](../ios/Kaka/KakaRoomActivity.swift#L962) |
| 主播守护数据 | POST | `/_v2/guardian/anchor-data` | `guardianAnchorData` | `anchorId*` | [KakaRoomActivity:894](../ios/Kaka/KakaRoomActivity.swift#L894) |
| 首页装饰位列表(banner/挂件) | POST | `/_v2/home/banner/list` | `homeBannerList` | `types*` | [KakaServiceBridge:94](../ios/Kaka/KakaServiceBridge.swift#L94) |
| 全服公共聊天室 ID | POST | `/_v2/im/publicChatroomId` | `imPublicChatroomId` | 无 | [KakaRoomChat:1302](../ios/Kaka/KakaRoomChat.swift#L1302) |
| 查询私密消息状态 | POST | `/_v2/im/private/check` | `imPrivateCheck` | `privateIds*` | [KakaNativeRooms:8293](../ios/Kaka/KakaNativeRooms.swift#L8293) |
| 解锁私密消息 | POST | `/_v2/im/private/unlock` | `imPrivateUnlock` | `recordId*`、`privateId*` | [KakaNativeRooms:8299](../ios/Kaka/KakaNativeRooms.swift#L8299) |
| 破冰消息列表 | POST | `/_v2/im/breakIce` | `imBreakIce` | 无 | [KakaNativeRooms:5136](../ios/Kaka/KakaNativeRooms.swift#L5136) |
| 普通聊天消息发送前扣费 | POST | `/_v2/im/cost` | `imCost` | `anchorId*` | [KakaRoomChat:1090](../ios/Kaka/KakaRoomChat.swift#L1090) |
| 补偿发送失败的免费消息额度 | POST | `/_v2/im/restoreFreeUsageLimit` | `imRestoreFreeUsageLimit` | `userYxAccid*` | [KakaRoomChat:1114](../ios/Kaka/KakaRoomChat.swift#L1114) |
| 消息页高价值关系主播 | POST | `/_v2/im/connection/list` | `imConnectionList` | 无 | [KakaMemberCenter:481](../ios/Kaka/KakaMemberCenter.swift#L481) |
| 消息页补位直播主播 | POST | `/_v2/im/live/list` | `imLiveList` | 无 | [KakaMemberCenter:482](../ios/Kaka/KakaMemberCenter.swift#L482) |
| 直播间开播状态查询 | POST | `/_v2/live/room-status` | `liveRoomStatus` | `channelId*` | [KakaAccountStore:219](../ios/Kaka/KakaAccountStore.swift#L219)、[KakaServiceBridge:26](../ios/Kaka/KakaServiceBridge.swift#L26) |
| 幸运宝箱本周列表 | POST | `/_v2/luckyBox/list` | `luckyBoxList` | 无 | [KakaRoomActivity:876](../ios/Kaka/KakaRoomActivity.swift#L876) |
| 领取幸运宝箱 | POST | `/_v2/luckyBox/claim` | `luckyBoxClaim` | `boxId*` | [KakaRoomActivity:976](../ios/Kaka/KakaRoomActivity.swift#L976) |
| LuckySlots活动详情 | POST | `/_v2/luckySlots/activityDetail` | `luckySlotsActivityDetail` | `liveRoomId` | [KakaRoomActivity:861](../ios/Kaka/KakaRoomActivity.swift#L861) |
| LuckySlots挂件信息 | POST | `/_v2/luckySlots/widgetInfo` | `luckySlotsWidgetInfo` | `liveRoomId` | [KakaRoomActivity:863](../ios/Kaka/KakaRoomActivity.swift#L863) |
| LuckySlots抽奖 | POST | `/_v2/luckySlots/draw` | `luckySlotsDraw` | `ladderSeq*`、`drawCount*`、`liveRoomId` | [KakaRoomActivity:980](../ios/Kaka/KakaRoomActivity.swift#L980) |
| LuckySlots本人中奖记录 | POST | `/_v2/luckySlots/myWinRecords` | `luckySlotsMyWinRecords` | `page`、`size` | [KakaRoomActivity:873](../ios/Kaka/KakaRoomActivity.swift#L873) |
| LuckySlots跑马灯 | POST | `/_v2/luckySlots/marqueeRecords` | `luckySlotsMarqueeRecords` | `activityId` | [KakaRoomActivity:874](../ios/Kaka/KakaRoomActivity.swift#L874) |
| LuckySlots离开挽留弹窗 | POST | `/_v2/luckySlots/retainPopup` | `luckySlotsRetainPopup` | 无 | [KakaNativeRooms:2718](../ios/Kaka/KakaNativeRooms.swift#L2718) |
| LuckySlots推荐主播 | POST | `/_v2/luckySlots/recommendAnchors` | `luckySlotsRecommendAnchors` | `limit` | [KakaMemberCenter:453](../ios/Kaka/KakaMemberCenter.swift#L453) |
| LuckySlots进入直播间智能跳转 | POST | `/_v2/luckySlots/enterLiveRoom` | `luckySlotsEnterLiveRoom` | 无 | [KakaNativeRooms:1687](../ios/Kaka/KakaNativeRooms.swift#L1687) |
| Moments 信息流 | POST | `/_v2/moments/feed` | `momentsFeed` | `cursorId`、`size` | [VavaMoments:50](../ios/Kaka/VavaMoments.swift#L50) |
| 盲盒介绍页 | POST | `/_v2/mysteryBox/intro` | `mysteryBoxIntro` | `configId*` | [KakaRoomActivity:943](../ios/Kaka/KakaRoomActivity.swift#L943) |
| 直播间开盲盒 | POST | `/_v2/mysteryBox/draw` | `mysteryBoxDraw` | `configId*`、`count*`、`batchId*`、`roomId` | [KakaRoomActivity:1019](../ios/Kaka/KakaRoomActivity.swift#L1019) |
| Party房开盲盒 | POST | `/_v2/mysteryBox/party/draw` | `mysteryBoxPartyDraw` | `configId*`、`count*`、`batchId*`、`roomId*` | [KakaRoomActivity:1017](../ios/Kaka/KakaRoomActivity.swift#L1017) |
| 创建订单 | POST | `/_v2/test/order/create` | `testOrderCreate` | `productId*`、`quantity*`、`couponCode`、`addressId`、`receiver`、`receiver.name`、`receiver.phone`、`receiver.address` | 仅 Debug · [KakaMemberCenter:2333](../ios/Kaka/KakaMemberCenter.swift#L2333) |
| Party 房语言列表 | POST | `/_v2/party/room/language/list` | `partyRoomLanguageList` | 无 | [KakaServiceBridge:36](../ios/Kaka/KakaServiceBridge.swift#L36) |
| Party 房类型列表 | POST | `/_v2/party/room/getRoomTypeList` | `partyRoomGetRoomTypeList` | 无 | [KakaServiceBridge:34](../ios/Kaka/KakaServiceBridge.swift#L34) |
| Party 房麦位模版列表 | POST | `/_v2/party/room/getRoomTempList` | `partyRoomGetRoomTempList` | `type*` | [KakaServiceBridge:38](../ios/Kaka/KakaServiceBridge.swift#L38) |
| Party 房基础配置 | POST | `/_v2/party/room/getPartyBaseConfig` | `partyRoomGetPartyBaseConfig` | 无 | [KakaVoiceCreation:439](../ios/Kaka/KakaVoiceCreation.swift#L439) |
| Party 创房条件 | POST | `/_v2/party/room/getCreateRoomConditions` | `partyRoomGetCreateRoomConditions` | 无 | [KakaServiceBridge:35](../ios/Kaka/KakaServiceBridge.swift#L35) |
| Party 房一键发送词条 | POST | `/_v2/party/room/getQuickPhrases` | `partyRoomGetQuickPhrases` | `audienceType` | [KakaServiceBridge:33](../ios/Kaka/KakaServiceBridge.swift#L33) |
| 活动规则页 | POST | `/_v2/party/room/getRulePageConfigByAct` | `partyRoomGetRulePageConfigByAct` | `belongAct*` | [KakaRoomActivity:869](../ios/Kaka/KakaRoomActivity.swift#L869) |
| 付费弹幕配置 | POST | `/_v2/party/bullet/config` | `partyBulletConfig` | 无 | [KakaRoomActivity:470](../ios/Kaka/KakaRoomActivity.swift#L470) |
| Party 房公告 | POST | `/_v2/party/room/getAnnouncement` | `partyRoomGetAnnouncement` | `roomId*` | [KakaServiceBridge:47](../ios/Kaka/KakaServiceBridge.swift#L47) |
| Party 房麦位列表 | POST | `/_v2/party/seat/list` | `partySeatList` | `roomId*` | [KakaRealtimeMedia:293](../ios/Kaka/KakaRealtimeMedia.swift#L293) |
| Party 房排麦队列 | POST | `/_v2/party/seat/getQueueSeatList` | `partySeatGetQueueSeatList` | `roomId*`、`pageSize`、`offset` | [KakaServiceBridge:52](../ios/Kaka/KakaServiceBridge.swift#L52) |
| Party 房音乐列表 | POST | `/_v2/party/music/list` | `partyMusicList` | `musicType*`、`pageSize`、`offset` | [KakaVoiceRoomMusic:81](../ios/Kaka/KakaVoiceRoomMusic.swift#L81) |
| Party 房音乐设置 | POST | `/_v2/party/music/settings` | `partyMusicSettings` | `roomId*` | [KakaVoiceRoomMusic:89](../ios/Kaka/KakaVoiceRoomMusic.swift#L89) |
| Charm 榜 | POST | `/_v2/party/room/rank/getCharmRanks` | `partyRoomRankGetCharmRanks` | `rankType*` | [KakaServiceBridge:89](../ios/Kaka/KakaServiceBridge.swift#L89) |
| UserRich 榜 | POST | `/_v2/party/room/rank/getUserRichRanks` | `partyRoomRankGetUserRichRanks` | `rankType*` | [KakaServiceBridge:91](../ios/Kaka/KakaServiceBridge.swift#L91) |
| PartyRich 榜 | POST | `/_v2/party/room/rank/getPartyRichRanks` | `partyRoomRankGetPartyRichRanks` | `rankType*`、`periodType` | [KakaServiceBridge:92](../ios/Kaka/KakaServiceBridge.swift#L92) |
| 房间贡献榜 | POST | `/_v2/party/room/rank/getContributionRanks` | `partyRoomRankGetContributionRanks` | `rankType*`、`roomId*`、`periodType` | [KakaServiceBridge:88](../ios/Kaka/KakaServiceBridge.swift#L88) |
| 榜单前三名头像 | POST | `/_v2/party/room/rank/getTop3RanksAvatar` | `partyRoomRankGetTop3RanksAvatar` | 无 | [KakaNativeRooms:7609](../ios/Kaka/KakaNativeRooms.swift#L7609) |
| Room 榜 | POST | `/_v2/party/room/rank/getRoomRanks` | `partyRoomRankGetRoomRanks` | `rankType*`、`periodType` | [KakaServiceBridge:90](../ios/Kaka/KakaServiceBridge.swift#L90) |
| 房间 Honor 榜 | POST | `/_v2/party/room/rank/getHonorRanks` | `partyRoomRankGetHonorRanks` | `rankType*`、`roomId*`、`periodType` | [KakaServiceBridge:87](../ios/Kaka/KakaServiceBridge.swift#L87) |
| Party 房列表 | POST | `/_v2/party/room/list` | `partyRoomList` | `pageSize`、`offset`、`languageCode`、`snapshotId`、`queryParam`、`version` | [KakaServiceBridge:28](../ios/Kaka/KakaServiceBridge.swift#L28) |
| 最近进入的 Party 房 | POST | `/_v2/party/room/recent/list` | `partyRoomRecentList` | `pageSize`、`offset` | [KakaServiceBridge:31](../ios/Kaka/KakaServiceBridge.swift#L31) |
| 关注的人的 Party 房 | POST | `/_v2/party/room/followed/list` | `partyRoomFollowedList` | `pageSize`、`offset` | [KakaServiceBridge:30](../ios/Kaka/KakaServiceBridge.swift#L30) |
| 我的 Party 房 | POST | `/_v2/party/room/getMyRoomAndFamilyInfo` | `partyRoomGetMyRoomAndFamilyInfo` | 无 | [KakaServiceBridge:39](../ios/Kaka/KakaServiceBridge.swift#L39) |
| 热度第一的 Party 房 | POST | `/_v2/party/room/top1/roomId` | `partyRoomTop1RoomId` | 无 | [KakaNativeRooms:1677](../ios/Kaka/KakaNativeRooms.swift#L1677) |
| Party 房上麦任务弹窗 | POST | `/_v2/party/room/getUserTaskPopInfo` | `partyRoomGetUserTaskPopInfo` | `roomId*` | [KakaRoomActivity:427](../ios/Kaka/KakaRoomActivity.swift#L427) |
| Party 首页 Banner | POST | `/_v2/party/room/homeBanner/list` | `partyRoomHomeBannerList` | 无 | [KakaServiceBridge:32](../ios/Kaka/KakaServiceBridge.swift#L32) |
| Party 房在线列表 | POST | `/_v2/party/room/getViewers` | `partyRoomGetViewers` | `roomId*`、`pageSize`、`offset`、`type` | [KakaServiceBridge:57](../ios/Kaka/KakaServiceBridge.swift#L57) |
| Party 房推荐邀请列表 | POST | `/_v2/party/room/getRecommendInviteList` | `partyRoomGetRecommendInviteList` | `roomId*`、`pageSize`、`offset`、`isHostSeat` | [KakaServiceBridge:74](../ios/Kaka/KakaServiceBridge.swift#L74) |
| Party 房资料卡 | POST | `/_v2/party/room/getRoomInfoCard` | `partyRoomGetRoomInfoCard` | `userId*`、`roomId` | [KakaServiceBridge:46](../ios/Kaka/KakaServiceBridge.swift#L46) |
| Party 房关注 / 粉丝列表 | POST | `/_v2/party/room/getFollowInfoList` | `partyRoomGetFollowInfoList` | `followType`、`pageIndex`、`pageSize` | [KakaMemberCenter:485](../ios/Kaka/KakaMemberCenter.swift#L485) |
| Party 房踢出黑名单 | POST | `/_v2/party/room/getKickOutBlacklist` | `partyRoomGetKickOutBlacklist` | `roomId*` | [KakaServiceBridge:58](../ios/Kaka/KakaServiceBridge.swift#L58) |
| Party 房表情 | POST | `/_v2/party/room/getPartyRoomEmojis` | `partyRoomGetPartyRoomEmojis` | 无 | [KakaRoomChat:1384](../ios/Kaka/KakaRoomChat.swift#L1384) |
| Party 房背景图（V1） | POST | `/_v2/party/room/getBgImages` | `partyRoomGetBgImages` | `pageSize`、`offset` | [KakaVoiceRoomManagement:106](../ios/Kaka/KakaVoiceRoomManagement.swift#L106) |
| Party 房背景图（V2） | POST | `/_v2/party/room/v2/getBgImages` | `partyRoomV2GetBgImages` | 无 | [KakaServiceBridge:37](../ios/Kaka/KakaServiceBridge.swift#L37) |
| Party 房当前背景图 | POST | `/_v2/party/room/getRoomBgImage` | `partyRoomGetRoomBgImage` | `roomId*` | [KakaRealtimeMedia:862](../ios/Kaka/KakaRealtimeMedia.swift#L862) |
| 道具背包分页（背包 + 商城合并） | POST | `/_v2/item/page` | `itemPage` | `type`、`pageIndex`、`pageSize`、`needTotalCount` | [KakaMemberCenter:502](../ios/Kaka/KakaMemberCenter.swift#L502) |
| 「我的背包」红点 | POST | `/_v2/item/redDot` | `itemRedDot` | 无 | [KakaMemberCenter:611](../ios/Kaka/KakaMemberCenter.swift#L611) |
| 道具商城详情 | POST | `/_v2/itemShop/detail` | `itemShopDetail` | `shopConfigId` | [KakaMemberCenter:1701](../ios/Kaka/KakaMemberCenter.swift#L1701) |
| 道具商城 SKU | POST | `/_v2/itemShop/getItem` | `itemShopGetItem` | `shopConfigId` | [KakaMemberCenter:1636](../ios/Kaka/KakaMemberCenter.swift#L1636) |
| 活动详情 | POST | `/_v2/activity/getActivityById` | `activityGetActivityById` | `id` | [KakaMemberCenter:1032](../ios/Kaka/KakaMemberCenter.swift#L1032) |
| 活动实时榜（前 100） | POST | `/_v2/leaderboard/getRealTimeRanking` | `leaderboardGetRealTimeRanking` | `subActivityId*` | [KakaMemberCenter:1677](../ios/Kaka/KakaMemberCenter.swift#L1677) |
| 活动榜我的排名 | POST | `/_v2/leaderboard/getUserRanking` | `leaderboardGetUserRanking` | `subActivityId` | [KakaMemberCenter:1678](../ios/Kaka/KakaMemberCenter.swift#L1678) |
| 礼物架周星 | POST | `/_v2/weeklyStar/giftRack` | `weeklyStarGiftRack` | 无 | [KakaMemberCenter:467](../ios/Kaka/KakaMemberCenter.swift#L467) |
| 游戏留存随机游戏 | POST | `/_v2/gameRetention/go` | `gameRetentionGo` | `gameSize` | [KakaMemberCenter:2062](../ios/Kaka/KakaMemberCenter.swift#L2062) |
| 游戏留存任务面板 | POST | `/_v2/gameRetention/panel` | `gameRetentionPanel` | 无 | [KakaMemberCenter:466](../ios/Kaka/KakaMemberCenter.swift#L466) |
| 游戏留存投注榜 | POST | `/_v2/gameRetention/rank` | `gameRetentionRank` | `type` | [KakaMemberCenter:465](../ios/Kaka/KakaMemberCenter.swift#L465) |
| Party 用户资料 | POST | `/_v2/party/user/get` | `partyUserGet` | `userId*` | [KakaMemberCenter:500](../ios/Kaka/KakaMemberCenter.swift#L500)、[KakaRoomActivity:903](../ios/Kaka/KakaRoomActivity.swift#L903) |
| 用户主页权益列表 | POST | `/_v2/party/user/privilegeList` | `partyUserPrivilegeList` | `targetUserId*`、`type*` | [KakaRoomActivity:910](../ios/Kaka/KakaRoomActivity.swift#L910) |
| 用户主页座驾卡片 | POST | `/_v2/party/user/vehicleCard` | `partyUserVehicleCard` | `targetUserId*` | [KakaRoomActivity:905](../ios/Kaka/KakaRoomActivity.swift#L905) |
| 宝石流水记录 | POST | `/_v2/gem/exchange/record` | `gemExchangeRecord` | `pageIndex`、`pageSize`、`offset` | [KakaMemberCenter:513](../ios/Kaka/KakaMemberCenter.swift#L513) |
| Party 礼物架 | POST | `/_v2/party/gift/getPartyRoomGift` | `partyGiftGetPartyRoomGift` | `showType`、`apiVersion`、`roomId`、`showMysteryBox` | [KakaLiveGifts:461](../ios/Kaka/KakaLiveGifts.swift#L461)、[KakaRoomActivity:931](../ios/Kaka/KakaRoomActivity.swift#L931) |
| Party 快捷送礼礼物 | POST | `/_v2/party/gift/quickGiftList` | `partyGiftQuickGiftList` | `roomId` | [KakaRoomActivity:425](../ios/Kaka/KakaRoomActivity.swift#L425) |
| Party 活动创建页配置 | POST | `/_v2/party/event/createConfig` | `partyEventCreateConfig` | 无 | [KakaMemberCenter:1894](../ios/Kaka/KakaMemberCenter.swift#L1894) |
| Party 活动详情 | POST | `/_v2/party/event/detail` | `partyEventDetail` | `eventId*` | [KakaMemberCenter:1706](../ios/Kaka/KakaMemberCenter.swift#L1706) |
| Party 活动 Event Center 列表 | POST | `/_v2/party/event/list` | `partyEventList` | `page`、`size` | [KakaMemberCenter:479](../ios/Kaka/KakaMemberCenter.swift#L479) |
| Party 活动 I Created 列表 | POST | `/_v2/party/event/my/created` | `partyEventMyCreated` | `page`、`size` | [KakaMemberCenter:478](../ios/Kaka/KakaMemberCenter.swift#L478) |
| Party 活动 I Subscribed 列表 | POST | `/_v2/party/event/my/subscribed` | `partyEventMySubscribed` | `page`、`size` | [KakaMemberCenter:477](../ios/Kaka/KakaMemberCenter.swift#L477) |
| 主页座驾墙 | POST | `/_v2/vehicle/wall` | `vehicleWall` | `userId*` | [KakaMemberCenter:503](../ios/Kaka/KakaMemberCenter.swift#L503) |
| 座驾墙未读红点 | POST | `/_v2/vehicle/unread` | `vehicleUnread` | 无 | [KakaMemberCenter:614](../ios/Kaka/KakaMemberCenter.swift#L614) |
| 我的 Club 申请 | POST | `/_v2/club/myApplications` | `clubMyApplications` | 无 | [KakaMemberCenter:494](../ios/Kaka/KakaMemberCenter.swift#L494) |
| Club 任务面板 | POST | `/_v2/club/task/panel` | `clubTaskPanel` | `clubId`、`imTeamId` | [KakaMemberCenter:1690](../ios/Kaka/KakaMemberCenter.swift#L1690) |
| Club 卡片 | POST | `/_v2/club/card` | `clubCard` | `clubId`、`imTeamId`、`ownerUserId` | [KakaMemberCenter:1689](../ios/Kaka/KakaMemberCenter.swift#L1689) |
| Club 成员列表 | POST | `/_v2/club/members` | `clubMembers` | `clubId`、`imTeamId`、`page`、`size` | [KakaMemberCenter:1694](../ios/Kaka/KakaMemberCenter.swift#L1694) |
| Club 成员资料卡 | POST | `/_v2/club/memberCard` | `clubMemberCard` | `userId`、`yxAccid`、`clubId`、`imTeamId` | [KakaMemberCenter:1506](../ios/Kaka/KakaMemberCenter.swift#L1506) |
| Party 房幸运数字配置 | POST | `/_v2/party/luckyNumber/getConfig` | `partyLuckyNumberGetConfig` | `roomId*` | [KakaRoomActivity:434](../ios/Kaka/KakaRoomActivity.swift#L434) |
| Party 房幸运数字中奖记录 | POST | `/_v2/party/luckyNumber/history` | `partyLuckyNumberHistory` | `roomId*`、`pageNo`、`pageSize` | [KakaRoomActivity:439](../ios/Kaka/KakaRoomActivity.swift#L439) |
| 「我的背包」已读 | POST | `/_v2/item/markRead` | `itemMarkRead` | 无 | [KakaMemberCenter:774](../ios/Kaka/KakaMemberCenter.swift#L774) |
| 主页座驾墙已读 | POST | `/_v2/vehicle/markRead` | `vehicleMarkRead` | 无 | [KakaMemberCenter:779](../ios/Kaka/KakaMemberCenter.swift#L779) |
| 游戏留存心跳 | POST | `/_v2/gameRetention/heartbeat` | `gameRetentionHeartbeat` | `seconds*` | [KakaMemberCenter:2123](../ios/Kaka/KakaMemberCenter.swift#L2123) |
| 道具穿戴 / 卸下 | POST | `/_v2/item/ops` | `itemOps` | `type*`、`id*` | [KakaMemberCenter:1046](../ios/Kaka/KakaMemberCenter.swift#L1046) |
| 收藏 / 取消收藏音乐 | POST | `/_v2/party/music/like` | `partyMusicLike` | `songId*`、`type*`、`musicType` | [KakaVoiceRoomMusic:108](../ios/Kaka/KakaVoiceRoomMusic.swift#L108) |
| 上传本地音乐 | POST | `/_v2/party/music/uploadLocalMusic` | `partyMusicUploadLocalMusic` | `roomId*`、`musicList*`、`musicList.songName`、`musicList.musicUrl`、`musicList.durationSeconds`、`musicList.fileFormat` | [KakaVoiceRoomMusic:167](../ios/Kaka/KakaVoiceRoomMusic.swift#L167) |
| 删除本地音乐 | POST | `/_v2/party/music/removeLocalMusic` | `partyMusicRemoveLocalMusic` | `musicIdList*` | [KakaVoiceRoomMusic:128](../ios/Kaka/KakaVoiceRoomMusic.swift#L128) |
| 解除踢出拉黑 | POST | `/_v2/party/room/removeKickOutBlacklist` | `partyRoomRemoveKickOutBlacklist` | `roomId*`、`targetUserId*` | [KakaServiceBridge:63](../ios/Kaka/KakaServiceBridge.swift#L63) |
| Party 活动取消预约 | POST | `/_v2/party/event/unsubscribe` | `partyEventUnsubscribe` | `eventId*` | [KakaMemberCenter:1374](../ios/Kaka/KakaMemberCenter.swift#L1374) |
| 保存 Party 房幸运数字配置 | POST | `/_v2/party/luckyNumber/saveConfig` | `partyLuckyNumberSaveConfig` | `roomId*`、`numberRangeCode`、`luckyNumber`、`adminCanSet` | [KakaRoomActivity:550](../ios/Kaka/KakaRoomActivity.swift#L550) |
| Party 佩戴 / 取消佩戴勋章 | POST | `/_v2/party/user/wearMedal` | `partyUserWearMedal` | `medalIds`、`wearStatus*` | [KakaMemberCenter:1052](../ios/Kaka/KakaMemberCenter.swift#L1052) |
| 修改 Party 房公告 | POST | `/_v2/party/room/editAnnouncement` | `partyRoomEditAnnouncement` | `roomId*`、`announcement` | [KakaServiceBridge:48](../ios/Kaka/KakaServiceBridge.swift#L48) |
| 设置 Party 房背景图 | POST | `/_v2/party/room/setBgImages` | `partyRoomSetBgImages` | `roomId*`、`bgImgId*` | [KakaServiceBridge:51](../ios/Kaka/KakaServiceBridge.swift#L51) |
| 邀请进 Party 房 | POST | `/_v2/party/room/inviteUserRoom` | `partyRoomInviteUserRoom` | `inviteYxAccIds*`、`roomId*` | [KakaServiceBridge:75](../ios/Kaka/KakaServiceBridge.swift#L75) |
| Party 房进场特效 | POST | `/_v2/party/room/openEffect` | `partyRoomOpenEffect` | `type`、`roomId*` | [KakaNativeRooms:2478](../ios/Kaka/KakaNativeRooms.swift#L2478) |
| 同款坐骑快捷推送配置 | POST | `/_v2/mount/quick/config` | `mountQuickConfig` | `yxRoomId` | [KakaMemberCenter:615](../ios/Kaka/KakaMemberCenter.swift#L615) |
| 撤回 Party 房公屏消息 | POST | `/_v2/party/msg/delete` | `partyMsgDelete` | `roomId*`、`msgIdServer*`、`msgTimetag*`、`fromAccid*` | [KakaNativeRooms:5734](../ios/Kaka/KakaNativeRooms.swift#L5734) |
| Party 房幸运数字抽数 | POST | `/_v2/party/luckyNumber/generate` | `partyLuckyNumberGenerate` | `roomId*` | [KakaRoomActivity:541](../ios/Kaka/KakaRoomActivity.swift#L541) |
| Party 活动分享 | POST | `/_v2/party/event/share` | `partyEventShare` | `eventId*`、`inviteYxAccIds*` | [KakaMemberCenter:1992](../ios/Kaka/KakaMemberCenter.swift#L1992) |
| Party 活动创建 | POST | `/_v2/party/event/create` | `partyEventCreate` | `partyRoomId*`、`title*`、`description`、`coverUrl*`、`startTimeMs*`、`endTimeMs*` | [KakaMemberCenter:1918](../ios/Kaka/KakaMemberCenter.swift#L1918) |
| Party 活动编辑 | POST | `/_v2/party/event/edit` | `partyEventEdit` | `eventId*`、`title`、`description`、`coverUrl`、`startTimeMs`、`endTimeMs` | [KakaMemberCenter:1923](../ios/Kaka/KakaMemberCenter.swift#L1923) |
| Party 活动取消 | POST | `/_v2/party/event/cancel` | `partyEventCancel` | `eventId*` | [KakaMemberCenter:1368](../ios/Kaka/KakaMemberCenter.swift#L1368) |
| Party 活动预约 | POST | `/_v2/party/event/subscribe` | `partyEventSubscribe` | `eventId*` | [KakaMemberCenter:1375](../ios/Kaka/KakaMemberCenter.swift#L1375) |
| Club 申请加入 | POST | `/_v2/club/apply` | `clubApply` | `clubId*` | [KakaMemberCenter:1472](../ios/Kaka/KakaMemberCenter.swift#L1472) |
| Club 申请退出 | POST | `/_v2/club/exit/request` | `clubExitRequest` | `clubId*` | [KakaMemberCenter:1476](../ios/Kaka/KakaMemberCenter.swift#L1476) |
| 创建 Party 房 | POST | `/_v2/party/room/create` | `partyRoomCreate` | `roomName*`、`roomAvatar`、`greetingMessage*`、`roomLanguage*`、`roomTempId`、`roomType`、`bgImgId` | [KakaServiceBridge:43](../ios/Kaka/KakaServiceBridge.swift#L43) |
| 修改 Party 房资料 | POST | `/_v2/party/room/updateRoom` | `partyRoomUpdateRoom` | `roomId*`、`roomName`、`greetingMessage`、`roomLanguage`、`roomAvatar`、`roomType` | [KakaServiceBridge:40](../ios/Kaka/KakaServiceBridge.swift#L40) |
| Party 房锁房 / 解锁 | POST | `/_v2/party/room/lockRoom` | `partyRoomLockRoom` | `roomId*`、`lockRoomFlag*`、`password` | [KakaServiceBridge:49](../ios/Kaka/KakaServiceBridge.swift#L49) |
| 播放 / 暂停音乐 | POST | `/_v2/party/music/play` | `partyMusicPlay` | `songId`、`roomId*`、`musicType`、`playMode`、`volume`、`actionType*` | [KakaVoiceRoomMusic:114](../ios/Kaka/KakaVoiceRoomMusic.swift#L114) |
| 修改音乐播放设置 | POST | `/_v2/party/music/update` | `partyMusicUpdate` | `roomId*`、`songId`、`volume`、`playMode`、`playStatus` | [KakaVoiceRoomMusic:125](../ios/Kaka/KakaVoiceRoomMusic.swift#L125) |
| 开启 / 关闭音乐 | POST | `/_v2/party/music/enableMusic` | `partyMusicEnableMusic` | `roomId*`、`isEnable*`、`yxRoomId*` | [KakaVoiceRoomMusic:106](../ios/Kaka/KakaVoiceRoomMusic.swift#L106) |
| 修改 Party 申请上麦开关 | POST | `/_v2/party/room/updateOnSeatEnable` | `partyRoomUpdateOnSeatEnable` | `roomId*`、`enable*` | [KakaServiceBridge:50](../ios/Kaka/KakaServiceBridge.swift#L50) |
| 关闭 Party 接待位 | POST | `/_v2/party/seat/closeHostSeat` | `partySeatCloseHostSeat` | `roomId*`、`yxRoomId*`、`seatIndex`、`roomTempId` | [KakaServiceBridge:68](../ios/Kaka/KakaServiceBridge.swift#L68) |
| 放弃 Party 排麦申请 | POST | `/_v2/party/seat/giveUpQueueSeat` | `partySeatGiveUpQueueSeat` | `roomId*`、`yxRoomId*` | [KakaRealtimeMedia:645](../ios/Kaka/KakaRealtimeMedia.swift#L645) |
| 锁定或解锁 Party 麦位 | POST | `/_v2/party/seat/lockSeat` | `partySeatLockSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`operatorType*`、`roomTempId` | [KakaServiceBridge:70](../ios/Kaka/KakaServiceBridge.swift#L70) |
| 拒绝 Party 排麦申请 | POST | `/_v2/party/seat/refuseQueueSeat` | `partySeatRefuseQueueSeat` | `roomId*`、`targetUserId*`、`yxRoomId*` | [KakaServiceBridge:55](../ios/Kaka/KakaServiceBridge.swift#L55) |
| 同意 Party 上麦申请 | POST | `/_v2/party/seat/agreeSeat` | `partySeatAgreeSeat` | `roomId*`、`seatIndex*`、`targetUserId*`、`operatorType*`、`yxRoomId*`、`roomTempId` | [KakaServiceBridge:53](../ios/Kaka/KakaServiceBridge.swift#L53) |
| Party 下麦 | POST | `/_v2/party/seat/downSeat` | `partySeatDownSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`isSelf`、`roomTempId`、`isAdmin` | [KakaRealtimeMedia:652](../ios/Kaka/KakaRealtimeMedia.swift#L652) |
| Party 抱上麦或抱下麦 | POST | `/_v2/party/seat/holdSeat` | `partySeatHoldSeat` | `roomId*`、`seatIndex*`、`targetUserId*`、`operatorType*`、`yxRoomId*`、`roomTempId` | [KakaServiceBridge:72](../ios/Kaka/KakaServiceBridge.swift#L72) |
| 申请 Party 上麦 | POST | `/_v2/party/seat/onSeat` | `partySeatOnSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`isSelf`、`roomTempId`、`isAdmin` | [KakaRealtimeMedia:616](../ios/Kaka/KakaRealtimeMedia.swift#L616) |
| 禁用或解禁 Party 麦克风 | POST | `/_v2/party/seat/prohibitSeat` | `partySeatProhibitSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`operatorType*`、`roomTempId` | [KakaServiceBridge:64](../ios/Kaka/KakaServiceBridge.swift#L64) |
| 更新 Party 麦位媒体开关 | POST | `/_v2/party/seat/updateMedia` | `partySeatUpdateMedia` | `roomId*`、`seatIndex*`、`type*`、`enable*`、`yxRoomId*` | [KakaRealtimeMedia:667](../ios/Kaka/KakaRealtimeMedia.swift#L667) |
| 进入 Party 房间 | POST | `/_v2/party/room/enter` | `partyRoomEnter` | `roomId*`、`password`、`roomTempId`、`isAnchor` | [KakaAccountStore:210](../ios/Kaka/KakaAccountStore.swift#L210)、[KakaRealtimeMedia:800](../ios/Kaka/KakaRealtimeMedia.swift#L800) |
| 退出 Party 房间 | POST | `/_v2/party/room/exitRoom` | `partyRoomExitRoom` | `roomId*`、`seatIndex*`、`yxRoomId*` | [KakaRealtimeMedia:831](../ios/Kaka/KakaRealtimeMedia.swift#L831) |
| 将用户踢出 Party 房间 | POST | `/_v2/party/room/kickOutRoom` | `partyRoomKickOutRoom` | `roomId*`、`seatIndex*`、`targetUserId*`、`yxRoomId*`、`banType` | [KakaServiceBridge:61](../ios/Kaka/KakaServiceBridge.swift#L61) |
| 设置或撤销 Party 房管 | POST | `/_v2/party/room/setAdmin` | `partyRoomSetAdmin` | `roomId*`、`userId*`、`operationType*` | [KakaServiceBridge:59](../ios/Kaka/KakaServiceBridge.swift#L59) |
| 切换麦位 | POST | `/_v2/party/seat/exchangeSeat` | `partySeatExchangeSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`operatorType*`、`seatType*`、`roomTempId*` | [KakaRealtimeMedia:630](../ios/Kaka/KakaRealtimeMedia.swift#L630) |
| 邀请用户上麦 | POST | `/_v2/party/seat/inviteOnSeat` | `partySeatInviteOnSeat` | `roomId*`、`seatIndex*`、`targetUserId*`、`operatorType*`、`yxRoomId*`、`roomTempId*` | [KakaVoiceRoomModeration:578](../ios/Kaka/KakaVoiceRoomModeration.swift#L578) |
| 响应视频位邀请 | POST | `/_v2/party/seat/respondInvite` | `partySeatRespondInvite` | `roomId*`、`yxRoomId*`、`seatIndex*`、`inviteId*`、`action*`、`roomTempId` | [KakaNativeRooms:4159](../ios/Kaka/KakaNativeRooms.swift#L4159) |
| 设置接待位 | POST | `/_v2/party/seat/setHostSeat` | `partySeatSetHostSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`roomTempId` | [KakaServiceBridge:66](../ios/Kaka/KakaServiceBridge.swift#L66) |
| 切换房间模板 | POST | `/_v2/party/seat/switchRoomTemp` | `partySeatSwitchRoomTemp` | `roomId*`、`yxRoomId*`、`roomTempId*`、`oldTempId` | [KakaRealtimeMedia:314](../ios/Kaka/KakaRealtimeMedia.swift#L314) |
| 宝石兑换钻石 | POST | `/_v2/gem/exchangeDiamond` | `gemExchangeDiamond` | `gemNum*` | [KakaMemberCenter:723](../ios/Kaka/KakaMemberCenter.swift#L723) |
| 购买商城道具 | POST | `/_v2/itemShop/purchase` | `itemShopPurchase` | `shopConfigId*`、`skuId*`、`quantity*` | [KakaMemberCenter:1643](../ios/Kaka/KakaMemberCenter.swift#L1643) |
| 领取游戏留存任务奖励 | POST | `/_v2/gameRetention/claim` | `gameRetentionClaim` | `taskId*` | [KakaMemberCenter:1041](../ios/Kaka/KakaMemberCenter.swift#L1041) |
| 领取全部已完成的游戏留存任务奖励 | POST | `/_v2/gameRetention/claimAll` | `gameRetentionClaimAll` | 无 | [KakaMemberCenter:756](../ios/Kaka/KakaMemberCenter.swift#L756) |
| 发送付费弹幕 | POST | `/_v2/party/bullet/send` | `partyBulletSend` | `roomId*`、`content*`、`bulletScope*`、`originBillId`、`yxRoomId*`、`hostUserId*` | [KakaRoomActivity:676](../ios/Kaka/KakaRoomActivity.swift#L676) |
| Party背包送礼 | POST | `/_v2/party/gift/sendGiftFromBackpack` | `partyGiftSendGiftFromBackpack` | `giftId*`、`num*`、`yxAccidList*`、`roomId*` | [KakaRoomActivity:1027](../ios/Kaka/KakaRoomActivity.swift#L1027) |
| Party付费及幸运送礼 | POST | `/_v2/party/gift/sendGift` | `partyGiftSendGift` | `yxAccidList*`、`giftId*`、`num*`、`scene`、`roomId*`、`hitTargetUserId`、`hitTargetYxAccid` | [KakaLiveGifts:507](../ios/Kaka/KakaLiveGifts.swift#L507) |
| 派对 PK 模板列表 | POST | `/_v2/party/battle/templates` | `partyBattleTemplates` | 无 | [KakaRoomActivity:448](../ios/Kaka/KakaRoomActivity.swift#L448) |
| 派对 PK 结算详情 | POST | `/_v2/party/battle/settlement` | `partyBattleSettlement` | `pkId*` | [KakaRoomActivity:455](../ios/Kaka/KakaRoomActivity.swift#L455) |
| 派对 PK 上麦申请列表 | POST | `/_v2/party/battle/applications` | `partyBattleApplications` | `roomId*` | [KakaRoomActivity:459](../ios/Kaka/KakaRoomActivity.swift#L459) |
| 派对 PK 状态 | POST | `/_v2/party/battle/state` | `partyBattleState` | `roomId*` | [KakaRoomActivity:442](../ios/Kaka/KakaRoomActivity.swift#L442) |
| 发起派对 PK | POST | `/_v2/party/battle/start` | `partyBattleStart` | `roomId*`、`templateId*`、`durationSec*`、`hostInitialTeam` | [KakaRoomActivity:694](../ios/Kaka/KakaRoomActivity.swift#L694) |
| 立即开始派对 PK | POST | `/_v2/party/battle/startNow` | `partyBattleStartNow` | `pkId*` | [KakaRoomActivity:700](../ios/Kaka/KakaRoomActivity.swift#L700) |
| 强制结束派对 PK | POST | `/_v2/party/battle/forceEnd` | `partyBattleForceEnd` | `pkId*` | [KakaRoomActivity:724](../ios/Kaka/KakaRoomActivity.swift#L724) |
| 审核派对 PK 上麦申请 | POST | `/_v2/party/battle/approveApply` | `partyBattleApproveApply` | `pkId*`、`applyId*`、`approve*` | [KakaRoomActivity:715](../ios/Kaka/KakaRoomActivity.swift#L715) |
| 宝箱领奖状态确认 | POST | `/_v2/party/megaJackpot/rewardConfirm` | `partyMegaJackpotRewardConfirm` | `boxId*` | [KakaRoomActivity:807](../ios/Kaka/KakaRoomActivity.swift#L807) |
| 宝箱离房兼容接口 | POST | `/_v2/party/megaJackpot/leave` | `partyMegaJackpotLeave` | `boxId*` | [KakaRoomActivity:823](../ios/Kaka/KakaRoomActivity.swift#L823) |
| 宝箱房间状态 | POST | `/_v2/party/megaJackpot/roomState` | `partyMegaJackpotRoomState` | `roomId*` | [KakaRoomActivity:482](../ios/Kaka/KakaRoomActivity.swift#L482) |
| 宝箱详情 | POST | `/_v2/party/megaJackpot/detail` | `partyMegaJackpotDetail` | `boxId*` | [KakaRoomActivity:485](../ios/Kaka/KakaRoomActivity.swift#L485) |
| 宝箱开奖结果 | POST | `/_v2/party/megaJackpot/result` | `partyMegaJackpotResult` | `boxId*` | [KakaRoomActivity:488](../ios/Kaka/KakaRoomActivity.swift#L488) |
| 宝箱购票 | POST | `/_v2/party/megaJackpot/buyTicket` | `partyMegaJackpotBuyTicket` | `boxId*`、`ticketCount*`、`requestId*` | [KakaRoomActivity:813](../ios/Kaka/KakaRoomActivity.swift#L813) |
| 幸运转盘配置 | POST | `/_v2/party/superWheel/config` | `partySuperWheelConfig` | 无 | [KakaRoomActivity:475](../ios/Kaka/KakaRoomActivity.swift#L475) |
| 幸运转盘状态 | POST | `/_v2/party/superWheel/state` | `partySuperWheelState` | `roomId*` | [KakaRoomActivity:478](../ios/Kaka/KakaRoomActivity.swift#L478) |
| 开启幸运转盘 | POST | `/_v2/party/superWheel/open` | `partySuperWheelOpen` | `roomId*`、`entryFee*` | [KakaRoomActivity:791](../ios/Kaka/KakaRoomActivity.swift#L791) |
| 加入幸运转盘 | POST | `/_v2/party/superWheel/join` | `partySuperWheelJoin` | `roundId*` | [KakaRoomActivity:794](../ios/Kaka/KakaRoomActivity.swift#L794) |
| 幸运转盘加注 | POST | `/_v2/party/superWheel/bet` | `partySuperWheelBet` | `roundId*`、`amount*` | [KakaRoomActivity:799](../ios/Kaka/KakaRoomActivity.swift#L799) |
| 充值钻石套餐列表 | POST | `/_v2/pay/rechargeList` | `payRechargeList` | 无 | [KakaCommerce:166](../ios/Kaka/KakaCommerce.swift#L166) |
| 创建充值订单 | POST | `/_v2/pay/createOrder` | `payCreateOrder` | `vipFlag*`、`skuInfoId*`、`productId*`、`paymentMethodType*`、`showType` | [KakaCommerce:328](../ios/Kaka/KakaCommerce.swift#L328) |
| 订单状态(轮询) | POST | `/_v2/pay/orderStatus` | `payOrderStatus` | `orderCode*` | [KakaCommerce:403](../ios/Kaka/KakaCommerce.swift#L403) |
| iOS 内购验单 | POST | `/_v2/pay/verifyIosPurchase` | `payVerifyIosPurchase` | `transactionId*`、`payload*`、`callbackResult*` | [KakaCommerce:379](../ios/Kaka/KakaCommerce.swift#L379) |
| 引导用常用充值档 | POST | `/_v2/pay/commonRecharge` | `payCommonRecharge` | 无 | [KakaCommerce:183](../ios/Kaka/KakaCommerce.swift#L183) |
| Special Offer 状态与配置 | POST | `/_v2/pay/special-offer/state` | `paySpecialOfferState` | 无 | [KakaNativeStudio:2366](../ios/Kaka/KakaNativeStudio.swift#L2366) |
| Special Offer 触发上报 | POST | `/_v2/pay/special-offer/trigger` | `paySpecialOfferTrigger` | 无 | [KakaNativeStudio:2383](../ios/Kaka/KakaNativeStudio.swift#L2383) |
| Special Offer 重置 | POST | `/_v2/pay/special-offer/reset` | `paySpecialOfferReset` | 无 | [KakaCommerce:396](../ios/Kaka/KakaCommerce.swift#L396) |
| 根据目标等级获取充值挡位 | POST | `/_v2/pay/partyRoomRecharge` | `payPartyRoomRecharge` | `roomTempLevel` | [KakaCommerce:210](../ios/Kaka/KakaCommerce.swift#L210) |
| 查询充值返奖记录 | POST | `/_v2/rechargeIncentive/info` | `rechargeIncentiveInfo` | 无 | [KakaMemberCenter:516](../ios/Kaka/KakaMemberCenter.swift#L516) |
| 领取一笔充值返奖 | POST | `/_v2/rechargeIncentive/claim` | `rechargeIncentiveClaim` | `recordId*` | [KakaMemberCenter:1067](../ios/Kaka/KakaMemberCenter.swift#L1067) |
| 获取金库入口状态 | POST | `/_v2/rebate/hasUnclaimed` | `rebateHasUnclaimed` | 无 | [KakaMemberCenter:608](../ios/Kaka/KakaMemberCenter.swift#L608) |
| 获取金库投资计划 | POST | `/_v2/rebate/investPlans` | `rebateInvestPlans` | `searchValue` | [KakaCommerce:288](../ios/Kaka/KakaCommerce.swift#L288)、[KakaMemberCenter:521](../ios/Kaka/KakaMemberCenter.swift#L521) |
| 一键领取今日金库返利 | POST | `/_v2/rebate/claim` | `rebateClaim` | 无 | [KakaMemberCenter:740](../ios/Kaka/KakaMemberCenter.swift#L740) |
| 获取金库历史计划 | POST | `/_v2/rebate/rebateHistory` | `rebateRebateHistory` | 无 | [KakaMemberCenter:520](../ios/Kaka/KakaMemberCenter.swift#L520) |
| 获取今日金库返利详情 | POST | `/_v2/rebate/today` | `rebateToday` | 无 | [KakaMemberCenter:522](../ios/Kaka/KakaMemberCenter.swift#L522) |
| 获取进行中的金库计划 | POST | `/_v2/rebate/plans` | `rebatePlans` | 无 | [KakaMemberCenter:519](../ios/Kaka/KakaMemberCenter.swift#L519) |
| 获取金库领取流水 | POST | `/_v2/rebate/history` | `rebateHistory` | `page`、`size` | [KakaMemberCenter:518](../ios/Kaka/KakaMemberCenter.swift#L518) |
| 房间火箭当前状态 | POST | `/_v2/rocket/state` | `rocketState` | `roomId*`、`roomType` | [KakaRoomActivity:847](../ios/Kaka/KakaRoomActivity.swift#L847) |
| 火箭礼物面板 | POST | `/_v2/rocket/giftPanel` | `rocketGiftPanel` | `roomType`、`roomId` | [KakaRoomActivity:850](../ios/Kaka/KakaRoomActivity.swift#L850) |
| 火箭可领奖列表 | POST | `/_v2/rocket/claim/list` | `rocketClaimList` | `roomId*`、`roomType` | [KakaRoomActivity:855](../ios/Kaka/KakaRoomActivity.swift#L855) |
| 火箭瓜分资格 | POST | `/_v2/rocket/claim/eligibility` | `rocketClaimEligibility` | `roomId*`、`periodNo`、`roomType` | [KakaRoomActivity:857](../ios/Kaka/KakaRoomActivity.swift#L857) |
| 火箭开奖宝箱领奖 | POST | `/_v2/rocket/claim` | `rocketClaim` | `claimId*` | [KakaRoomActivity:972](../ios/Kaka/KakaRoomActivity.swift#L972) |
| 动态列表 | POST | `/_v2/test/feed/list` | `testFeedList` | `pageNum*`、`pageSize*`、`tagFilter`、`onlyVip` | 仅 Debug · [KakaMemberCenter:2322](../ios/Kaka/KakaMemberCenter.swift#L2322) |
| 回声测试 | GET | `/_v2/test/echo` | `testEcho` | `msg`、`times` | 仅 Debug · [KakaMemberCenter:2309](../ios/Kaka/KakaMemberCenter.swift#L2309) |
| 任务奖励跑马灯 | POST | `/_v2/task/marquee` | `taskMarquee` | 无 | [KakaMemberCenter:505](../ios/Kaka/KakaMemberCenter.swift#L505) |
| 评价弹窗展示决策 | POST | `/_v2/ratingPopup/decide` | `ratingPopupDecide` | 无 | [KakaMemberCenter:2253](../ios/Kaka/KakaMemberCenter.swift#L2253) |
| 上报实际展示的评价或任务弹窗 | POST | `/_v2/ratingPopup/report` | `ratingPopupReport` | `popupType` | [KakaMemberCenter:2209](../ios/Kaka/KakaMemberCenter.swift#L2209) |
| 查询普通商店评价审核结果 | POST | `/_v2/ratingPopup/evaluation/status` | `ratingPopupEvaluationStatus` | 无 | [KakaMemberCenter:2244](../ios/Kaka/KakaMemberCenter.swift#L2244) |
| 查询商店评价资格与审核详情 | POST | `/_v2/appstore/evaluation/record/queryForceEvaluationV2` | `appstoreEvaluationRecordQueryForceEvaluationV2` | 无 | [KakaMemberCenter:2245](../ios/Kaka/KakaMemberCenter.swift#L2245) |
| 上报 Live 公屏任务 | POST | `/_v2/task/reportPublicChat` | `taskReportPublicChat` | `content*` | [KakaRoomChat:1363](../ios/Kaka/KakaRoomChat.swift#L1363) |
| 上报 Party 公屏任务 | POST | `/_v2/task/reportPartyPublicChat` | `taskReportPartyPublicChat` | `content*` | [KakaRoomChat:1362](../ios/Kaka/KakaRoomChat.swift#L1362) |
| 选择任务跳转直播间 | POST | `/_v2/task/supportPoolLiveRoom` | `taskSupportPoolLiveRoom` | 无 | [KakaNativeRooms:1683](../ios/Kaka/KakaNativeRooms.swift#L1683) |
| 选择福利任务 Party 房 | POST | `/_v2/task/partyRoom` | `taskPartyRoom` | 无 | [KakaNativeRooms:1676](../ios/Kaka/KakaNativeRooms.swift#L1676) |
| 查询任务引导弹窗配置 | POST | `/_v2/popup/mergeAllPopupV2` | `popupMergeAllPopupV2` | 无 | [KakaMemberCenter:471](../ios/Kaka/KakaMemberCenter.swift#L471) |
| 获取用户资料 | GET | `/_v2/test/user/profile` | `testUserProfile` | `userId*` | 仅 Debug · [KakaMemberCenter:2316](../ios/Kaka/KakaMemberCenter.swift#L2316) |
| 获取我的资料 | POST | `/_v2/user/info` | `userInfo` | 无 | [AppDelegate:239](../ios/Kaka/AppDelegate.swift#L239)、[KakaAccountStore:321](../ios/Kaka/KakaAccountStore.swift#L321)、[KakaCommerce:140](../ios/Kaka/KakaCommerce.swift#L140)、[KakaLiveGifts:178](../ios/Kaka/KakaLiveGifts.swift#L178)、[KakaMemberCenter:592](../ios/Kaka/KakaMemberCenter.swift#L592)、[KakaNativeStudio:2375](../ios/Kaka/KakaNativeStudio.swift#L2375)、[KakaServiceBridge:81](../ios/Kaka/KakaServiceBridge.swift#L81) |
| 更新我的资料 | POST | `/_v2/user/update` | `userUpdate` | `countryId`、`nickname`、`signature`、`gender`、`birthday`、`icon` | [KakaAvatarUpload:62](../ios/Kaka/KakaAvatarUpload.swift#L62)、[KakaServiceBridge:82](../ios/Kaka/KakaServiceBridge.swift#L82) |
| OSS 直传签名(头像/图片) | POST | `/_v2/user/ossParam` | `userOssParam` | 无 | [KakaAvatarUpload:112](../ios/Kaka/KakaAvatarUpload.swift#L112) |
| 关系列表(关注/粉丝/朋友) | POST | `/_v2/user/relations` | `userRelations` | `currentPage`、`pageSize`、`type*` | [KakaMemberCenter:488](../ios/Kaka/KakaMemberCenter.swift#L488)、[KakaNativeStore:456](../ios/Kaka/KakaNativeStore.swift#L456)、[KakaServiceBridge:76](../ios/Kaka/KakaServiceBridge.swift#L76) |
| 关注/取消关注/拉黑 | POST | `/_v2/user/followUser` | `userFollowUser` | `followUserId*`、`followType*` | [KakaServiceBridge:80](../ios/Kaka/KakaServiceBridge.swift#L80) |
| 关注中在线主播(消息页直播栏) | POST | `/_v2/user/follow/anchors-online` | `userFollowAnchorsOnline` | 无 | [KakaMemberCenter:483](../ios/Kaka/KakaMemberCenter.swift#L483) |
| 客服账号列表 | POST | `/_v2/user/customer-service` | `userCustomerService` | 无 | [KakaRoomChat:1195](../ios/Kaka/KakaRoomChat.swift#L1195) |
| 客服常见问题 | POST | `/_v2/user/customer/problems` | `userCustomerProblems` | 无 | [KakaServiceBridge:83](../ios/Kaka/KakaServiceBridge.swift#L83) |
| 等级详情(成长值+阶梯) | POST | `/_v2/user/levelInfo` | `userLevelInfo` | 无 | [KakaCommerce:155](../ios/Kaka/KakaCommerce.swift#L155) |
| 用户/主播个人名片 | POST | `/_v2/user/personalCard` | `userPersonalCard` | `userId*` | [KakaRoomActivity:918](../ios/Kaka/KakaRoomActivity.swift#L918)、[KakaRoomChat:1168](../ios/Kaka/KakaRoomChat.swift#L1168)、[KakaServiceBridge:77](../ios/Kaka/KakaServiceBridge.swift#L77) |
| 获取用户任务列表 | POST | `/_v2/task/list` | `taskList` | 无 | [KakaMemberCenter:506](../ios/Kaka/KakaMemberCenter.swift#L506) |
| 领取用户任务奖励 | POST | `/_v2/task/claim` | `taskClaim` | `taskCode*` | [KakaMemberCenter:1060](../ios/Kaka/KakaMemberCenter.swift#L1060) |
| 获取关注中直播主播 | POST | `/_v2/user/follow/anchors-live` | `userFollowAnchorsLive` | `currentPage`、`pageSize` | [KakaNativeRooms:1741](../ios/Kaka/KakaNativeRooms.swift#L1741) |
| 拉黑用户 | POST | `/_v2/user/block/add` | `userBlockAdd` | `userId`、`yxAccid`、`type` | [KakaRoomChat:1936](../ios/Kaka/KakaRoomChat.swift#L1936) |
| 解除拉黑 | POST | `/_v2/user/block/remove` | `userBlockRemove` | `userId`、`yxAccid`、`type` | [KakaRoomChat:1937](../ios/Kaka/KakaRoomChat.swift#L1937) |
| 我拉黑的用户列表 | POST | `/_v2/user/block/list` | `userBlockList` | `currentPage`、`pageSize` | [KakaMemberCenter:495](../ios/Kaka/KakaMemberCenter.swift#L495) |
| 我拉黑的用户ID集合 | POST | `/_v2/user/block/ids` | `userBlockIds` | 无 | [KakaNativeRooms:4814](../ios/Kaka/KakaNativeRooms.swift#L4814)、[KakaNativeStore:347](../ios/Kaka/KakaNativeStore.swift#L347) |
| 对方是否拉黑我(不区分type) | POST | `/_v2/user/block/status` | `userBlockStatus` | `userId`、`yxAccid` | [KakaRoomChat:990](../ios/Kaka/KakaRoomChat.swift#L990) |
| 是否被指定主播正式拉黑 | POST | `/_v2/user/block/anchor-check` | `userBlockAnchorCheck` | `userId`、`yxAccid` | [KakaRoomChat:974](../ios/Kaka/KakaRoomChat.swift#L974) |
| 我是否拉黑了对方 | POST | `/_v2/user/block/self-check` | `userBlockSelfCheck` | `userId`、`yxAccid` | [KakaRoomChat:975](../ios/Kaka/KakaRoomChat.swift#L975) |
| 用户主页详情 | POST | `/_v2/user/profile` | `userProfile` | `userId*` | [KakaMemberCenter:1564](../ios/Kaka/KakaMemberCenter.swift#L1564) |
| 个人主页礼物墙(按Tab) | POST | `/_v2/user/giftWall` | `userGiftWall` | `userId*`、`tab*` | [KakaMemberCenter:497](../ios/Kaka/KakaMemberCenter.swift#L497) |
| 精品包用户主动联系上报 | POST | `/_v2/user/reportContact` | `userReportContact` | `anchorId*`、`messageId*` | [KakaRoomChat:1131](../ios/Kaka/KakaRoomChat.swift#L1131) |
| 勋章穿戴摘要 | POST | `/_v2/user/medal/summary` | `userMedalSummary` | `userId` | [KakaMemberCenter:501](../ios/Kaka/KakaMemberCenter.swift#L501) |
| 勋章墙列表 | POST | `/_v2/user/medal/wall` | `userMedalWall` | `userId` | [KakaMemberCenter:499](../ios/Kaka/KakaMemberCenter.swift#L499) |
| 勋章系列详情 | POST | `/_v2/user/medal/detail` | `userMedalDetail` | `userId`、`seriesId*` | [KakaMemberCenter:1713](../ios/Kaka/KakaMemberCenter.swift#L1713) |
| 本人勋章任务进度 | POST | `/_v2/user/medal/progress` | `userMedalProgress` | `seriesId*` | [KakaMemberCenter:1714](../ios/Kaka/KakaMemberCenter.swift#L1714) |
| 佩戴勋章 | POST | `/_v2/user/medal/wear/equip` | `userMedalWearEquip` | `userMedalId*`、`slotNo*` | [KakaMemberCenter:1428](../ios/Kaka/KakaMemberCenter.swift#L1428) |
| 卸下勋章 | POST | `/_v2/user/medal/wear/unequip` | `userMedalWearUnequip` | `slotNo*` | [KakaMemberCenter:1416](../ios/Kaka/KakaMemberCenter.swift#L1416) |
| 替换佩戴勋章 | POST | `/_v2/user/medal/wear/replace` | `userMedalWearReplace` | `userMedalId*`、`slotNo*` | [KakaMemberCenter:1424](../ios/Kaka/KakaMemberCenter.swift#L1424) |
| 交换佩戴勋章位置 | POST | `/_v2/user/medal/wear/swap` | `userMedalWearSwap` | `userMedalId*`、`slotNo*` | [KakaMemberCenter:1420](../ios/Kaka/KakaMemberCenter.swift#L1420) |
| 邀请活动展示配置 | POST | `/_v2/invite/fission/displayConfig` | `inviteFissionDisplayConfig` | 无 | [KakaMemberCenter:579](../ios/Kaka/KakaMemberCenter.swift#L579) |
| 本人邀请码和分享内容 | POST | `/_v2/invite/fission/myCode` | `inviteFissionMyCode` | 无 | [KakaMemberCenter:493](../ios/Kaka/KakaMemberCenter.swift#L493) |
| 我的邀请奖励和近七天记录 | POST | `/_v2/invite/fission/myInvitees` | `inviteFissionMyInvitees` | 无 | [KakaMemberCenter:490](../ios/Kaka/KakaMemberCenter.swift#L490) |
| 邀请奖励滚动播报 | POST | `/_v2/invite/fission/marquee` | `inviteFissionMarquee` | 无 | [KakaMemberCenter:492](../ios/Kaka/KakaMemberCenter.swift#L492) |
| 累计邀请奖励排行榜 | POST | `/_v2/invite/fission/leaderboard` | `inviteFissionLeaderboard` | 无 | [KakaMemberCenter:491](../ios/Kaka/KakaMemberCenter.swift#L491) |
| 邀请码绑定预探测 | POST | `/_v2/invite/fission/bindInfo` | `inviteFissionBindInfo` | 无 | [KakaMemberCenter:578](../ios/Kaka/KakaMemberCenter.swift#L578) |
| 填写邀请码绑定邀请人 | POST | `/_v2/invite/fission/bind` | `inviteFissionBind` | `inviteCode*` | [KakaMemberCenter:711](../ios/Kaka/KakaMemberCenter.swift#L711) |
| 用户等级权益详情 | POST | `/_v2/user/level/detail` | `userLevelDetail` | 无 | [KakaMemberCenter:507](../ios/Kaka/KakaMemberCenter.swift#L507) |
| 领取用户等级权益 | POST | `/_v2/user/level/benefit/claim` | `userLevelBenefitClaim` | `userLevel*`、`benefitType*`、`propId*` | [KakaMemberCenter:1063](../ios/Kaka/KakaMemberCenter.swift#L1063) |
| 发送账号绑定验证码 | POST | `/_v2/user/account/info/send` | `userAccountInfoSend` | `accountName*`、`accountType*`、`areaCode` | [KakaNativeStudio:3074](../ios/Kaka/KakaNativeStudio.swift#L3074) |
| 提交账号绑定 | POST | `/_v2/user/account/info/bind` | `userAccountInfoBind` | `accountName*`、`accountType*`、`areaCode`、`code*` | [KakaNativeStudio:3071](../ios/Kaka/KakaNativeStudio.swift#L3071) |
| VIP 特权 + 当前状态 | POST | `/_v2/vip/info` | `vipInfo` | 无 | [KakaMemberCenter:510](../ios/Kaka/KakaMemberCenter.swift#L510) |
| 获取VIP支付模板 | POST | `/_v2/vip/packages` | `vipPackages` | 无 | [KakaCommerce:286](../ios/Kaka/KakaCommerce.swift#L286)、[KakaMemberCenter:509](../ios/Kaka/KakaMemberCenter.swift#L509) |
| VIP首购弹窗信息 | POST | `/_v2/vip/firstPurchase/popup` | `vipFirstPurchasePopup` | 无 | [KakaMemberCenter:583](../ios/Kaka/KakaMemberCenter.swift#L583) |
| 查询钻石消费明细 | POST | `/_v2/wallet/diamond/flow/list` | `walletDiamondFlowList` | `pageNum*`、`pageSize*` | [KakaMemberCenter:512](../ios/Kaka/KakaMemberCenter.swift#L512) |

## 正式文档未提供的旧版声明

- `/_v2/home/tags` 首页标签配置
- `/_v2/customer-service/channel` 获取或创建专属客服群
- `/_v2/customer-service/tickets/pending-rating` 查询最新待评分客服工单
- `/_v2/customer-service/tickets/rating` 查询指定客服工单评分
- `/_v2/customer-service/tickets/rating/submit` 提交客服工单评分
- `/_v2/moments/queryList` 分页查询朋友圈列表
- `/_v2/moments/detail` 查询朋友圈单帖详情
- `/_v2/moments/delete` 删除本人发布的朋友圈
- `/_v2/party/room/game/list` Party 房可选游戏列表
- `/_v2/party/room/game/status` Party 房游戏状态
- `/_v2/party/room/game/start` 开启 Party 房游戏
- `/_v2/party/room/game/change` 切换 Party 房游戏
- `/_v2/party/room/game/close` 关闭 Party 房游戏
- `/_v2/party/program/list` 查询 Party 房节目单
- `/_v2/party/program/performers` 查询节目候选表演者
- `/_v2/party/program/create` 创建 Party 房节目
- `/_v2/party/program/update` 编辑 Party 房节目
- `/_v2/party/program/delete` 删除 Party 房节目
- `/_v2/party/program/setEnabled` 启用或停用 Party 房节目单
- `/_v2/party/program/want` 记录节目想看
- `/_v2/party/program/read` 标记 Party 房节目单已读
- `/_v2/party/program/sponsorStatus` 查询节目赞助订单状态
- `/_v2/agent/getAgentUserList` 代充服务商列表
- `/_v2/firstPack/getEntryInfo` 查询首充礼包入口及档位
- `/_v2/firstPack/claim` 领取首充礼包分日奖励
- `/_v2/task/submitReview` 提交五星好评截图
