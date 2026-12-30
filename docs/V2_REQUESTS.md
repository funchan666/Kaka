# Vava V2 请求索引

正式文档 384 条。排除设备登录、快速登录、视频通话、拨号匹配、Android 专用接口、商店评价任务、网页游戏、抽奖玩法、私聊收费、聊天卡、本地音乐上传、测试接口、审核专用目录、限时优惠、VIP 首购弹窗和代充服务商列表后，iOS 保留 288 条。另有 19 条旧版声明，当前环境不调用。

由 `tools/import_kaka_api.py` 读取原模板与正式原名 HTML 快照生成。表中使用业务原名，正式映射由 Supabase 中转从 Secrets 读取。星号表示必填。每行对应一个 Swift 请求构造方法，页面接入进度另见 [后端能力核对](BACKEND_COVERAGE.md)。

最后一列链接到各 Swift 文件中首个请求方法、路径或 Party 分发命令的引用，包含后台流程。排除生成的客户端、注释行和单独的枚举比较。仅客户端表示未找到业务引用。源码索引不代表已完成线上联调。

| 接口 | 方法 | 原始路径 | Swift | 请求字段 | 引用位置 |
| --- | --- | --- | --- | --- | --- |
| 主播详情 | POST | `/_v2/anchor/detail` | `anchorDetail` | `userId`、`yxAccid` | [KakaRoomChat:213](../ios/Kaka/KakaRoomChat.swift#L213)、[KakaServiceBridge:78](../ios/Kaka/KakaServiceBridge.swift#L78)、[VavaMoments:47](../ios/Kaka/VavaMoments.swift#L47) |
| 批量查询主播云信状态(by yxAccid) | POST | `/_v2/anchor/batchQueryYxStat` | `anchorBatchQueryYxStat` | `yxAccIds` | [KakaMemberCenter:648](../ios/Kaka/KakaMemberCenter.swift#L648) |
| 批量查询主播云信状态(by userId) | POST | `/_v2/anchor/batchQueryYxStatByUid` | `anchorBatchQueryYxStatByUid` | `userIds` | [KakaInbox:442](../ios/Kaka/KakaInbox.swift#L442)、[KakaServiceBridge:79](../ios/Kaka/KakaServiceBridge.swift#L79) |
| 刷新访问令牌 | POST | `/_v2/auth/token/refresh` | `authTokenRefresh` | `refreshToken*` | [KakaAccountStore:549](../ios/Kaka/KakaAccountStore.swift#L549) |
| 退出登录 | POST | `/_v2/auth/logout` | `authLogout` | 无 | [KakaAccountStore:483](../ios/Kaka/KakaAccountStore.swift#L483) |
| 苹果登录(Sign in with Apple) | POST | `/_v2/auth/apple/login` | `authAppleLogin` | `identityToken*`、`rawNonce*`、`appleUserId`、`nickname`、`adId`、`adjustInviteCode` | [KakaRemoteClient:183](../ios/Kaka/KakaRemoteClient.swift#L183) |
| 邮箱登录(邮箱+密码,注册登录合流) | POST | `/_v2/auth/email/login` | `authEmailLogin` | `email*`、`password*`、`adId`、`adjustInviteCode` | [KakaRemoteClient:178](../ios/Kaka/KakaRemoteClient.swift#L178) |
| 注销当前账号 | POST | `/_v2/auth/account/delete` | `authAccountDelete` | 无 | [KakaAccountStore:492](../ios/Kaka/KakaAccountStore.swift#L492) |
| 签到详情(7天+今日状态) | POST | `/_v2/checkin/detail` | `checkinDetail` | 无 | [KakaCommerce:226](../ios/Kaka/KakaCommerce.swift#L226)、[KakaMemberCenter:627](../ios/Kaka/KakaMemberCenter.swift#L627) |
| 执行签到(领取今日奖励) | POST | `/_v2/checkin/perform` | `checkinPerform` | 无 | [KakaCommerce:234](../ios/Kaka/KakaCommerce.swift#L234) |
| 领取签到充值宝箱 | POST | `/_v2/checkin/bonus/perform` | `checkinBonusPerform` | 无 | [KakaMemberCenter:840](../ios/Kaka/KakaMemberCenter.swift#L840) |
| App 启动一站式 | POST | `/_v2/config/open` | `configOpen` | `useSimCard`、`networkOperator`、`useVpn`、`useProxy`、`language`、`debug`、`otherAppNames`、`timezone`、`keyboards`、`channel`、`ajResult`、`adId` | [KakaAccountStore:199](../ios/Kaka/KakaAccountStore.swift#L199)、[KakaRemoteClient:74](../ios/Kaka/KakaRemoteClient.swift#L74) |
| 进包配置(CDN 域名替换) | POST | `/_v2/config/entry` | `configEntry` | 无 | [KakaAccountStore:467](../ios/Kaka/KakaAccountStore.swift#L467) |
| 系统配置下发 | POST | `/_v2/config/sysParams` | `configSysParams` | 无 | [KakaRoomChat:1041](../ios/Kaka/KakaRoomChat.swift#L1041) |
| 根据Key批量查询系统配置 | POST | `/_v2/config/queryByKeys` | `configQueryByKeys` | `keys*` | [KakaMemberCenter:641](../ios/Kaka/KakaMemberCenter.swift#L641) |
| CP Space(双人板块+CP List预览) | POST | `/_v2/cp/space` | `cpSpace` | `targetUserId*`、`previewSize` | [KakaMemberCenter:604](../ios/Kaka/KakaMemberCenter.swift#L604) |
| CP List分页 | POST | `/_v2/cp/list` | `cpList` | `targetUserId*`、`pageNum`、`pageSize` | [KakaMemberCenter:528](../ios/Kaka/KakaMemberCenter.swift#L528) |
| CP关系详情 | POST | `/_v2/cp/detail` | `cpDetail` | `relationId`、`userId`、`anchorId` | [KakaMemberCenter:1941](../ios/Kaka/KakaMemberCenter.swift#L1941) |
| CP静态配置 | POST | `/_v2/cp/config` | `cpConfig` | 无 | [KakaMemberCenter:527](../ios/Kaka/KakaMemberCenter.swift#L527) |
| 设置CP Space展示开关 | POST | `/_v2/cp/space/switch` | `cpSpaceSwitch` | `visible*` | [KakaMemberCenter:812](../ios/Kaka/KakaMemberCenter.swift#L812) |
| 钻石福袋档位配置 | POST | `/_v2/diamondGift/tierConfig` | `diamondGiftTierConfig` | 无 | [KakaRoomActivity:828](../ios/Kaka/KakaRoomActivity.swift#L828) |
| 房间进行中钻石福袋 | POST | `/_v2/diamondGift/roomCurrent` | `diamondGiftRoomCurrent` | `roomId*` | [KakaRoomActivity:825](../ios/Kaka/KakaRoomActivity.swift#L825) |
| 发送钻石福袋 | POST | `/_v2/diamondGift/send` | `diamondGiftSend` | `roomId*`、`tierId*`、`giftCount*`、`warmupMode` | [KakaRoomActivity:925](../ios/Kaka/KakaRoomActivity.swift#L925) |
| 抢钻石福袋 | POST | `/_v2/diamondGift/claim` | `diamondGiftClaim` | `giftId*` | [KakaRoomActivity:916](../ios/Kaka/KakaRoomActivity.swift#L916) |
| 钻石福袋详情 | POST | `/_v2/diamondGift/detail` | `diamondGiftDetail` | `giftId*` | [KakaRoomActivity:974](../ios/Kaka/KakaRoomActivity.swift#L974) |
| 钻石福袋中奖名单 | POST | `/_v2/diamondGift/winners` | `diamondGiftWinners` | `giftId*` | [KakaRoomActivity:976](../ios/Kaka/KakaRoomActivity.swift#L976) |
| 直播间列表(精简) | POST | `/_v2/discover/live/list` | `discoverLiveList` | `currentPage`、`pageSize`、`keyword`、`ids`、`isMiddleEast`、`ignoreAnchorIds`、`countryIds` | [KakaServiceBridge:22](../ios/Kaka/KakaServiceBridge.swift#L22) |
| 直播间详情(精简) | POST | `/_v2/discover/live/room/get` | `discoverLiveRoomGet` | `type`、`roomId*` | [KakaAccountStore:209](../ios/Kaka/KakaAccountStore.swift#L209)、[KakaLiveGifts:97](../ios/Kaka/KakaLiveGifts.swift#L97)、[KakaRealtimeMedia:775](../ios/Kaka/KakaRealtimeMedia.swift#L775)、[KakaRoomChat:1306](../ios/Kaka/KakaRoomChat.swift#L1306)、[KakaServiceBridge:25](../ios/Kaka/KakaServiceBridge.swift#L25) |
| 上报直播间入场特效 | POST | `/_v2/discover/live/openEffect` | `discoverLiveOpenEffect` | `anchorUserId*` | [KakaServiceBridge:27](../ios/Kaka/KakaServiceBridge.swift#L27) |
| 直播间 PK 详情/比分 | POST | `/_v2/discover/live/pk/detail` | `discoverLivePkDetail` | `roomId*`、`pkId` | [KakaRealtimeMedia:62](../ios/Kaka/KakaRealtimeMedia.swift#L62)、[KakaRoomActivity:442](../ios/Kaka/KakaRoomActivity.swift#L442) |
| 直播间 Agora RTC token | POST | `/_v2/discover/live/rtc/token` | `discoverLiveRtcToken` | `roomId*` | [KakaRealtimeMedia:785](../ios/Kaka/KakaRealtimeMedia.swift#L785) |
| 用户级 RTC token(频道无关) | POST | `/_v2/discover/rtc/user-token` | `discoverRtcUserToken` | 无 | [KakaRealtimeMedia:815](../ios/Kaka/KakaRealtimeMedia.swift#L815) |
| 礼物列表(精简) | POST | `/_v2/discover/live/gift/list` | `discoverLiveGiftList` | 无 | [KakaRoomActivity:833](../ios/Kaka/KakaRoomActivity.swift#L833) |
| 直播间送礼 | POST | `/_v2/discover/live/gift/send` | `discoverLiveGiftSend` | `roomId*`、`anchorYxAccid*`、`giftId*`、`num*`、`pkState` | [KakaLiveGifts:157](../ios/Kaka/KakaLiveGifts.swift#L157) |
| IM 送礼 | POST | `/_v2/discover/im/gift/send` | `discoverImGiftSend` | `yxAccid*`、`giftId*`、`num*`、`channelId`、`tempId`、`pkState`、`isFirst`、`isPay` | [KakaLiveGifts:382](../ios/Kaka/KakaLiveGifts.swift#L382) |
| 直播间心愿单(精简) | POST | `/_v2/discover/live/wishlist` | `discoverLiveWishlist` | `roomId*` | [KakaServiceBridge:98](../ios/Kaka/KakaServiceBridge.swift#L98) |
| 直播间送礼排行(精简) | POST | `/_v2/discover/live/rank` | `discoverLiveRank` | `roomId*`、`rankType*` | [KakaServiceBridge:86](../ios/Kaka/KakaServiceBridge.swift#L86) |
| 首页全站排行榜(精简) | POST | `/_v2/discover/home/rank` | `discoverHomeRank` | `boardType*`、`period*` | [KakaServiceBridge:85](../ios/Kaka/KakaServiceBridge.swift#L85) |
| 直播间在线观众(精简) | POST | `/_v2/discover/live/audience` | `discoverLiveAudience` | `roomId*` | [KakaServiceBridge:93](../ios/Kaka/KakaServiceBridge.swift#L93) |
| 在线主播列表(首页墙 All) | POST | `/_v2/discover/anchor/online` | `discoverAnchorOnline` | `tagId`、`awardId`、`currentPage`、`pageSize`、`onlineStatus`、`countryIds`、`isFollow`、`isInviteVersion`、`inviterId` | [KakaMemberCenter:525](../ios/Kaka/KakaMemberCenter.swift#L525) |
| 直播主播列表(首页墙 Live 特定包使用) | POST | `/_v2/discover/anchor/live` | `discoverAnchorLive` | `tagId`、`awardId`、`currentPage`、`pageSize`、`onlineStatus`、`countryIds`、`isFollow`、`isInviteVersion`、`inviterId` | [KakaMemberCenter:523](../ios/Kaka/KakaMemberCenter.swift#L523) |
| 搜索主播(昵称/UID) | POST | `/_v2/discover/search` | `discoverSearch` | `condition`、`pageNum`、`pageSize`、`type` | [KakaServiceBridge:96](../ios/Kaka/KakaServiceBridge.swift#L96) |
| 搜索页推荐主播 | POST | `/_v2/discover/search/recommend` | `discoverSearchRecommend` | `condition`、`pageNum`、`pageSize`、`type` | [KakaServiceBridge:95](../ios/Kaka/KakaServiceBridge.swift#L95) |
| 国家/地区列表 | POST | `/_v2/discover/country` | `discoverCountry` | `type` | [KakaServiceBridge:24](../ios/Kaka/KakaServiceBridge.swift#L24) |
| 完整版直播列表(v3 迁移-通用版) | POST | `/_v2/discover/live/pool` | `discoverLivePool` | `currentPage`、`pageSize`、`ids`、`ignoreAnchorIds`、`isMiddleEast`、`countryIds` | [KakaServiceBridge:23](../ios/Kaka/KakaServiceBridge.swift#L23) |
| 查询 PK 贡献值排行榜 top30 | POST | `/_v2/discover/live/pk/rank` | `discoverLivePkRank` | `pkId*`、`anchorId*` | [KakaRoomActivity:447](../ios/Kaka/KakaRoomActivity.swift#L447) |
| 查询用户排行榜(魅力/财富/CP) | POST | `/_v2/discover/user/rank` | `discoverUserRank` | `boardType*`、`period*` | [KakaMemberCenter:529](../ios/Kaka/KakaMemberCenter.swift#L529) |
| 点赞或取消点赞朋友圈 | POST | `/_v2/moments/like` | `momentsLike` | `id*`、`optionType*` | [VavaMoments:256](../ios/Kaka/VavaMoments.swift#L256) |
| 获取朋友圈评论 | POST | `/_v2/moments/getComments` | `momentsGetComments` | `friendsCircleId*`、`currentPage`、`pageSize` | [VavaMoments:1659](../ios/Kaka/VavaMoments.swift#L1659) |
| 评论朋友圈 | POST | `/_v2/moments/comment` | `momentsComment` | `friendsCircleId*`、`commentContent*`、`parentCommentId` | [VavaMoments:1705](../ios/Kaka/VavaMoments.swift#L1705) |
| 用户发布朋友圈 | POST | `/_v2/moments/create` | `momentsCreate` | `textContent*`、`imgUrls`、`displayRange` | [VavaMoments:1200](../ios/Kaka/VavaMoments.swift#L1200) |
| 关注主播列表(首页墙 Follow 标签) | POST | `/_v2/discover/anchor/follow` | `discoverAnchorFollow` | `currentPage`、`pageSize` | [KakaMemberCenter:524](../ios/Kaka/KakaMemberCenter.swift#L524) |
| 新主播列表(首页墙 New 标签) | POST | `/_v2/discover/anchor/new` | `discoverAnchorNew` | `currentPage`、`pageSize`、`countryIds` | [KakaServiceBridge:97](../ios/Kaka/KakaServiceBridge.swift#L97) |
| 朋友圈图片上传审核 | POST | `/_v2/moments/imgCheck` | `momentsImgCheck` | `imgUrls` | [VavaMoments:1180](../ios/Kaka/VavaMoments.swift#L1180) |
| 朋友圈发布配置 | POST | `/_v2/moments/publishConfig` | `momentsPublishConfig` | 无 | [VavaMoments:681](../ios/Kaka/VavaMoments.swift#L681) |
| 主播收礼周榜 | POST | `/_v2/discover/live/receiveRank` | `discoverLiveReceiveRank` | `rankType*`、`anchorUserId*` | [KakaRoomActivity:438](../ios/Kaka/KakaRoomActivity.swift#L438) |
| 本场贡献榜 | POST | `/_v2/discover/live/contributionRank` | `discoverLiveContributionRank` | `anchorId*`、`roomId*` | [KakaRoomActivity:431](../ios/Kaka/KakaRoomActivity.swift#L431) |
| 本场礼物记录 | POST | `/_v2/discover/live/giftRecord` | `discoverLiveGiftRecord` | `roomId*`、`currentPage`、`pageSize` | [KakaRoomActivity:432](../ios/Kaka/KakaRoomActivity.swift#L432) |
| 心愿单本场TOP6送礼人 | POST | `/_v2/discover/live/wish/top6` | `discoverLiveWishTop6` | `roomId*`、`anchorId*` | [KakaRoomActivity:435](../ios/Kaka/KakaRoomActivity.swift#L435) |
| 心愿单TOP6评价 | POST | `/_v2/discover/live/wish/rate` | `discoverLiveWishRate` | `roomId*`、`rating*` | [KakaRoomActivity:242](../ios/Kaka/KakaRoomActivity.swift#L242) |
| 直播间活动面板 | POST | `/_v2/discover/live/activity/panel` | `discoverLiveActivityPanel` | 无 | [KakaRoomActivity:477](../ios/Kaka/KakaRoomActivity.swift#L477) |
| 直播间活动配置列表 | POST | `/_v2/discover/live/activity/config` | `discoverLiveActivityConfig` | 无 | [KakaRoomActivity:480](../ios/Kaka/KakaRoomActivity.swift#L480) |
| 直播间送礼提示 | POST | `/_v2/discover/live/giftTip` | `discoverLiveGiftTip` | `roomId*` | [KakaRoomActivity:489](../ios/Kaka/KakaRoomActivity.swift#L489) |
| 幸运私语配置 | POST | `/_v2/discover/live/luckyWhisper` | `discoverLiveLuckyWhisper` | `roomId` | [KakaRoomActivity:491](../ios/Kaka/KakaRoomActivity.swift#L491) |
| 获取上下直播间(滑动切房) | POST | `/_v2/discover/live/room/recommend` | `discoverLiveRoomRecommend` | `anchorId*` | [KakaNativeStore:249](../ios/Kaka/KakaNativeStore.swift#L249) |
| 举报/反馈提交 | POST | `/_v2/feedback/save` | `feedbackSave` | `feedbackType*`、`targetUserId`、`roomId`、`suggestion`、`email`、`pics` | [KakaNativeStore:409](../ios/Kaka/KakaNativeStore.swift#L409) |
| 投诉类型列表 | POST | `/_v2/feedback/getFeedbackType` | `feedbackGetFeedbackType` | 无 | [KakaInbox:966](../ios/Kaka/KakaInbox.swift#L966) |
| 我的反馈列表 | POST | `/_v2/feedback/myList` | `feedbackMyList` | `language`、`page`、`size` | [KakaMemberCenter:558](../ios/Kaka/KakaMemberCenter.swift#L558) |
| 背包礼物列表 | POST | `/_v2/gift/backpack/list` | `giftBackpackList` | `scene`、`page`、`pageSize` | [KakaRoomActivity:873](../ios/Kaka/KakaRoomActivity.swift#L873)、[KakaServiceBridge:84](../ios/Kaka/KakaServiceBridge.swift#L84) |
| 背包送礼 | POST | `/_v2/gift/backpack/send` | `giftBackpackSend` | `yxAccidList*`、`giftId*`、`num*`、`scene*`、`liveRoomId`、`channelId`、`tempId`、`unlockType`、`pkState` | [KakaRoomActivity:948](../ios/Kaka/KakaRoomActivity.swift#L948) |
| 背包批量送礼 | POST | `/_v2/gift/backpack/send-batch` | `giftBackpackSendBatch` | `items*`、`items.giftId*`、`items.num*`、`yxAccidList*`、`scene*`、`liveRoomId`、`channelId`、`tempId`、`unlockType`、`pkState` | [KakaRoomActivity:884](../ios/Kaka/KakaRoomActivity.swift#L884) |
| 背包红点 | POST | `/_v2/gift/backpack/has-items` | `giftBackpackHasItems` | 无 | [KakaRoomActivity:865](../ios/Kaka/KakaRoomActivity.swift#L865) |
| 礼物列表V4(分类Tab+角标，Live专用) | POST | `/_v2/gift/list-v4` | `giftListV4` | `scene*`、`anchorId`、`roomTempLevel` | [KakaLiveGifts:125](../ios/Kaka/KakaLiveGifts.swift#L125) |
| 礼物列表V3(IM/私call场景) | POST | `/_v2/gift/list-v3` | `giftListV3` | `scene*`、`anchorId`、`roomTempLevel` | [KakaLiveGifts:324](../ios/Kaka/KakaLiveGifts.swift#L324) |
| 礼物博物馆 | POST | `/_v2/gift/museum` | `giftMuseum` | `anchorId*`、`type` | [KakaRoomActivity:459](../ios/Kaka/KakaRoomActivity.swift#L459) |
| 获取快捷送礼推荐 | POST | `/_v2/gift/giftDelivery` | `giftGiftDelivery` | 无 | [KakaRoomActivity:493](../ios/Kaka/KakaRoomActivity.swift#L493) |
| 守护面板聚合 | POST | `/_v2/guardian/panel` | `guardianPanel` | `anchorId*`、`source` | [KakaRoomActivity:836](../ios/Kaka/KakaRoomActivity.swift#L836) |
| 购买续费升级守护 | POST | `/_v2/guardian/purchase` | `guardianPurchase` | `anchorId*`、`levelCode*`、`durationDays*` | [KakaRoomActivity:936](../ios/Kaka/KakaRoomActivity.swift#L936) |
| 守护者列表 | POST | `/_v2/guardian/list` | `guardianList` | `anchorId*`、`pageNum`、`pageSize` | [KakaRoomActivity:456](../ios/Kaka/KakaRoomActivity.swift#L456) |
| 我的守护状态 | POST | `/_v2/guardian/my-status` | `guardianMyStatus` | `anchorId*` | [KakaRoomActivity:450](../ios/Kaka/KakaRoomActivity.swift#L450) |
| 守护等级权益 | POST | `/_v2/guardian/level-privilege` | `guardianLevelPrivilege` | `levelCode*` | [KakaRoomActivity:970](../ios/Kaka/KakaRoomActivity.swift#L970) |
| 发送消息聊天气泡 | POST | `/_v2/guardian/chat-bubble` | `guardianChatBubble` | `scene*`、`targetUserId` | [KakaRoomActivity:840](../ios/Kaka/KakaRoomActivity.swift#L840) |
| 当前生效守护等级 | POST | `/_v2/guardian/active-levels` | `guardianActiveLevels` | 无 | [KakaMemberCenter:665](../ios/Kaka/KakaMemberCenter.swift#L665) |
| 守护勋章显隐切换 | POST | `/_v2/guardian/display` | `guardianDisplay` | `anchorId*`、`displayFlag*` | [KakaRoomActivity:890](../ios/Kaka/KakaRoomActivity.swift#L890) |
| 主播守护数据 | POST | `/_v2/guardian/anchor-data` | `guardianAnchorData` | `anchorId*` | [KakaRoomActivity:842](../ios/Kaka/KakaRoomActivity.swift#L842) |
| 首页装饰位列表(banner/挂件) | POST | `/_v2/home/banner/list` | `homeBannerList` | `types*` | [KakaServiceBridge:94](../ios/Kaka/KakaServiceBridge.swift#L94) |
| 全服公共聊天室 ID | POST | `/_v2/im/publicChatroomId` | `imPublicChatroomId` | 无 | [KakaRoomChat:1300](../ios/Kaka/KakaRoomChat.swift#L1300) |
| 查询私密消息状态 | POST | `/_v2/im/private/check` | `imPrivateCheck` | `privateIds*` | [KakaNativeRooms:8444](../ios/Kaka/KakaNativeRooms.swift#L8444) |
| 破冰消息列表 | POST | `/_v2/im/breakIce` | `imBreakIce` | 无 | [KakaNativeRooms:5302](../ios/Kaka/KakaNativeRooms.swift#L5302) |
| 消息页高价值关系主播 | POST | `/_v2/im/connection/list` | `imConnectionList` | 无 | [KakaInbox:411](../ios/Kaka/KakaInbox.swift#L411)、[KakaMemberCenter:543](../ios/Kaka/KakaMemberCenter.swift#L543) |
| 消息页补位直播主播 | POST | `/_v2/im/live/list` | `imLiveList` | 无 | [KakaInbox:412](../ios/Kaka/KakaInbox.swift#L412)、[KakaMemberCenter:544](../ios/Kaka/KakaMemberCenter.swift#L544) |
| 直播间开播状态查询 | POST | `/_v2/live/room-status` | `liveRoomStatus` | `channelId*` | [KakaAccountStore:224](../ios/Kaka/KakaAccountStore.swift#L224)、[KakaServiceBridge:26](../ios/Kaka/KakaServiceBridge.swift#L26) |
| 幸运宝箱本周列表 | POST | `/_v2/luckyBox/list` | `luckyBoxList` | 无 | [KakaRoomActivity:821](../ios/Kaka/KakaRoomActivity.swift#L821) |
| 领取幸运宝箱 | POST | `/_v2/luckyBox/claim` | `luckyBoxClaim` | `boxId*` | [KakaRoomActivity:911](../ios/Kaka/KakaRoomActivity.swift#L911) |
| LuckySlots推荐主播 | POST | `/_v2/luckySlots/recommendAnchors` | `luckySlotsRecommendAnchors` | `limit` | [KakaMemberCenter:521](../ios/Kaka/KakaMemberCenter.swift#L521) |
| Moments 信息流 | POST | `/_v2/moments/feed` | `momentsFeed` | `cursorId`、`size` | [VavaMoments:52](../ios/Kaka/VavaMoments.swift#L52) |
| Party 房语言列表 | POST | `/_v2/party/room/language/list` | `partyRoomLanguageList` | 无 | [KakaServiceBridge:36](../ios/Kaka/KakaServiceBridge.swift#L36) |
| Party 房类型列表 | POST | `/_v2/party/room/getRoomTypeList` | `partyRoomGetRoomTypeList` | 无 | [KakaServiceBridge:34](../ios/Kaka/KakaServiceBridge.swift#L34) |
| Party 房麦位模版列表 | POST | `/_v2/party/room/getRoomTempList` | `partyRoomGetRoomTempList` | `type*` | [KakaServiceBridge:38](../ios/Kaka/KakaServiceBridge.swift#L38) |
| Party 房基础配置 | POST | `/_v2/party/room/getPartyBaseConfig` | `partyRoomGetPartyBaseConfig` | 无 | [KakaVoiceCreation:431](../ios/Kaka/KakaVoiceCreation.swift#L431) |
| Party 创房条件 | POST | `/_v2/party/room/getCreateRoomConditions` | `partyRoomGetCreateRoomConditions` | 无 | [KakaServiceBridge:35](../ios/Kaka/KakaServiceBridge.swift#L35) |
| Party 房一键发送词条 | POST | `/_v2/party/room/getQuickPhrases` | `partyRoomGetQuickPhrases` | `audienceType` | [KakaServiceBridge:33](../ios/Kaka/KakaServiceBridge.swift#L33) |
| 付费弹幕配置 | POST | `/_v2/party/bullet/config` | `partyBulletConfig` | 无 | [KakaRoomActivity:568](../ios/Kaka/KakaRoomActivity.swift#L568) |
| Party 房公告 | POST | `/_v2/party/room/getAnnouncement` | `partyRoomGetAnnouncement` | `roomId*` | [KakaServiceBridge:47](../ios/Kaka/KakaServiceBridge.swift#L47) |
| Party 房麦位列表 | POST | `/_v2/party/seat/list` | `partySeatList` | `roomId*` | [KakaRealtimeMedia:293](../ios/Kaka/KakaRealtimeMedia.swift#L293) |
| Party 房排麦队列 | POST | `/_v2/party/seat/getQueueSeatList` | `partySeatGetQueueSeatList` | `roomId*`、`pageSize`、`offset` | [KakaServiceBridge:52](../ios/Kaka/KakaServiceBridge.swift#L52) |
| Party 房音乐列表 | POST | `/_v2/party/music/list` | `partyMusicList` | `musicType*`、`pageSize`、`offset` | [KakaVoiceRoomMusic:75](../ios/Kaka/KakaVoiceRoomMusic.swift#L75) |
| Party 房音乐设置 | POST | `/_v2/party/music/settings` | `partyMusicSettings` | `roomId*` | [KakaVoiceRoomMusic:84](../ios/Kaka/KakaVoiceRoomMusic.swift#L84) |
| Charm 榜 | POST | `/_v2/party/room/rank/getCharmRanks` | `partyRoomRankGetCharmRanks` | `rankType*` | [KakaServiceBridge:89](../ios/Kaka/KakaServiceBridge.swift#L89) |
| UserRich 榜 | POST | `/_v2/party/room/rank/getUserRichRanks` | `partyRoomRankGetUserRichRanks` | `rankType*` | [KakaServiceBridge:91](../ios/Kaka/KakaServiceBridge.swift#L91) |
| PartyRich 榜 | POST | `/_v2/party/room/rank/getPartyRichRanks` | `partyRoomRankGetPartyRichRanks` | `rankType*`、`periodType` | [KakaServiceBridge:92](../ios/Kaka/KakaServiceBridge.swift#L92) |
| 房间贡献榜 | POST | `/_v2/party/room/rank/getContributionRanks` | `partyRoomRankGetContributionRanks` | `rankType*`、`roomId*`、`periodType` | [KakaServiceBridge:88](../ios/Kaka/KakaServiceBridge.swift#L88) |
| 榜单前三名头像 | POST | `/_v2/party/room/rank/getTop3RanksAvatar` | `partyRoomRankGetTop3RanksAvatar` | 无 | [KakaNativeRooms:7769](../ios/Kaka/KakaNativeRooms.swift#L7769) |
| Room 榜 | POST | `/_v2/party/room/rank/getRoomRanks` | `partyRoomRankGetRoomRanks` | `rankType*`、`periodType` | [KakaServiceBridge:90](../ios/Kaka/KakaServiceBridge.swift#L90) |
| 房间 Honor 榜 | POST | `/_v2/party/room/rank/getHonorRanks` | `partyRoomRankGetHonorRanks` | `rankType*`、`roomId*`、`periodType` | [KakaServiceBridge:87](../ios/Kaka/KakaServiceBridge.swift#L87) |
| Party 房列表 | POST | `/_v2/party/room/list` | `partyRoomList` | `pageSize`、`offset`、`languageCode`、`snapshotId`、`queryParam`、`version` | [KakaServiceBridge:28](../ios/Kaka/KakaServiceBridge.swift#L28) |
| 最近进入的 Party 房 | POST | `/_v2/party/room/recent/list` | `partyRoomRecentList` | `pageSize`、`offset` | [KakaServiceBridge:31](../ios/Kaka/KakaServiceBridge.swift#L31) |
| 关注的人的 Party 房 | POST | `/_v2/party/room/followed/list` | `partyRoomFollowedList` | `pageSize`、`offset` | [KakaServiceBridge:30](../ios/Kaka/KakaServiceBridge.swift#L30) |
| 我的 Party 房 | POST | `/_v2/party/room/getMyRoomAndFamilyInfo` | `partyRoomGetMyRoomAndFamilyInfo` | 无 | [KakaServiceBridge:39](../ios/Kaka/KakaServiceBridge.swift#L39) |
| 热度第一的 Party 房 | POST | `/_v2/party/room/top1/roomId` | `partyRoomTop1RoomId` | 无 | [KakaNativeRooms:1725](../ios/Kaka/KakaNativeRooms.swift#L1725) |
| Party 房上麦任务弹窗 | POST | `/_v2/party/room/getUserTaskPopInfo` | `partyRoomGetUserTaskPopInfo` | `roomId*` | [KakaRoomActivity:514](../ios/Kaka/KakaRoomActivity.swift#L514) |
| Party 首页 Banner | POST | `/_v2/party/room/homeBanner/list` | `partyRoomHomeBannerList` | 无 | [KakaServiceBridge:32](../ios/Kaka/KakaServiceBridge.swift#L32) |
| Party 房在线列表 | POST | `/_v2/party/room/getViewers` | `partyRoomGetViewers` | `roomId*`、`pageSize`、`offset`、`type` | [KakaServiceBridge:57](../ios/Kaka/KakaServiceBridge.swift#L57) |
| Party 房推荐邀请列表 | POST | `/_v2/party/room/getRecommendInviteList` | `partyRoomGetRecommendInviteList` | `roomId*`、`pageSize`、`offset`、`isHostSeat` | [KakaServiceBridge:74](../ios/Kaka/KakaServiceBridge.swift#L74) |
| Party 房资料卡 | POST | `/_v2/party/room/getRoomInfoCard` | `partyRoomGetRoomInfoCard` | `userId*`、`roomId` | [KakaServiceBridge:46](../ios/Kaka/KakaServiceBridge.swift#L46) |
| Party 房关注 / 粉丝列表 | POST | `/_v2/party/room/getFollowInfoList` | `partyRoomGetFollowInfoList` | `followType`、`pageIndex`、`pageSize` | [KakaMemberCenter:547](../ios/Kaka/KakaMemberCenter.swift#L547) |
| Party 房踢出黑名单 | POST | `/_v2/party/room/getKickOutBlacklist` | `partyRoomGetKickOutBlacklist` | `roomId*` | [KakaServiceBridge:58](../ios/Kaka/KakaServiceBridge.swift#L58) |
| Party 房表情 | POST | `/_v2/party/room/getPartyRoomEmojis` | `partyRoomGetPartyRoomEmojis` | 无 | [KakaRoomChat:1381](../ios/Kaka/KakaRoomChat.swift#L1381) |
| Party 房背景图（V1） | POST | `/_v2/party/room/getBgImages` | `partyRoomGetBgImages` | `pageSize`、`offset` | [KakaVoiceRoomManagement:106](../ios/Kaka/KakaVoiceRoomManagement.swift#L106) |
| Party 房背景图（V2） | POST | `/_v2/party/room/v2/getBgImages` | `partyRoomV2GetBgImages` | 无 | [KakaServiceBridge:37](../ios/Kaka/KakaServiceBridge.swift#L37) |
| Party 房当前背景图 | POST | `/_v2/party/room/getRoomBgImage` | `partyRoomGetRoomBgImage` | `roomId*` | [KakaRealtimeMedia:858](../ios/Kaka/KakaRealtimeMedia.swift#L858) |
| 道具背包分页（背包 + 商城合并） | POST | `/_v2/item/page` | `itemPage` | `type`、`pageIndex`、`pageSize`、`needTotalCount` | [KakaMemberCenter:564](../ios/Kaka/KakaMemberCenter.swift#L564) |
| 「我的背包」红点 | POST | `/_v2/item/redDot` | `itemRedDot` | 无 | [KakaMemberCenter:664](../ios/Kaka/KakaMemberCenter.swift#L664) |
| 道具商城详情 | POST | `/_v2/itemShop/detail` | `itemShopDetail` | `shopConfigId` | [KakaMemberCenter:1960](../ios/Kaka/KakaMemberCenter.swift#L1960) |
| 道具商城 SKU | POST | `/_v2/itemShop/getItem` | `itemShopGetItem` | `shopConfigId` | [KakaMemberCenter:1886](../ios/Kaka/KakaMemberCenter.swift#L1886) |
| 活动详情 | POST | `/_v2/activity/getActivityById` | `activityGetActivityById` | `id` | [KakaMemberCenter:1158](../ios/Kaka/KakaMemberCenter.swift#L1158) |
| 活动实时榜（前 100） | POST | `/_v2/leaderboard/getRealTimeRanking` | `leaderboardGetRealTimeRanking` | `subActivityId*` | [KakaMemberCenter:1929](../ios/Kaka/KakaMemberCenter.swift#L1929) |
| 活动榜我的排名 | POST | `/_v2/leaderboard/getUserRanking` | `leaderboardGetUserRanking` | `subActivityId` | [KakaMemberCenter:1930](../ios/Kaka/KakaMemberCenter.swift#L1930) |
| 礼物架周星 | POST | `/_v2/weeklyStar/giftRack` | `weeklyStarGiftRack` | 无 | [KakaMemberCenter:530](../ios/Kaka/KakaMemberCenter.swift#L530) |
| Party 用户资料 | POST | `/_v2/party/user/get` | `partyUserGet` | `userId*` | [KakaMemberCenter:562](../ios/Kaka/KakaMemberCenter.swift#L562)、[KakaRoomActivity:851](../ios/Kaka/KakaRoomActivity.swift#L851) |
| 用户主页权益列表 | POST | `/_v2/party/user/privilegeList` | `partyUserPrivilegeList` | `targetUserId*`、`type*` | [KakaRoomActivity:858](../ios/Kaka/KakaRoomActivity.swift#L858) |
| 用户主页座驾卡片 | POST | `/_v2/party/user/vehicleCard` | `partyUserVehicleCard` | `targetUserId*` | [KakaRoomActivity:853](../ios/Kaka/KakaRoomActivity.swift#L853) |
| 宝石流水记录 | POST | `/_v2/gem/exchange/record` | `gemExchangeRecord` | `pageIndex`、`pageSize`、`offset` | [KakaMemberCenter:574](../ios/Kaka/KakaMemberCenter.swift#L574) |
| Party 礼物架 | POST | `/_v2/party/gift/getPartyRoomGift` | `partyGiftGetPartyRoomGift` | `showType`、`apiVersion`、`roomId`、`showMysteryBox` | [KakaLiveGifts:480](../ios/Kaka/KakaLiveGifts.swift#L480) |
| Party 快捷送礼礼物 | POST | `/_v2/party/gift/quickGiftList` | `partyGiftQuickGiftList` | `roomId` | [KakaRoomActivity:512](../ios/Kaka/KakaRoomActivity.swift#L512) |
| Party 活动创建页配置 | POST | `/_v2/party/event/createConfig` | `partyEventCreateConfig` | 无 | [KakaMemberCenter:2169](../ios/Kaka/KakaMemberCenter.swift#L2169) |
| Party 活动详情 | POST | `/_v2/party/event/detail` | `partyEventDetail` | `eventId*` | [KakaMemberCenter:1968](../ios/Kaka/KakaMemberCenter.swift#L1968) |
| Party 活动 Event Center 列表 | POST | `/_v2/party/event/list` | `partyEventList` | `page`、`size` | [KakaMemberCenter:541](../ios/Kaka/KakaMemberCenter.swift#L541) |
| Party 活动 I Created 列表 | POST | `/_v2/party/event/my/created` | `partyEventMyCreated` | `page`、`size` | [KakaMemberCenter:540](../ios/Kaka/KakaMemberCenter.swift#L540) |
| Party 活动 I Subscribed 列表 | POST | `/_v2/party/event/my/subscribed` | `partyEventMySubscribed` | `page`、`size` | [KakaMemberCenter:539](../ios/Kaka/KakaMemberCenter.swift#L539) |
| 主页座驾墙 | POST | `/_v2/vehicle/wall` | `vehicleWall` | `userId*` | [KakaMemberCenter:565](../ios/Kaka/KakaMemberCenter.swift#L565) |
| 座驾墙未读红点 | POST | `/_v2/vehicle/unread` | `vehicleUnread` | 无 | [KakaMemberCenter:667](../ios/Kaka/KakaMemberCenter.swift#L667) |
| 我的 Club 申请 | POST | `/_v2/club/myApplications` | `clubMyApplications` | 无 | [KakaMemberCenter:556](../ios/Kaka/KakaMemberCenter.swift#L556) |
| Club 任务面板 | POST | `/_v2/club/task/panel` | `clubTaskPanel` | `clubId`、`imTeamId` | [KakaMemberCenter:1949](../ios/Kaka/KakaMemberCenter.swift#L1949) |
| Club 卡片 | POST | `/_v2/club/card` | `clubCard` | `clubId`、`imTeamId`、`ownerUserId` | [KakaMemberCenter:1948](../ios/Kaka/KakaMemberCenter.swift#L1948) |
| Club 成员列表 | POST | `/_v2/club/members` | `clubMembers` | `clubId`、`imTeamId`、`page`、`size` | [KakaMemberCenter:1953](../ios/Kaka/KakaMemberCenter.swift#L1953) |
| Club 成员资料卡 | POST | `/_v2/club/memberCard` | `clubMemberCard` | `userId`、`yxAccid`、`clubId`、`imTeamId` | [KakaMemberCenter:1683](../ios/Kaka/KakaMemberCenter.swift#L1683) |
| 「我的背包」已读 | POST | `/_v2/item/markRead` | `itemMarkRead` | 无 | [KakaMemberCenter:852](../ios/Kaka/KakaMemberCenter.swift#L852) |
| 主页座驾墙已读 | POST | `/_v2/vehicle/markRead` | `vehicleMarkRead` | 无 | [KakaMemberCenter:860](../ios/Kaka/KakaMemberCenter.swift#L860) |
| 道具穿戴 / 卸下 | POST | `/_v2/item/ops` | `itemOps` | `type*`、`id*` | [KakaMemberCenter:1171](../ios/Kaka/KakaMemberCenter.swift#L1171) |
| 收藏 / 取消收藏音乐 | POST | `/_v2/party/music/like` | `partyMusicLike` | `songId*`、`type*`、`musicType` | [KakaVoiceRoomMusic:104](../ios/Kaka/KakaVoiceRoomMusic.swift#L104) |
| 删除本地音乐 | POST | `/_v2/party/music/removeLocalMusic` | `partyMusicRemoveLocalMusic` | `musicIdList*` | [KakaVoiceRoomMusic:124](../ios/Kaka/KakaVoiceRoomMusic.swift#L124) |
| 解除踢出拉黑 | POST | `/_v2/party/room/removeKickOutBlacklist` | `partyRoomRemoveKickOutBlacklist` | `roomId*`、`targetUserId*` | [KakaServiceBridge:63](../ios/Kaka/KakaServiceBridge.swift#L63) |
| Party 活动取消预约 | POST | `/_v2/party/event/unsubscribe` | `partyEventUnsubscribe` | `eventId*` | [KakaMemberCenter:1540](../ios/Kaka/KakaMemberCenter.swift#L1540) |
| Party 佩戴 / 取消佩戴勋章 | POST | `/_v2/party/user/wearMedal` | `partyUserWearMedal` | `medalIds`、`wearStatus*` | [KakaMemberCenter:1179](../ios/Kaka/KakaMemberCenter.swift#L1179) |
| 修改 Party 房公告 | POST | `/_v2/party/room/editAnnouncement` | `partyRoomEditAnnouncement` | `roomId*`、`announcement` | [KakaServiceBridge:48](../ios/Kaka/KakaServiceBridge.swift#L48) |
| 设置 Party 房背景图 | POST | `/_v2/party/room/setBgImages` | `partyRoomSetBgImages` | `roomId*`、`bgImgId*` | [KakaServiceBridge:51](../ios/Kaka/KakaServiceBridge.swift#L51) |
| 邀请进 Party 房 | POST | `/_v2/party/room/inviteUserRoom` | `partyRoomInviteUserRoom` | `inviteYxAccIds*`、`roomId*` | [KakaServiceBridge:75](../ios/Kaka/KakaServiceBridge.swift#L75) |
| Party 房进场特效 | POST | `/_v2/party/room/openEffect` | `partyRoomOpenEffect` | `type`、`roomId*` | [KakaNativeRooms:2665](../ios/Kaka/KakaNativeRooms.swift#L2665) |
| 同款坐骑快捷推送配置 | POST | `/_v2/mount/quick/config` | `mountQuickConfig` | `yxRoomId` | [KakaMemberCenter:668](../ios/Kaka/KakaMemberCenter.swift#L668) |
| 撤回 Party 房公屏消息 | POST | `/_v2/party/msg/delete` | `partyMsgDelete` | `roomId*`、`msgIdServer*`、`msgTimetag*`、`fromAccid*` | [KakaNativeRooms:5907](../ios/Kaka/KakaNativeRooms.swift#L5907) |
| Party 活动分享 | POST | `/_v2/party/event/share` | `partyEventShare` | `eventId*`、`inviteYxAccIds*` | [KakaMemberCenter:2267](../ios/Kaka/KakaMemberCenter.swift#L2267) |
| Party 活动创建 | POST | `/_v2/party/event/create` | `partyEventCreate` | `partyRoomId*`、`title*`、`description`、`coverUrl*`、`startTimeMs*`、`endTimeMs*` | [KakaMemberCenter:2193](../ios/Kaka/KakaMemberCenter.swift#L2193) |
| Party 活动编辑 | POST | `/_v2/party/event/edit` | `partyEventEdit` | `eventId*`、`title`、`description`、`coverUrl`、`startTimeMs`、`endTimeMs` | [KakaMemberCenter:2198](../ios/Kaka/KakaMemberCenter.swift#L2198) |
| Party 活动取消 | POST | `/_v2/party/event/cancel` | `partyEventCancel` | `eventId*` | [KakaMemberCenter:1534](../ios/Kaka/KakaMemberCenter.swift#L1534) |
| Party 活动预约 | POST | `/_v2/party/event/subscribe` | `partyEventSubscribe` | `eventId*` | [KakaMemberCenter:1541](../ios/Kaka/KakaMemberCenter.swift#L1541) |
| Club 申请加入 | POST | `/_v2/club/apply` | `clubApply` | `clubId*` | [KakaMemberCenter:1649](../ios/Kaka/KakaMemberCenter.swift#L1649) |
| Club 申请退出 | POST | `/_v2/club/exit/request` | `clubExitRequest` | `clubId*` | [KakaMemberCenter:1653](../ios/Kaka/KakaMemberCenter.swift#L1653) |
| 创建 Party 房 | POST | `/_v2/party/room/create` | `partyRoomCreate` | `roomName*`、`roomAvatar`、`greetingMessage*`、`roomLanguage*`、`roomTempId`、`roomType`、`bgImgId` | [KakaServiceBridge:43](../ios/Kaka/KakaServiceBridge.swift#L43) |
| 修改 Party 房资料 | POST | `/_v2/party/room/updateRoom` | `partyRoomUpdateRoom` | `roomId*`、`roomName`、`greetingMessage`、`roomLanguage`、`roomAvatar`、`roomType` | [KakaServiceBridge:40](../ios/Kaka/KakaServiceBridge.swift#L40) |
| Party 房锁房 / 解锁 | POST | `/_v2/party/room/lockRoom` | `partyRoomLockRoom` | `roomId*`、`lockRoomFlag*`、`password` | [KakaServiceBridge:49](../ios/Kaka/KakaServiceBridge.swift#L49) |
| 播放 / 暂停音乐 | POST | `/_v2/party/music/play` | `partyMusicPlay` | `songId`、`roomId*`、`musicType`、`playMode`、`volume`、`actionType*` | [KakaVoiceRoomMusic:110](../ios/Kaka/KakaVoiceRoomMusic.swift#L110) |
| 修改音乐播放设置 | POST | `/_v2/party/music/update` | `partyMusicUpdate` | `roomId*`、`songId`、`volume`、`playMode`、`playStatus` | [KakaVoiceRoomMusic:121](../ios/Kaka/KakaVoiceRoomMusic.swift#L121) |
| 开启 / 关闭音乐 | POST | `/_v2/party/music/enableMusic` | `partyMusicEnableMusic` | `roomId*`、`isEnable*`、`yxRoomId*` | [KakaVoiceRoomMusic:101](../ios/Kaka/KakaVoiceRoomMusic.swift#L101) |
| 修改 Party 申请上麦开关 | POST | `/_v2/party/room/updateOnSeatEnable` | `partyRoomUpdateOnSeatEnable` | `roomId*`、`enable*` | [KakaServiceBridge:50](../ios/Kaka/KakaServiceBridge.swift#L50) |
| 关闭 Party 接待位 | POST | `/_v2/party/seat/closeHostSeat` | `partySeatCloseHostSeat` | `roomId*`、`yxRoomId*`、`seatIndex`、`roomTempId` | [KakaServiceBridge:68](../ios/Kaka/KakaServiceBridge.swift#L68) |
| 放弃 Party 排麦申请 | POST | `/_v2/party/seat/giveUpQueueSeat` | `partySeatGiveUpQueueSeat` | `roomId*`、`yxRoomId*` | [KakaRealtimeMedia:641](../ios/Kaka/KakaRealtimeMedia.swift#L641) |
| 锁定或解锁 Party 麦位 | POST | `/_v2/party/seat/lockSeat` | `partySeatLockSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`operatorType*`、`roomTempId` | [KakaServiceBridge:70](../ios/Kaka/KakaServiceBridge.swift#L70) |
| 拒绝 Party 排麦申请 | POST | `/_v2/party/seat/refuseQueueSeat` | `partySeatRefuseQueueSeat` | `roomId*`、`targetUserId*`、`yxRoomId*` | [KakaServiceBridge:55](../ios/Kaka/KakaServiceBridge.swift#L55) |
| 同意 Party 上麦申请 | POST | `/_v2/party/seat/agreeSeat` | `partySeatAgreeSeat` | `roomId*`、`seatIndex*`、`targetUserId*`、`operatorType*`、`yxRoomId*`、`roomTempId` | [KakaServiceBridge:53](../ios/Kaka/KakaServiceBridge.swift#L53) |
| Party 下麦 | POST | `/_v2/party/seat/downSeat` | `partySeatDownSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`isSelf`、`roomTempId`、`isAdmin` | [KakaRealtimeMedia:648](../ios/Kaka/KakaRealtimeMedia.swift#L648) |
| Party 抱上麦或抱下麦 | POST | `/_v2/party/seat/holdSeat` | `partySeatHoldSeat` | `roomId*`、`seatIndex*`、`targetUserId*`、`operatorType*`、`yxRoomId*`、`roomTempId` | [KakaServiceBridge:72](../ios/Kaka/KakaServiceBridge.swift#L72) |
| 申请 Party 上麦 | POST | `/_v2/party/seat/onSeat` | `partySeatOnSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`isSelf`、`roomTempId`、`isAdmin` | [KakaRealtimeMedia:612](../ios/Kaka/KakaRealtimeMedia.swift#L612) |
| 禁用或解禁 Party 麦克风 | POST | `/_v2/party/seat/prohibitSeat` | `partySeatProhibitSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`operatorType*`、`roomTempId` | [KakaServiceBridge:64](../ios/Kaka/KakaServiceBridge.swift#L64) |
| 更新 Party 麦位媒体开关 | POST | `/_v2/party/seat/updateMedia` | `partySeatUpdateMedia` | `roomId*`、`seatIndex*`、`type*`、`enable*`、`yxRoomId*` | [KakaRealtimeMedia:663](../ios/Kaka/KakaRealtimeMedia.swift#L663) |
| 进入 Party 房间 | POST | `/_v2/party/room/enter` | `partyRoomEnter` | `roomId*`、`password`、`roomTempId`、`isAnchor` | [KakaAccountStore:215](../ios/Kaka/KakaAccountStore.swift#L215)、[KakaRealtimeMedia:796](../ios/Kaka/KakaRealtimeMedia.swift#L796) |
| 退出 Party 房间 | POST | `/_v2/party/room/exitRoom` | `partyRoomExitRoom` | `roomId*`、`seatIndex*`、`yxRoomId*` | [KakaRealtimeMedia:827](../ios/Kaka/KakaRealtimeMedia.swift#L827) |
| 将用户踢出 Party 房间 | POST | `/_v2/party/room/kickOutRoom` | `partyRoomKickOutRoom` | `roomId*`、`seatIndex*`、`targetUserId*`、`yxRoomId*`、`banType` | [KakaServiceBridge:61](../ios/Kaka/KakaServiceBridge.swift#L61) |
| 设置或撤销 Party 房管 | POST | `/_v2/party/room/setAdmin` | `partyRoomSetAdmin` | `roomId*`、`userId*`、`operationType*` | [KakaServiceBridge:59](../ios/Kaka/KakaServiceBridge.swift#L59) |
| 切换麦位 | POST | `/_v2/party/seat/exchangeSeat` | `partySeatExchangeSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`operatorType*`、`seatType*`、`roomTempId*` | [KakaRealtimeMedia:626](../ios/Kaka/KakaRealtimeMedia.swift#L626) |
| 邀请用户上麦 | POST | `/_v2/party/seat/inviteOnSeat` | `partySeatInviteOnSeat` | `roomId*`、`seatIndex*`、`targetUserId*`、`operatorType*`、`yxRoomId*`、`roomTempId*` | [KakaVoiceRoomModeration:578](../ios/Kaka/KakaVoiceRoomModeration.swift#L578) |
| 响应视频位邀请 | POST | `/_v2/party/seat/respondInvite` | `partySeatRespondInvite` | `roomId*`、`yxRoomId*`、`seatIndex*`、`inviteId*`、`action*`、`roomTempId` | [KakaNativeRooms:4320](../ios/Kaka/KakaNativeRooms.swift#L4320) |
| 设置接待位 | POST | `/_v2/party/seat/setHostSeat` | `partySeatSetHostSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`roomTempId` | [KakaServiceBridge:66](../ios/Kaka/KakaServiceBridge.swift#L66) |
| 切换房间模板 | POST | `/_v2/party/seat/switchRoomTemp` | `partySeatSwitchRoomTemp` | `roomId*`、`yxRoomId*`、`roomTempId*`、`oldTempId` | [KakaRealtimeMedia:314](../ios/Kaka/KakaRealtimeMedia.swift#L314) |
| 宝石兑换钻石 | POST | `/_v2/gem/exchangeDiamond` | `gemExchangeDiamond` | `gemNum*` | [KakaMemberCenter:784](../ios/Kaka/KakaMemberCenter.swift#L784) |
| 购买商城道具 | POST | `/_v2/itemShop/purchase` | `itemShopPurchase` | `shopConfigId*`、`skuId*`、`quantity*` | [KakaMemberCenter:1895](../ios/Kaka/KakaMemberCenter.swift#L1895) |
| 发送付费弹幕 | POST | `/_v2/party/bullet/send` | `partyBulletSend` | `roomId*`、`content*`、`bulletScope*`、`originBillId`、`yxRoomId*`、`hostUserId*` | [KakaRoomActivity:721](../ios/Kaka/KakaRoomActivity.swift#L721) |
| Party背包送礼 | POST | `/_v2/party/gift/sendGiftFromBackpack` | `partyGiftSendGiftFromBackpack` | `giftId*`、`num*`、`yxAccidList*`、`roomId*` | [KakaRoomActivity:946](../ios/Kaka/KakaRoomActivity.swift#L946) |
| Party付费及幸运送礼 | POST | `/_v2/party/gift/sendGift` | `partyGiftSendGift` | `yxAccidList*`、`giftId*`、`num*`、`scene`、`roomId*`、`hitTargetUserId`、`hitTargetYxAccid` | [KakaLiveGifts:526](../ios/Kaka/KakaLiveGifts.swift#L526) |
| 派对 PK 模板列表 | POST | `/_v2/party/battle/templates` | `partyBattleTemplates` | 无 | [KakaRoomActivity:528](../ios/Kaka/KakaRoomActivity.swift#L528) |
| 派对 PK 结算详情 | POST | `/_v2/party/battle/settlement` | `partyBattleSettlement` | `pkId*` | [KakaRoomActivity:542](../ios/Kaka/KakaRoomActivity.swift#L542) |
| 派对 PK 上麦申请列表 | POST | `/_v2/party/battle/applications` | `partyBattleApplications` | `roomId*` | [KakaRoomActivity:557](../ios/Kaka/KakaRoomActivity.swift#L557) |
| 派对 PK 状态 | POST | `/_v2/party/battle/state` | `partyBattleState` | `roomId*` | [KakaRoomActivity:521](../ios/Kaka/KakaRoomActivity.swift#L521) |
| 发起派对 PK | POST | `/_v2/party/battle/start` | `partyBattleStart` | `roomId*`、`templateId*`、`durationSec*`、`hostInitialTeam` | [KakaRoomActivity:757](../ios/Kaka/KakaRoomActivity.swift#L757) |
| 立即开始派对 PK | POST | `/_v2/party/battle/startNow` | `partyBattleStartNow` | `pkId*` | [KakaRoomActivity:763](../ios/Kaka/KakaRoomActivity.swift#L763) |
| 强制结束派对 PK | POST | `/_v2/party/battle/forceEnd` | `partyBattleForceEnd` | `pkId*` | [KakaRoomActivity:787](../ios/Kaka/KakaRoomActivity.swift#L787) |
| 审核派对 PK 上麦申请 | POST | `/_v2/party/battle/approveApply` | `partyBattleApproveApply` | `pkId*`、`applyId*`、`approve*` | [KakaRoomActivity:778](../ios/Kaka/KakaRoomActivity.swift#L778) |
| 充值钻石套餐列表 | POST | `/_v2/pay/rechargeList` | `payRechargeList` | 无 | [KakaCommerce:275](../ios/Kaka/KakaCommerce.swift#L275) |
| 创建充值订单 | POST | `/_v2/pay/createOrder` | `payCreateOrder` | `vipFlag*`、`skuInfoId*`、`productId*`、`paymentMethodType*`、`showType` | [KakaCommerce:472](../ios/Kaka/KakaCommerce.swift#L472) |
| 订单状态(轮询) | POST | `/_v2/pay/orderStatus` | `payOrderStatus` | `orderCode*` | [KakaCommerce:608](../ios/Kaka/KakaCommerce.swift#L608) |
| iOS 内购验单 | POST | `/_v2/pay/verifyIosPurchase` | `payVerifyIosPurchase` | `transactionId*`、`payload*`、`callbackResult*` | [KakaCommerce:576](../ios/Kaka/KakaCommerce.swift#L576) |
| 引导用常用充值档 | POST | `/_v2/pay/commonRecharge` | `payCommonRecharge` | 无 | [KakaCommerce:296](../ios/Kaka/KakaCommerce.swift#L296) |
| 根据目标等级获取充值挡位 | POST | `/_v2/pay/partyRoomRecharge` | `payPartyRoomRecharge` | `roomTempLevel` | [KakaCommerce:327](../ios/Kaka/KakaCommerce.swift#L327) |
| 查询充值返奖记录 | POST | `/_v2/rechargeIncentive/info` | `rechargeIncentiveInfo` | 无 | [KakaMemberCenter:575](../ios/Kaka/KakaMemberCenter.swift#L575) |
| 领取一笔充值返奖 | POST | `/_v2/rechargeIncentive/claim` | `rechargeIncentiveClaim` | `recordId*` | [KakaMemberCenter:1212](../ios/Kaka/KakaMemberCenter.swift#L1212) |
| 获取金库入口状态 | POST | `/_v2/rebate/hasUnclaimed` | `rebateHasUnclaimed` | 无 | [KakaMemberCenter:661](../ios/Kaka/KakaMemberCenter.swift#L661) |
| 获取金库投资计划 | POST | `/_v2/rebate/investPlans` | `rebateInvestPlans` | `searchValue` | [KakaCommerce:404](../ios/Kaka/KakaCommerce.swift#L404)、[KakaMemberCenter:580](../ios/Kaka/KakaMemberCenter.swift#L580) |
| 一键领取今日金库返利 | POST | `/_v2/rebate/claim` | `rebateClaim` | 无 | [KakaMemberCenter:807](../ios/Kaka/KakaMemberCenter.swift#L807) |
| 获取金库历史计划 | POST | `/_v2/rebate/rebateHistory` | `rebateRebateHistory` | 无 | [KakaMemberCenter:579](../ios/Kaka/KakaMemberCenter.swift#L579) |
| 获取今日金库返利详情 | POST | `/_v2/rebate/today` | `rebateToday` | 无 | [KakaMemberCenter:581](../ios/Kaka/KakaMemberCenter.swift#L581) |
| 获取进行中的金库计划 | POST | `/_v2/rebate/plans` | `rebatePlans` | 无 | [KakaMemberCenter:578](../ios/Kaka/KakaMemberCenter.swift#L578) |
| 获取金库领取流水 | POST | `/_v2/rebate/history` | `rebateHistory` | `page`、`size` | [KakaMemberCenter:577](../ios/Kaka/KakaMemberCenter.swift#L577) |
| 房间火箭当前状态 | POST | `/_v2/rocket/state` | `rocketState` | `roomId*`、`roomType` | [KakaRoomActivity:799](../ios/Kaka/KakaRoomActivity.swift#L799) |
| 火箭礼物面板 | POST | `/_v2/rocket/giftPanel` | `rocketGiftPanel` | `roomType`、`roomId` | [KakaRoomActivity:805](../ios/Kaka/KakaRoomActivity.swift#L805) |
| 火箭可领奖列表 | POST | `/_v2/rocket/claim/list` | `rocketClaimList` | `roomId*`、`roomType` | [KakaRoomActivity:810](../ios/Kaka/KakaRoomActivity.swift#L810) |
| 火箭瓜分资格 | POST | `/_v2/rocket/claim/eligibility` | `rocketClaimEligibility` | `roomId*`、`periodNo`、`roomType` | [KakaRoomActivity:815](../ios/Kaka/KakaRoomActivity.swift#L815) |
| 火箭开奖宝箱领奖 | POST | `/_v2/rocket/claim` | `rocketClaim` | `claimId*` | [KakaRoomActivity:907](../ios/Kaka/KakaRoomActivity.swift#L907) |
| 任务奖励跑马灯 | POST | `/_v2/task/marquee` | `taskMarquee` | 无 | [KakaMemberCenter:567](../ios/Kaka/KakaMemberCenter.swift#L567) |
| 上报 Live 公屏任务 | POST | `/_v2/task/reportPublicChat` | `taskReportPublicChat` | `content*` | [KakaRoomChat:1360](../ios/Kaka/KakaRoomChat.swift#L1360) |
| 上报 Party 公屏任务 | POST | `/_v2/task/reportPartyPublicChat` | `taskReportPartyPublicChat` | `content*` | [KakaRoomChat:1359](../ios/Kaka/KakaRoomChat.swift#L1359) |
| 选择任务跳转直播间 | POST | `/_v2/task/supportPoolLiveRoom` | `taskSupportPoolLiveRoom` | 无 | [KakaNativeRooms:1729](../ios/Kaka/KakaNativeRooms.swift#L1729) |
| 选择福利任务 Party 房 | POST | `/_v2/task/partyRoom` | `taskPartyRoom` | 无 | [KakaNativeRooms:1724](../ios/Kaka/KakaNativeRooms.swift#L1724) |
| 查询任务引导弹窗配置 | POST | `/_v2/popup/mergeAllPopupV2` | `popupMergeAllPopupV2` | 无 | [KakaMemberCenter:533](../ios/Kaka/KakaMemberCenter.swift#L533) |
| 获取我的资料 | POST | `/_v2/user/info` | `userInfo` | 无 | [AppDelegate:252](../ios/Kaka/AppDelegate.swift#L252)、[KakaAccountStore:390](../ios/Kaka/KakaAccountStore.swift#L390)、[KakaCommerce:220](../ios/Kaka/KakaCommerce.swift#L220)、[KakaLiveGifts:182](../ios/Kaka/KakaLiveGifts.swift#L182)、[KakaMemberCenter:199](../ios/Kaka/KakaMemberCenter.swift#L199)、[KakaServiceBridge:81](../ios/Kaka/KakaServiceBridge.swift#L81) |
| 更新我的资料 | POST | `/_v2/user/update` | `userUpdate` | `countryId`、`nickname`、`signature`、`gender`、`birthday`、`icon` | [KakaAvatarUpload:54](../ios/Kaka/KakaAvatarUpload.swift#L54)、[KakaServiceBridge:82](../ios/Kaka/KakaServiceBridge.swift#L82) |
| OSS 直传签名(头像/图片) | POST | `/_v2/user/ossParam` | `userOssParam` | 无 | [KakaAccountStore:295](../ios/Kaka/KakaAccountStore.swift#L295) |
| 关系列表(关注/粉丝/朋友) | POST | `/_v2/user/relations` | `userRelations` | `currentPage`、`pageSize`、`type*` | [KakaMemberCenter:550](../ios/Kaka/KakaMemberCenter.swift#L550)、[KakaNativeStore:493](../ios/Kaka/KakaNativeStore.swift#L493)、[KakaServiceBridge:76](../ios/Kaka/KakaServiceBridge.swift#L76) |
| 关注/取消关注/拉黑 | POST | `/_v2/user/followUser` | `userFollowUser` | `followUserId*`、`followType*` | [KakaServiceBridge:80](../ios/Kaka/KakaServiceBridge.swift#L80) |
| 关注中在线主播(消息页直播栏) | POST | `/_v2/user/follow/anchors-online` | `userFollowAnchorsOnline` | 无 | [KakaInbox:410](../ios/Kaka/KakaInbox.swift#L410)、[KakaMemberCenter:545](../ios/Kaka/KakaMemberCenter.swift#L545) |
| 客服账号列表 | POST | `/_v2/user/customer-service` | `userCustomerService` | 无 | [KakaRoomChat:1193](../ios/Kaka/KakaRoomChat.swift#L1193) |
| 客服常见问题 | POST | `/_v2/user/customer/problems` | `userCustomerProblems` | 无 | [KakaServiceBridge:83](../ios/Kaka/KakaServiceBridge.swift#L83) |
| 等级详情(成长值+阶梯) | POST | `/_v2/user/levelInfo` | `userLevelInfo` | 无 | [KakaCommerce:238](../ios/Kaka/KakaCommerce.swift#L238) |
| 用户/主播个人名片 | POST | `/_v2/user/personalCard` | `userPersonalCard` | `userId*` | [KakaRoomActivity:866](../ios/Kaka/KakaRoomActivity.swift#L866)、[KakaRoomChat:1166](../ios/Kaka/KakaRoomChat.swift#L1166)、[KakaServiceBridge:77](../ios/Kaka/KakaServiceBridge.swift#L77) |
| 获取用户任务列表 | POST | `/_v2/task/list` | `taskList` | 无 | [KakaMemberCenter:568](../ios/Kaka/KakaMemberCenter.swift#L568) |
| 领取用户任务奖励 | POST | `/_v2/task/claim` | `taskClaim` | `taskCode*` | [KakaMemberCenter:1185](../ios/Kaka/KakaMemberCenter.swift#L1185) |
| 获取关注中直播主播 | POST | `/_v2/user/follow/anchors-live` | `userFollowAnchorsLive` | `currentPage`、`pageSize` | [KakaNativeRooms:1784](../ios/Kaka/KakaNativeRooms.swift#L1784) |
| 拉黑用户 | POST | `/_v2/user/block/add` | `userBlockAdd` | `userId`、`yxAccid`、`type` | [KakaRoomChat:1929](../ios/Kaka/KakaRoomChat.swift#L1929) |
| 解除拉黑 | POST | `/_v2/user/block/remove` | `userBlockRemove` | `userId`、`yxAccid`、`type` | [KakaRoomChat:1930](../ios/Kaka/KakaRoomChat.swift#L1930) |
| 我拉黑的用户列表 | POST | `/_v2/user/block/list` | `userBlockList` | `currentPage`、`pageSize` | [KakaMemberCenter:557](../ios/Kaka/KakaMemberCenter.swift#L557) |
| 我拉黑的用户ID集合 | POST | `/_v2/user/block/ids` | `userBlockIds` | 无 | [KakaNativeRooms:4973](../ios/Kaka/KakaNativeRooms.swift#L4973)、[KakaNativeStore:368](../ios/Kaka/KakaNativeStore.swift#L368) |
| 对方是否拉黑我(不区分type) | POST | `/_v2/user/block/status` | `userBlockStatus` | `userId`、`yxAccid` | [KakaRoomChat:1020](../ios/Kaka/KakaRoomChat.swift#L1020) |
| 是否被指定主播正式拉黑 | POST | `/_v2/user/block/anchor-check` | `userBlockAnchorCheck` | `userId`、`yxAccid` | [KakaRoomChat:1004](../ios/Kaka/KakaRoomChat.swift#L1004) |
| 我是否拉黑了对方 | POST | `/_v2/user/block/self-check` | `userBlockSelfCheck` | `userId`、`yxAccid` | [KakaRoomChat:1005](../ios/Kaka/KakaRoomChat.swift#L1005) |
| 用户主页详情 | POST | `/_v2/user/profile` | `userProfile` | `userId*` | [KakaMemberCenter:1821](../ios/Kaka/KakaMemberCenter.swift#L1821) |
| 个人主页礼物墙(按Tab) | POST | `/_v2/user/giftWall` | `userGiftWall` | `userId*`、`tab*` | [KakaMemberCenter:559](../ios/Kaka/KakaMemberCenter.swift#L559) |
| 精品包用户主动联系上报 | POST | `/_v2/user/reportContact` | `userReportContact` | `anchorId*`、`messageId*` | [KakaRoomChat:1142](../ios/Kaka/KakaRoomChat.swift#L1142) |
| 勋章穿戴摘要 | POST | `/_v2/user/medal/summary` | `userMedalSummary` | `userId` | [KakaMemberCenter:563](../ios/Kaka/KakaMemberCenter.swift#L563) |
| 勋章墙列表 | POST | `/_v2/user/medal/wall` | `userMedalWall` | `userId` | [KakaMemberCenter:561](../ios/Kaka/KakaMemberCenter.swift#L561) |
| 勋章系列详情 | POST | `/_v2/user/medal/detail` | `userMedalDetail` | `userId`、`seriesId*` | [KakaMemberCenter:1975](../ios/Kaka/KakaMemberCenter.swift#L1975) |
| 本人勋章任务进度 | POST | `/_v2/user/medal/progress` | `userMedalProgress` | `seriesId*` | [KakaMemberCenter:1976](../ios/Kaka/KakaMemberCenter.swift#L1976) |
| 佩戴勋章 | POST | `/_v2/user/medal/wear/equip` | `userMedalWearEquip` | `userMedalId*`、`slotNo*` | [KakaMemberCenter:1594](../ios/Kaka/KakaMemberCenter.swift#L1594) |
| 卸下勋章 | POST | `/_v2/user/medal/wear/unequip` | `userMedalWearUnequip` | `slotNo*` | [KakaMemberCenter:1582](../ios/Kaka/KakaMemberCenter.swift#L1582) |
| 替换佩戴勋章 | POST | `/_v2/user/medal/wear/replace` | `userMedalWearReplace` | `userMedalId*`、`slotNo*` | [KakaMemberCenter:1590](../ios/Kaka/KakaMemberCenter.swift#L1590) |
| 交换佩戴勋章位置 | POST | `/_v2/user/medal/wear/swap` | `userMedalWearSwap` | `userMedalId*`、`slotNo*` | [KakaMemberCenter:1586](../ios/Kaka/KakaMemberCenter.swift#L1586) |
| 邀请活动展示配置 | POST | `/_v2/invite/fission/displayConfig` | `inviteFissionDisplayConfig` | 无 | [KakaMemberCenter:633](../ios/Kaka/KakaMemberCenter.swift#L633) |
| 本人邀请码和分享内容 | POST | `/_v2/invite/fission/myCode` | `inviteFissionMyCode` | 无 | [KakaMemberCenter:555](../ios/Kaka/KakaMemberCenter.swift#L555) |
| 我的邀请奖励和近七天记录 | POST | `/_v2/invite/fission/myInvitees` | `inviteFissionMyInvitees` | 无 | [KakaMemberCenter:552](../ios/Kaka/KakaMemberCenter.swift#L552) |
| 邀请奖励滚动播报 | POST | `/_v2/invite/fission/marquee` | `inviteFissionMarquee` | 无 | [KakaMemberCenter:554](../ios/Kaka/KakaMemberCenter.swift#L554) |
| 累计邀请奖励排行榜 | POST | `/_v2/invite/fission/leaderboard` | `inviteFissionLeaderboard` | 无 | [KakaMemberCenter:553](../ios/Kaka/KakaMemberCenter.swift#L553) |
| 邀请码绑定预探测 | POST | `/_v2/invite/fission/bindInfo` | `inviteFissionBindInfo` | 无 | [KakaMemberCenter:632](../ios/Kaka/KakaMemberCenter.swift#L632) |
| 填写邀请码绑定邀请人 | POST | `/_v2/invite/fission/bind` | `inviteFissionBind` | `inviteCode*` | [KakaMemberCenter:772](../ios/Kaka/KakaMemberCenter.swift#L772) |
| 用户等级权益详情 | POST | `/_v2/user/level/detail` | `userLevelDetail` | 无 | [KakaMemberCenter:569](../ios/Kaka/KakaMemberCenter.swift#L569) |
| 领取用户等级权益 | POST | `/_v2/user/level/benefit/claim` | `userLevelBenefitClaim` | `userLevel*`、`benefitType*`、`propId*` | [KakaMemberCenter:1208](../ios/Kaka/KakaMemberCenter.swift#L1208) |
| 发送账号绑定验证码 | POST | `/_v2/user/account/info/send` | `userAccountInfoSend` | `accountName*`、`accountType*`、`areaCode` | [KakaNativeStudio:2808](../ios/Kaka/KakaNativeStudio.swift#L2808) |
| 提交账号绑定 | POST | `/_v2/user/account/info/bind` | `userAccountInfoBind` | `accountName*`、`accountType*`、`areaCode`、`code*` | [KakaNativeStudio:2805](../ios/Kaka/KakaNativeStudio.swift#L2805) |
| VIP 特权 + 当前状态 | POST | `/_v2/vip/info` | `vipInfo` | 无 | [KakaMemberCenter:572](../ios/Kaka/KakaMemberCenter.swift#L572) |
| 获取VIP支付模板 | POST | `/_v2/vip/packages` | `vipPackages` | 无 | [KakaCommerce:401](../ios/Kaka/KakaCommerce.swift#L401)、[KakaMemberCenter:571](../ios/Kaka/KakaMemberCenter.swift#L571) |
| 查询钻石消费明细 | POST | `/_v2/wallet/diamond/flow/list` | `walletDiamondFlowList` | `pageNum*`、`pageSize*` | [KakaMemberCenter:573](../ios/Kaka/KakaMemberCenter.swift#L573) |

## 正式文档未提供的旧版声明

- `/_v2/home/tags` 首页标签配置
- `/_v2/customer-service/channel` 获取或创建专属客服群
- `/_v2/customer-service/tickets/pending-rating` 查询最新待评分客服工单
- `/_v2/customer-service/tickets/rating` 查询指定客服工单评分
- `/_v2/customer-service/tickets/rating/submit` 提交客服工单评分
- `/_v2/moments/queryList` 分页查询朋友圈列表
- `/_v2/moments/detail` 查询朋友圈单帖详情
- `/_v2/moments/delete` 删除本人发布的朋友圈
- `/_v2/party/program/list` 查询 Party 房节目单
- `/_v2/party/program/performers` 查询节目候选表演者
- `/_v2/party/program/create` 创建 Party 房节目
- `/_v2/party/program/update` 编辑 Party 房节目
- `/_v2/party/program/delete` 删除 Party 房节目
- `/_v2/party/program/setEnabled` 启用或停用 Party 房节目单
- `/_v2/party/program/want` 记录节目想看
- `/_v2/party/program/read` 标记 Party 房节目单已读
- `/_v2/party/program/sponsorStatus` 查询节目赞助订单状态
- `/_v2/firstPack/getEntryInfo` 查询首充礼包入口及档位
- `/_v2/firstPack/claim` 领取首充礼包分日奖励
