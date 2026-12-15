# Kaka V2 请求索引

由 `tools/import_kaka_api.py` 读取 HTML 导出生成。星号表示必填。每行对应一个 Swift 请求构造方法，页面接入进度另见 [后端能力核对](BACKEND_COVERAGE.md)。测试路径仅编入 Debug。

最后一列按业务 Swift 源文件中的路径、方法名和 Party 分段路径静态索引，含后台流程。文件名不代表已实测或一定有独立页面。仅客户端表示已生成可调用的方法，未找到使用它的业务源码。

| 接口 | 方法 | 原始路径 | Swift | 请求字段 | 引用位置 |
| --- | --- | --- | --- | --- | --- |
| 主播详情 | POST | `/_v2/anchor/detail` | `anchorDetail` | `userId`、`yxAccid` | KakaRoomChat、KakaServiceBridge |
| 批量查询主播云信状态(by yxAccid) | POST | `/_v2/anchor/batchQueryYxStat` | `anchorBatchQueryYxStat` | `yxAccIds` | KakaMemberCenter |
| 批量查询主播云信状态(by userId) | POST | `/_v2/anchor/batchQueryYxStatByUid` | `anchorBatchQueryYxStatByUid` | `userIds` | KakaServiceBridge |
| 设备登录 | POST | `/_v2/auth/device/login` | `authDeviceLogin` | `deviceNo*`、`adId`、`adjustInviteCode` | KakaRemoteClient |
| 刷新访问令牌 | POST | `/_v2/auth/token/refresh` | `authTokenRefresh` | `refreshToken*` | KakaAccountStore、KakaRemoteClient |
| 退出登录 | POST | `/_v2/auth/logout` | `authLogout` | 无 | KakaAccountStore |
| 苹果登录(Sign in with Apple) | POST | `/_v2/auth/apple/login` | `authAppleLogin` | `identityToken*`、`rawNonce*`、`appleUserId`、`nickname`、`adId`、`adjustInviteCode` | KakaRemoteClient |
| 邮箱登录(邮箱+密码,注册登录合流) | POST | `/_v2/auth/email/login` | `authEmailLogin` | `email*`、`password*`、`adId`、`adjustInviteCode` | KakaRemoteClient |
| 注销当前账号 | POST | `/_v2/auth/account/delete` | `authAccountDelete` | 无 | KakaAccountStore |
| 发起 1v1 通话 | POST | `/_v2/call/create` | `callCreate` | `calleeYxAccid*`、`callType`、`webSource` | KakaLivePrivateCall |
| 结束/挂断 1v1 | POST | `/_v2/call/over` | `callOver` | `channelId*`、`overReason*` | KakaLivePrivateCall |
| 未接/拒接上报 | POST | `/_v2/call/miss` | `callMiss` | `channelId*`、`missedReason*` | KakaLivePrivateCall |
| 通话首扣(接通) | POST | `/_v2/call/begin` | `callBegin` | `channelId*` | KakaLivePrivateCall |
| 通话计费心跳 | POST | `/_v2/call/deduct` | `callDeduct` | `channelId*` | KakaLivePrivateCall |
| 通话信令 RTM token | POST | `/_v2/call/rtm-token` | `callRtmToken` | 无 | KakaLiveCallSignal |
| 通话内送礼 | POST | `/_v2/call/gift` | `callGift` | `scene*`、`channelId`、`calleeYxAccid*`、`giftId*`、`num*` | KakaLiveGifts |
| 通话评价提交 | POST | `/_v2/call/evaluate` | `callEvaluate` | `channelId*`、`score*`、`feedbackType`、`positiveTags`、`badTags`、`customReason` | KakaPrivateCallHistory |
| 好评标签字典 | POST | `/_v2/call/rate/positive-tags` | `callRatePositiveTags` | 无 | KakaPrivateCallHistory |
| 差评标签字典 | POST | `/_v2/call/rate/bad-tags` | `callRateBadTags` | `type` | KakaPrivateCallHistory |
| 差评后拉黑主播匹配 | POST | `/_v2/call/rate/block` | `callRateBlock` | `anchorId*` | KakaPrivateCallHistory |
| 通话结束推荐主播 | POST | `/_v2/call/rate/recommend` | `callRateRecommend` | `channelId*`、`anchorUid*`、`callDuration` | KakaPrivateCallHistory |
| 通话记录列表 | POST | `/_v2/call/records` | `callRecords` | `currentPage`、`pageSize` | KakaPrivateCallHistory |
| 机器人来电取对象 | POST | `/_v2/call/push/pick` | `callPushPick` | `callType*`、`callIndex*` | 仅客户端 |
| 机器人来电结果上报 | POST | `/_v2/call/push/report` | `callPushReport` | `targetUserId`、`missedReason` | 仅客户端 |
| 余额不足进入充值等待 | POST | `/_v2/call/wait/start` | `callWaitStart` | `channelId*`、`anchorId*` | KakaLivePrivateCall |
| 上报充值等待时长(增量) | POST | `/_v2/call/wait/time` | `callWaitTime` | `channelId*`、`waitTime*` | KakaLivePrivateCall |
| 接听前取主叫资料 | POST | `/_v2/call/join` | `callJoin` | `channelId*` | KakaLivePrivateCall |
| 接通率上报 | POST | `/_v2/call/answer-rate` | `callAnswerRate` | `channelId*`、`callType*`、`category*`、`answerTime`、`abnormal`、`sourcePage` | KakaLivePrivateCall |
| Party房私call参数查询 | POST | `/_v2/call/party-params` | `callPartyParams` | `anchorId*`、`roomId` | KakaRoomActivity |
| 查询通话解锁状态和来电资格（特殊业务接入，正常无需接入） | POST | `/_v2/call/unlock/status` | `callUnlockStatus` | `anchorId` | KakaLivePrivateCall |
| 赠送专属礼物解锁通话（特殊业务接入，正常无需接入） | POST | `/_v2/call/unlock/gift` | `callUnlockGift` | `anchorId*`、`giftId*` | KakaLivePrivateCall |
| 上报有效私聊消息（特殊业务接入，正常无需接入） | POST | `/_v2/call/unlock/message` | `callUnlockMessage` | `anchorId*`、`fromUser*`、`messageId*`、`sentAt*` | KakaRoomChat |
| 领取聊天解锁成功提示（特殊业务接入，正常无需接入） | POST | `/_v2/call/unlock/claim-notice` | `callUnlockClaimNotice` | 无 | KakaRoomChat |
| 查询聊天卡余额 | POST | `/_v2/chatcard/balance` | `chatcardBalance` | 无 | KakaMemberCenter |
| 查询聊天卡新手礼包状态 | POST | `/_v2/chatcard/newbie/status` | `chatcardNewbieStatus` | 无 | KakaMemberCenter |
| 领取聊天卡新手礼包 | POST | `/_v2/chatcard/newbie/claim` | `chatcardNewbieClaim` | 无 | KakaMemberCenter |
| 查询聊天卡任务进度 | POST | `/_v2/chatcard/task/status` | `chatcardTaskStatus` | 无 | KakaMemberCenter |
| 领取聊天卡任务奖励 | POST | `/_v2/chatcard/task/claim` | `chatcardTaskClaim` | 无 | KakaMemberCenter |
| 查询聊天卡签到信息 | POST | `/_v2/chatcard/signin/info` | `chatcardSigninInfo` | `domain` | KakaMemberCenter |
| 领取普通签到聊天卡 | POST | `/_v2/chatcard/signin/perform` | `chatcardSigninPerform` | 无 | KakaMemberCenter |
| 领取 VIP 签到聊天卡 | POST | `/_v2/chatcard/signin/vip` | `chatcardSigninVip` | 无 | KakaMemberCenter |
| 签到详情(7天+今日状态) | POST | `/_v2/checkin/detail` | `checkinDetail` | 无 | KakaCommerce、KakaMemberCenter |
| 执行签到(领取今日奖励) | POST | `/_v2/checkin/perform` | `checkinPerform` | 无 | KakaCommerce |
| 领取签到充值宝箱 | POST | `/_v2/checkin/bonus/perform` | `checkinBonusPerform` | 无 | KakaMemberCenter |
| App 启动一站式 | POST | `/_v2/config/open` | `configOpen` | `useSimCard`、`networkOperator`、`useVpn`、`useProxy`、`language`、`debug`、`otherAppNames`、`timezone`、`keyboards`、`channel`、`ajResult`、`adId` | KakaAccountStore、KakaRemoteClient |
| 进包配置(CDN 域名替换) | POST | `/_v2/config/entry` | `configEntry` | 无 | KakaAccountStore、KakaRemoteClient |
| 系统配置下发 | POST | `/_v2/config/sysParams` | `configSysParams` | 无 | KakaLivePrivateCall、KakaRoomChat |
| 根据Key批量查询系统配置 | POST | `/_v2/config/queryByKeys` | `configQueryByKeys` | `keys*` | 仅客户端 |
| 规则页配置 | POST | `/_v2/config/ruleConfig` | `configRuleConfig` | `belongAct*` | KakaRoomActivity |
| CP Space(双人板块+CP List预览) | POST | `/_v2/cp/space` | `cpSpace` | `targetUserId*`、`previewSize` | KakaMemberCenter |
| CP List分页 | POST | `/_v2/cp/list` | `cpList` | `targetUserId*`、`pageNum`、`pageSize` | KakaMemberCenter |
| CP关系详情 | POST | `/_v2/cp/detail` | `cpDetail` | `relationId`、`userId`、`anchorId` | KakaMemberCenter |
| CP静态配置 | POST | `/_v2/cp/config` | `cpConfig` | 无 | KakaMemberCenter |
| 设置CP Space展示开关 | POST | `/_v2/cp/space/switch` | `cpSpaceSwitch` | `visible*` | KakaMemberCenter |
| 钻石福袋档位配置 | POST | `/_v2/diamondGift/tierConfig` | `diamondGiftTierConfig` | 无 | KakaRoomActivity |
| 房间进行中钻石福袋 | POST | `/_v2/diamondGift/roomCurrent` | `diamondGiftRoomCurrent` | `roomId*` | KakaRoomActivity |
| 发送钻石福袋 | POST | `/_v2/diamondGift/send` | `diamondGiftSend` | `roomId*`、`tierId*`、`giftCount*`、`warmupMode` | KakaRoomActivity |
| 抢钻石福袋 | POST | `/_v2/diamondGift/claim` | `diamondGiftClaim` | `giftId*` | KakaRoomActivity |
| 钻石福袋详情 | POST | `/_v2/diamondGift/detail` | `diamondGiftDetail` | `giftId*` | KakaRoomActivity |
| 钻石福袋中奖名单 | POST | `/_v2/diamondGift/winners` | `diamondGiftWinners` | `giftId*` | KakaRoomActivity |
| 直播间列表(精简) | POST | `/_v2/discover/live/list` | `discoverLiveList` | `currentPage`、`pageSize`、`keyword`、`ids`、`isMiddleEast`、`ignoreAnchorIds`、`countryIds` | KakaServiceBridge |
| 直播间详情(精简) | POST | `/_v2/discover/live/room/get` | `discoverLiveRoomGet` | `type`、`roomId*` | KakaAccountStore、KakaLiveGifts、KakaLivePrivateCall、KakaRealtimeMedia、KakaRoomChat、KakaServiceBridge |
| 上报直播间入场特效 | POST | `/_v2/discover/live/openEffect` | `discoverLiveOpenEffect` | `anchorUserId*` | KakaServiceBridge |
| 直播间 PK 详情/比分 | POST | `/_v2/discover/live/pk/detail` | `discoverLivePkDetail` | `roomId*`、`pkId` | KakaRealtimeMedia、KakaRoomActivity |
| 直播间 Agora RTC token | POST | `/_v2/discover/live/rtc/token` | `discoverLiveRtcToken` | `roomId*` | KakaRealtimeMedia |
| 用户级 RTC token(频道无关) | POST | `/_v2/discover/rtc/user-token` | `discoverRtcUserToken` | 无 | KakaLivePrivateCall、KakaRealtimeMedia |
| 礼物列表(精简) | POST | `/_v2/discover/live/gift/list` | `discoverLiveGiftList` | 无 | KakaRoomActivity |
| 直播间送礼 | POST | `/_v2/discover/live/gift/send` | `discoverLiveGiftSend` | `roomId*`、`anchorYxAccid*`、`giftId*`、`num*`、`pkState`、`tempId` | KakaLiveGifts |
| IM 送礼 | POST | `/_v2/discover/im/gift/send` | `discoverImGiftSend` | `yxAccid*`、`giftId*`、`num*`、`channelId`、`tempId`、`pkState`、`isFirst`、`isPay` | KakaLiveGifts |
| 直播间心愿单(精简) | POST | `/_v2/discover/live/wishlist` | `discoverLiveWishlist` | `roomId*` | KakaServiceBridge |
| 直播间送礼排行(精简) | POST | `/_v2/discover/live/rank` | `discoverLiveRank` | `roomId*`、`rankType*` | KakaServiceBridge |
| 首页全站排行榜(精简) | POST | `/_v2/discover/home/rank` | `discoverHomeRank` | `boardType*`、`period*` | KakaServiceBridge |
| 直播间在线观众(精简) | POST | `/_v2/discover/live/audience` | `discoverLiveAudience` | `roomId*` | KakaServiceBridge |
| 在线主播列表(首页墙 All) | POST | `/_v2/discover/anchor/online` | `discoverAnchorOnline` | `tagId`、`awardId`、`currentPage`、`pageSize`、`onlineStatus`、`countryIds`、`isFollow`、`isInviteVersion`、`inviterId` | KakaMemberCenter |
| 直播主播列表(首页墙 Live 特定包使用) | POST | `/_v2/discover/anchor/live` | `discoverAnchorLive` | `tagId`、`awardId`、`currentPage`、`pageSize`、`onlineStatus`、`countryIds`、`isFollow`、`isInviteVersion`、`inviterId` | KakaMemberCenter |
| 搜索主播(昵称/UID) | POST | `/_v2/discover/search` | `discoverSearch` | `condition`、`pageNum`、`pageSize`、`type` | KakaServiceBridge |
| 搜索页推荐主播 | POST | `/_v2/discover/search/recommend` | `discoverSearchRecommend` | `condition`、`pageNum`、`pageSize`、`type` | KakaServiceBridge |
| 国家/地区列表 | POST | `/_v2/discover/country` | `discoverCountry` | `type` | KakaServiceBridge |
| 完整版直播列表(v3 迁移-通用版) | POST | `/_v2/discover/live/pool` | `discoverLivePool` | `currentPage`、`pageSize`、`ids`、`ignoreAnchorIds`、`isMiddleEast`、`countryIds` | KakaServiceBridge |
| 查询 PK 贡献值排行榜 top30 | POST | `/_v2/discover/live/pk/rank` | `discoverLivePkRank` | `pkId*`、`anchorId*` | KakaRoomActivity |
| 查询用户排行榜(魅力/财富/CP) | POST | `/_v2/discover/user/rank` | `discoverUserRank` | `boardType*`、`period*` | KakaMemberCenter |
| 点赞或取消点赞朋友圈 | POST | `/_v2/moments/like` | `momentsLike` | `id*`、`optionType*` | KakaMemberCenter |
| 获取朋友圈评论 | POST | `/_v2/moments/getComments` | `momentsGetComments` | `friendsCircleId*`、`currentPage`、`pageSize` | KakaMemberCenter |
| 评论朋友圈 | POST | `/_v2/moments/comment` | `momentsComment` | `friendsCircleId*`、`commentContent*`、`parentCommentId` | KakaMemberCenter |
| 用户发布朋友圈 | POST | `/_v2/moments/create` | `momentsCreate` | `textContent*`、`imgUrls`、`displayRange` | KakaMemberCenter |
| 审核态主播列表 | POST | `/_v2/discover/anchor/review` | `discoverAnchorReview` | `currentPage`、`pageSize` | 仅客户端 |
| 关注主播列表(首页墙 Follow 标签) | POST | `/_v2/discover/anchor/follow` | `discoverAnchorFollow` | `currentPage`、`pageSize` | KakaMemberCenter |
| 新主播列表(首页墙 New 标签) | POST | `/_v2/discover/anchor/new` | `discoverAnchorNew` | `currentPage`、`pageSize`、`countryIds` | KakaServiceBridge |
| 朋友圈图片上传审核 | POST | `/_v2/moments/imgCheck` | `momentsImgCheck` | `imgUrls` | KakaMemberCenter |
| 朋友圈发布配置 | POST | `/_v2/moments/publishConfig` | `momentsPublishConfig` | 无 | KakaMemberCenter |
| 主播收礼周榜 | POST | `/_v2/discover/live/receiveRank` | `discoverLiveReceiveRank` | `rankType*`、`anchorUserId*` | KakaRoomActivity |
| 本场贡献榜 | POST | `/_v2/discover/live/contributionRank` | `discoverLiveContributionRank` | `anchorId*`、`roomId*` | KakaRoomActivity |
| 本场礼物记录 | POST | `/_v2/discover/live/giftRecord` | `discoverLiveGiftRecord` | `roomId*`、`currentPage`、`pageSize` | KakaRoomActivity |
| 心愿单本场TOP6送礼人 | POST | `/_v2/discover/live/wish/top6` | `discoverLiveWishTop6` | `roomId*`、`anchorId*` | KakaRoomActivity |
| 心愿单TOP6评价 | POST | `/_v2/discover/live/wish/rate` | `discoverLiveWishRate` | `roomId*`、`rating*` | KakaRoomActivity |
| 直播间活动面板 | POST | `/_v2/discover/live/activity/panel` | `discoverLiveActivityPanel` | 无 | KakaRoomActivity |
| 直播间活动配置列表 | POST | `/_v2/discover/live/activity/config` | `discoverLiveActivityConfig` | 无 | KakaRoomActivity |
| 直播间送礼提示 | POST | `/_v2/discover/live/giftTip` | `discoverLiveGiftTip` | `roomId*` | KakaRoomActivity |
| 幸运私语配置 | POST | `/_v2/discover/live/luckyWhisper` | `discoverLiveLuckyWhisper` | `roomId` | KakaRoomActivity |
| 获取上下直播间(滑动切房) | POST | `/_v2/discover/live/room/recommend` | `discoverLiveRoomRecommend` | `anchorId*` | KakaNativeStore |
| 举报/反馈提交 | POST | `/_v2/feedback/save` | `feedbackSave` | `feedbackType*`、`targetUserId`、`roomId`、`suggestion`、`email`、`pics` | KakaServiceBridge |
| 投诉类型列表 | POST | `/_v2/feedback/getFeedbackType` | `feedbackGetFeedbackType` | 无 | KakaNativeRooms |
| 我的反馈列表 | POST | `/_v2/feedback/myList` | `feedbackMyList` | `language`、`page`、`size` | KakaMemberCenter |
| GAME Tab 全屏游戏列表 | POST | `/_v2/game/full/list` | `gameFullList` | `lang` | KakaMemberCenter |
| 半屏游戏列表(分组+全量) | POST | `/_v2/game/half/list` | `gameHalfList` | 无 | KakaMemberCenter |
| vvvapis 进入游戏(URL 透传) | POST | `/_v2/game/vvvapis/enter` | `gameVvvapisEnter` | `gameId*` | KakaMemberCenter |
| yomi 鉴权 code | POST | `/_v2/game/yomi/code` | `gameYomiCode` | 无 | 仅客户端 |
| 查询直播间转盘配置 | POST | `/_v2/game/wheel/config` | `gameWheelConfig` | `anchorId*` | KakaRoomActivity |
| 旋转直播间转盘 | POST | `/_v2/game/wheel/rotate` | `gameWheelRotate` | `anchorId*` | KakaRoomActivity |
| 查询直播间小游戏配置 | POST | `/_v2/game/live/config` | `gameLiveConfig` | 无 | KakaRoomActivity |
| 创建直播间小游戏订单 | POST | `/_v2/game/live/order/create` | `gameLiveOrderCreate` | `gameType*`、`anchorId*`、`roomId*` | KakaRoomActivity |
| 直播间小游戏单局出拳 | POST | `/_v2/game/live/play` | `gameLivePlay` | `orderId*`、`smallRoundNo*`、`userMove*` | KakaRoomActivity |
| 退出直播间小游戏 | POST | `/_v2/game/live/exit` | `gameLiveExit` | `orderId*` | KakaRoomActivity |
| 直播间礼物面板-权重列表 | POST | `/_v2/gift/list-by-weight` | `giftListByWeight` | `anchorUserId*` | KakaRoomActivity |
| 背包礼物列表 | POST | `/_v2/gift/backpack/list` | `giftBackpackList` | `scene`、`page`、`pageSize` | KakaRoomActivity、KakaServiceBridge |
| 背包送礼 | POST | `/_v2/gift/backpack/send` | `giftBackpackSend` | `yxAccidList*`、`giftId*`、`num*`、`scene*`、`liveRoomId`、`channelId`、`tempId`、`unlockType`、`pkState` | KakaRoomActivity |
| 背包批量送礼 | POST | `/_v2/gift/backpack/send-batch` | `giftBackpackSendBatch` | `items*`、`items.giftId*`、`items.num*`、`yxAccidList*`、`scene*`、`liveRoomId`、`channelId`、`tempId`、`unlockType`、`pkState` | KakaRoomActivity |
| 背包红点 | POST | `/_v2/gift/backpack/has-items` | `giftBackpackHasItems` | 无 | KakaRoomActivity |
| 礼物列表V4(分类Tab+角标，Live专用) | POST | `/_v2/gift/list-v4` | `giftListV4` | `scene*`、`anchorId`、`roomTempLevel` | KakaLiveGifts |
| 礼物列表V3(IM/私call场景) | POST | `/_v2/gift/list-v3` | `giftListV3` | `scene*`、`anchorId`、`roomTempLevel` | KakaLiveGifts |
| 礼物博物馆 | POST | `/_v2/gift/museum` | `giftMuseum` | `anchorId*`、`type` | KakaRoomActivity |
| 获取快捷送礼推荐 | POST | `/_v2/gift/giftDelivery` | `giftGiftDelivery` | 无 | KakaRoomActivity |
| 守护面板聚合 | POST | `/_v2/guardian/panel` | `guardianPanel` | `anchorId*`、`source` | KakaRoomActivity |
| 购买续费升级守护 | POST | `/_v2/guardian/purchase` | `guardianPurchase` | `anchorId*`、`levelCode*`、`durationDays*` | KakaRoomActivity |
| 守护者列表 | POST | `/_v2/guardian/list` | `guardianList` | `anchorId*`、`pageNum`、`pageSize` | KakaRoomActivity |
| 我的守护状态 | POST | `/_v2/guardian/my-status` | `guardianMyStatus` | `anchorId*` | KakaRoomActivity |
| 守护等级权益 | POST | `/_v2/guardian/level-privilege` | `guardianLevelPrivilege` | `levelCode*` | KakaRoomActivity |
| 发送消息聊天气泡 | POST | `/_v2/guardian/chat-bubble` | `guardianChatBubble` | `scene*`、`targetUserId` | KakaRoomActivity |
| 当前生效守护等级 | POST | `/_v2/guardian/active-levels` | `guardianActiveLevels` | 无 | KakaMemberCenter |
| 守护勋章显隐切换 | POST | `/_v2/guardian/display` | `guardianDisplay` | `anchorId*`、`displayFlag*` | KakaRoomActivity |
| 主播守护数据 | POST | `/_v2/guardian/anchor-data` | `guardianAnchorData` | `anchorId*` | KakaRoomActivity |
| 首页装饰位列表(banner/挂件) | POST | `/_v2/home/banner/list` | `homeBannerList` | `types*` | KakaServiceBridge |
| 首页标签配置 | POST | `/_v2/home/tags` | `homeTags` | 无 | KakaMemberCenter |
| 全服公共聊天室 ID | POST | `/_v2/im/publicChatroomId` | `imPublicChatroomId` | 无 | KakaRemoteClient、KakaRoomChat |
| 查询私密消息状态 | POST | `/_v2/im/private/check` | `imPrivateCheck` | `privateIds*` | KakaNativeRooms |
| 解锁私密消息 | POST | `/_v2/im/private/unlock` | `imPrivateUnlock` | `recordId*`、`privateId*` | KakaNativeRooms |
| 破冰消息列表 | POST | `/_v2/im/breakIce` | `imBreakIce` | 无 | KakaNativeRooms |
| 普通聊天消息发送前扣费 | POST | `/_v2/im/cost` | `imCost` | `anchorId*` | KakaRoomChat |
| 补偿发送失败的免费消息额度 | POST | `/_v2/im/restoreFreeUsageLimit` | `imRestoreFreeUsageLimit` | `userYxAccid*` | KakaRoomChat |
| 消息页高价值关系主播 | POST | `/_v2/im/connection/list` | `imConnectionList` | 无 | KakaMemberCenter |
| 消息页补位直播主播 | POST | `/_v2/im/live/list` | `imLiveList` | 无 | KakaMemberCenter |
| 获取或创建专属客服群 | POST | `/_v2/customer-service/channel` | `customerServiceChannel` | 无 | KakaMemberCenter |
| 查询最新待评分客服工单 | POST | `/_v2/customer-service/tickets/pending-rating` | `customerServiceTicketsPendingRating` | 无 | KakaMemberCenter |
| 查询指定客服工单评分 | POST | `/_v2/customer-service/tickets/rating` | `customerServiceTicketsRating` | `ticketId*` | KakaMemberCenter |
| 提交客服工单评分 | POST | `/_v2/customer-service/tickets/rating/submit` | `customerServiceTicketsRatingSubmit` | `ticketId*`、`score*`、`reason` | KakaMemberCenter |
| 直播间开播状态查询 | POST | `/_v2/live/room-status` | `liveRoomStatus` | `channelId*` | KakaAccountStore、KakaServiceBridge |
| 幸运宝箱本周列表 | POST | `/_v2/luckyBox/list` | `luckyBoxList` | 无 | KakaRoomActivity |
| 领取幸运宝箱 | POST | `/_v2/luckyBox/claim` | `luckyBoxClaim` | `boxId*` | KakaRoomActivity |
| LuckySlots活动详情 | POST | `/_v2/luckySlots/activityDetail` | `luckySlotsActivityDetail` | `liveRoomId` | KakaRoomActivity |
| LuckySlots挂件信息 | POST | `/_v2/luckySlots/widgetInfo` | `luckySlotsWidgetInfo` | `liveRoomId` | KakaRoomActivity |
| LuckySlots抽奖 | POST | `/_v2/luckySlots/draw` | `luckySlotsDraw` | `ladderSeq*`、`drawCount*`、`liveRoomId` | KakaRoomActivity |
| LuckySlots本人中奖记录 | POST | `/_v2/luckySlots/myWinRecords` | `luckySlotsMyWinRecords` | `page`、`size` | KakaRoomActivity |
| LuckySlots跑马灯 | POST | `/_v2/luckySlots/marqueeRecords` | `luckySlotsMarqueeRecords` | `activityId` | KakaRoomActivity |
| LuckySlots离开挽留弹窗 | POST | `/_v2/luckySlots/retainPopup` | `luckySlotsRetainPopup` | 无 | KakaNativeRooms |
| LuckySlots推荐主播 | POST | `/_v2/luckySlots/recommendAnchors` | `luckySlotsRecommendAnchors` | `limit` | KakaMemberCenter |
| LuckySlots进入直播间智能跳转 | POST | `/_v2/luckySlots/enterLiveRoom` | `luckySlotsEnterLiveRoom` | 无 | KakaNativeRooms |
| 匹配池下发(新版匹配页) | POST | `/_v2/match/pool/list` | `matchPoolList` | `pageNum`、`pageSize`、`excludeAnchorIds` | KakaMemberCenter |
| 匹配历史 | POST | `/_v2/match/record` | `matchRecord` | `pageNum`、`pageSize` | KakaMemberCenter |
| Moments 信息流 | POST | `/_v2/moments/feed` | `momentsFeed` | `cursorId`、`size` | KakaMemberCenter |
| 分页查询朋友圈列表 | POST | `/_v2/moments/queryList` | `momentsQueryList` | `officalType*`、`keyword`、`currentPage`、`pageSize`、`onlyImgFlag`、`friendsCircleType` | KakaMemberCenter |
| 查询朋友圈单帖详情 | POST | `/_v2/moments/detail` | `momentsDetail` | `id*` | KakaMemberCenter |
| 删除本人发布的朋友圈 | POST | `/_v2/moments/delete` | `momentsDelete` | `id*` | KakaMemberCenter |
| 盲盒介绍页 | POST | `/_v2/mysteryBox/intro` | `mysteryBoxIntro` | `configId*` | KakaRoomActivity |
| 直播间开盲盒 | POST | `/_v2/mysteryBox/draw` | `mysteryBoxDraw` | `configId*`、`count*`、`batchId*`、`roomId` | KakaRoomActivity |
| Party房开盲盒 | POST | `/_v2/mysteryBox/party/draw` | `mysteryBoxPartyDraw` | `configId*`、`count*`、`batchId*`、`roomId*` | KakaRoomActivity |
| 创建订单 | POST | `/_v2/test/order/create` | `testOrderCreate` | `productId*`、`quantity*`、`couponCode`、`addressId`、`receiver`、`receiver.name`、`receiver.phone`、`receiver.address` | 仅 Debug |
| Party 房语言列表 | POST | `/_v2/party/room/language/list` | `partyRoomLanguageList` | 无 | KakaServiceBridge |
| Party 房类型列表 | POST | `/_v2/party/room/getRoomTypeList` | `partyRoomGetRoomTypeList` | 无 | KakaServiceBridge |
| Party 房麦位模版列表 | POST | `/_v2/party/room/getRoomTempList` | `partyRoomGetRoomTempList` | `type*` | KakaServiceBridge |
| Party 房基础配置 | POST | `/_v2/party/room/getPartyBaseConfig` | `partyRoomGetPartyBaseConfig` | 无 | KakaVoiceCreation |
| Party 创房条件 | POST | `/_v2/party/room/getCreateRoomConditions` | `partyRoomGetCreateRoomConditions` | 无 | KakaServiceBridge |
| Party 房一键发送词条 | POST | `/_v2/party/room/getQuickPhrases` | `partyRoomGetQuickPhrases` | `audienceType` | KakaServiceBridge |
| 活动规则页 | POST | `/_v2/party/room/getRulePageConfigByAct` | `partyRoomGetRulePageConfigByAct` | `belongAct*` | 仅客户端 |
| 付费弹幕配置 | POST | `/_v2/party/bullet/config` | `partyBulletConfig` | 无 | KakaRoomActivity |
| Party 房公告 | POST | `/_v2/party/room/getAnnouncement` | `partyRoomGetAnnouncement` | `roomId*` | KakaServiceBridge |
| Party 房麦位列表 | POST | `/_v2/party/seat/list` | `partySeatList` | `roomId*` | KakaRealtimeMedia |
| Party 房排麦队列 | POST | `/_v2/party/seat/getQueueSeatList` | `partySeatGetQueueSeatList` | `roomId*`、`pageSize`、`offset` | KakaServiceBridge |
| Party 房音乐列表 | POST | `/_v2/party/music/list` | `partyMusicList` | `musicType*`、`pageSize`、`offset` | KakaVoiceRoomMusic |
| Party 房音乐设置 | POST | `/_v2/party/music/settings` | `partyMusicSettings` | `roomId*` | KakaVoiceRoomMusic |
| Charm 榜 | POST | `/_v2/party/room/rank/getCharmRanks` | `partyRoomRankGetCharmRanks` | `rankType*` | KakaServiceBridge |
| UserRich 榜 | POST | `/_v2/party/room/rank/getUserRichRanks` | `partyRoomRankGetUserRichRanks` | `rankType*` | KakaServiceBridge |
| PartyRich 榜 | POST | `/_v2/party/room/rank/getPartyRichRanks` | `partyRoomRankGetPartyRichRanks` | `rankType*`、`periodType` | KakaServiceBridge |
| 房间贡献榜 | POST | `/_v2/party/room/rank/getContributionRanks` | `partyRoomRankGetContributionRanks` | `rankType*`、`roomId*`、`periodType` | KakaServiceBridge |
| 榜单前三名头像 | POST | `/_v2/party/room/rank/getTop3RanksAvatar` | `partyRoomRankGetTop3RanksAvatar` | 无 | KakaNativeRooms |
| Room 榜 | POST | `/_v2/party/room/rank/getRoomRanks` | `partyRoomRankGetRoomRanks` | `rankType*`、`periodType` | KakaServiceBridge |
| 房间 Honor 榜 | POST | `/_v2/party/room/rank/getHonorRanks` | `partyRoomRankGetHonorRanks` | `rankType*`、`roomId*`、`periodType` | KakaServiceBridge |
| Party 房列表 | POST | `/_v2/party/room/list` | `partyRoomList` | `pageSize`、`offset`、`languageCode`、`snapshotId`、`queryParam`、`version` | KakaServiceBridge |
| 最近进入的 Party 房 | POST | `/_v2/party/room/recent/list` | `partyRoomRecentList` | `pageSize`、`offset` | KakaServiceBridge |
| 关注的人的 Party 房 | POST | `/_v2/party/room/followed/list` | `partyRoomFollowedList` | `pageSize`、`offset` | KakaServiceBridge |
| 我的 Party 房 | POST | `/_v2/party/room/getMyRoomAndFamilyInfo` | `partyRoomGetMyRoomAndFamilyInfo` | 无 | KakaServiceBridge |
| 热度第一的 Party 房 | POST | `/_v2/party/room/top1/roomId` | `partyRoomTop1RoomId` | 无 | KakaNativeRooms |
| Party 房上麦任务弹窗 | POST | `/_v2/party/room/getUserTaskPopInfo` | `partyRoomGetUserTaskPopInfo` | `roomId*` | KakaRoomActivity |
| Party 首页 Banner | POST | `/_v2/party/room/homeBanner/list` | `partyRoomHomeBannerList` | 无 | KakaServiceBridge |
| Party 房在线列表 | POST | `/_v2/party/room/getViewers` | `partyRoomGetViewers` | `roomId*`、`pageSize`、`offset`、`type` | KakaServiceBridge |
| Party 房推荐邀请列表 | POST | `/_v2/party/room/getRecommendInviteList` | `partyRoomGetRecommendInviteList` | `roomId*`、`pageSize`、`offset`、`isHostSeat` | KakaServiceBridge |
| Party 房资料卡 | POST | `/_v2/party/room/getRoomInfoCard` | `partyRoomGetRoomInfoCard` | `userId*`、`roomId` | KakaServiceBridge |
| Party 房关注 / 粉丝列表 | POST | `/_v2/party/room/getFollowInfoList` | `partyRoomGetFollowInfoList` | `followType`、`pageIndex`、`pageSize` | KakaMemberCenter |
| Party 房踢出黑名单 | POST | `/_v2/party/room/getKickOutBlacklist` | `partyRoomGetKickOutBlacklist` | `roomId*` | KakaServiceBridge |
| Party 房表情 | POST | `/_v2/party/room/getPartyRoomEmojis` | `partyRoomGetPartyRoomEmojis` | 无 | KakaRoomChat |
| Party 房背景图（V1） | POST | `/_v2/party/room/getBgImages` | `partyRoomGetBgImages` | `pageSize`、`offset` | KakaVoiceRoomManagement |
| Party 房背景图（V2） | POST | `/_v2/party/room/v2/getBgImages` | `partyRoomV2GetBgImages` | 无 | KakaServiceBridge |
| Party 房当前背景图 | POST | `/_v2/party/room/getRoomBgImage` | `partyRoomGetRoomBgImage` | `roomId*` | KakaRealtimeMedia |
| Party 房私 Call 礼物列表 | POST | `/_v2/party/room/getPartyCallGiftList` | `partyRoomGetPartyCallGiftList` | `scene` | KakaRoomActivity |
| 道具背包分页（背包 + 商城合并） | POST | `/_v2/item/page` | `itemPage` | `type`、`pageIndex`、`pageSize`、`needTotalCount` | KakaMemberCenter |
| 「我的背包」红点 | POST | `/_v2/item/redDot` | `itemRedDot` | 无 | KakaMemberCenter |
| 道具商城详情 | POST | `/_v2/itemShop/detail` | `itemShopDetail` | `shopConfigId` | KakaMemberCenter |
| 道具商城 SKU | POST | `/_v2/itemShop/getItem` | `itemShopGetItem` | `shopConfigId` | KakaMemberCenter |
| 活动详情 | POST | `/_v2/activity/getActivityById` | `activityGetActivityById` | `id` | KakaMemberCenter |
| 活动实时榜（前 100） | POST | `/_v2/leaderboard/getRealTimeRanking` | `leaderboardGetRealTimeRanking` | `subActivityId*` | KakaMemberCenter |
| 活动榜我的排名 | POST | `/_v2/leaderboard/getUserRanking` | `leaderboardGetUserRanking` | `subActivityId` | KakaMemberCenter |
| 礼物架周星 | POST | `/_v2/weeklyStar/giftRack` | `weeklyStarGiftRack` | 无 | KakaMemberCenter |
| 游戏留存随机游戏 | POST | `/_v2/gameRetention/go` | `gameRetentionGo` | `gameSize` | KakaMemberCenter |
| 游戏留存任务面板 | POST | `/_v2/gameRetention/panel` | `gameRetentionPanel` | 无 | KakaMemberCenter |
| 游戏留存投注榜 | POST | `/_v2/gameRetention/rank` | `gameRetentionRank` | `type` | KakaMemberCenter |
| Party 用户资料 | POST | `/_v2/party/user/get` | `partyUserGet` | `userId*` | KakaMemberCenter、KakaRoomActivity |
| 用户主页权益列表 | POST | `/_v2/party/user/privilegeList` | `partyUserPrivilegeList` | `targetUserId*`、`type*` | KakaRoomActivity |
| 用户主页座驾卡片 | POST | `/_v2/party/user/vehicleCard` | `partyUserVehicleCard` | `targetUserId*` | KakaRoomActivity |
| 宝石流水记录 | POST | `/_v2/gem/exchange/record` | `gemExchangeRecord` | `pageIndex`、`pageSize`、`offset` | KakaMemberCenter |
| Party 礼物架 | POST | `/_v2/party/gift/getPartyRoomGift` | `partyGiftGetPartyRoomGift` | `showType`、`apiVersion`、`roomId`、`showMysteryBox` | KakaLiveGifts、KakaRoomActivity |
| Party 快捷送礼礼物 | POST | `/_v2/party/gift/quickGiftList` | `partyGiftQuickGiftList` | `roomId` | KakaRoomActivity |
| Party 活动创建页配置 | POST | `/_v2/party/event/createConfig` | `partyEventCreateConfig` | 无 | KakaMemberCenter |
| Party 活动详情 | POST | `/_v2/party/event/detail` | `partyEventDetail` | `eventId*` | KakaMemberCenter |
| Party 活动 Event Center 列表 | POST | `/_v2/party/event/list` | `partyEventList` | `page`、`size` | KakaMemberCenter |
| Party 活动 I Created 列表 | POST | `/_v2/party/event/my/created` | `partyEventMyCreated` | `page`、`size` | KakaMemberCenter |
| Party 活动 I Subscribed 列表 | POST | `/_v2/party/event/my/subscribed` | `partyEventMySubscribed` | `page`、`size` | KakaMemberCenter |
| 主页座驾墙 | POST | `/_v2/vehicle/wall` | `vehicleWall` | `userId*` | KakaMemberCenter |
| 座驾墙未读红点 | POST | `/_v2/vehicle/unread` | `vehicleUnread` | 无 | KakaMemberCenter |
| 我的 Club 申请 | POST | `/_v2/club/myApplications` | `clubMyApplications` | 无 | KakaMemberCenter |
| Club 任务面板 | POST | `/_v2/club/task/panel` | `clubTaskPanel` | `clubId`、`imTeamId` | KakaMemberCenter |
| Club 卡片 | POST | `/_v2/club/card` | `clubCard` | `clubId`、`imTeamId`、`ownerUserId` | KakaMemberCenter |
| Club 成员列表 | POST | `/_v2/club/members` | `clubMembers` | `clubId`、`imTeamId`、`page`、`size` | KakaMemberCenter |
| Club 成员资料卡 | POST | `/_v2/club/memberCard` | `clubMemberCard` | `userId`、`yxAccid`、`clubId`、`imTeamId` | KakaMemberCenter |
| Party 房幸运数字配置 | POST | `/_v2/party/luckyNumber/getConfig` | `partyLuckyNumberGetConfig` | `roomId*` | KakaRoomActivity |
| Party 房幸运数字中奖记录 | POST | `/_v2/party/luckyNumber/history` | `partyLuckyNumberHistory` | `roomId*`、`pageNo`、`pageSize` | KakaRoomActivity |
| 「我的背包」已读 | POST | `/_v2/item/markRead` | `itemMarkRead` | 无 | KakaMemberCenter |
| 主页座驾墙已读 | POST | `/_v2/vehicle/markRead` | `vehicleMarkRead` | 无 | KakaMemberCenter |
| 游戏留存心跳 | POST | `/_v2/gameRetention/heartbeat` | `gameRetentionHeartbeat` | `seconds*` | KakaMemberCenter |
| 道具穿戴 / 卸下 | POST | `/_v2/item/ops` | `itemOps` | `type*`、`id*` | KakaMemberCenter |
| 收藏 / 取消收藏音乐 | POST | `/_v2/party/music/like` | `partyMusicLike` | `songId*`、`type*`、`musicType` | KakaVoiceRoomMusic |
| 上传本地音乐 | POST | `/_v2/party/music/uploadLocalMusic` | `partyMusicUploadLocalMusic` | `roomId*`、`musicList*`、`musicList.songName`、`musicList.musicUrl`、`musicList.durationSeconds`、`musicList.fileFormat` | KakaVoiceRoomMusic |
| 删除本地音乐 | POST | `/_v2/party/music/removeLocalMusic` | `partyMusicRemoveLocalMusic` | `musicIdList*` | KakaVoiceRoomMusic |
| 解除踢出拉黑 | POST | `/_v2/party/room/removeKickOutBlacklist` | `partyRoomRemoveKickOutBlacklist` | `roomId*`、`targetUserId*` | KakaServiceBridge |
| Party 活动取消预约 | POST | `/_v2/party/event/unsubscribe` | `partyEventUnsubscribe` | `eventId*` | KakaMemberCenter |
| 保存 Party 房幸运数字配置 | POST | `/_v2/party/luckyNumber/saveConfig` | `partyLuckyNumberSaveConfig` | `roomId*`、`numberRangeCode`、`luckyNumber`、`adminCanSet` | KakaRoomActivity |
| Party 佩戴 / 取消佩戴勋章 | POST | `/_v2/party/user/wearMedal` | `partyUserWearMedal` | `medalIds`、`wearStatus*` | KakaMemberCenter |
| 修改 Party 房公告 | POST | `/_v2/party/room/editAnnouncement` | `partyRoomEditAnnouncement` | `roomId*`、`announcement` | KakaServiceBridge |
| 设置 Party 房背景图 | POST | `/_v2/party/room/setBgImages` | `partyRoomSetBgImages` | `roomId*`、`bgImgId*` | KakaServiceBridge |
| 邀请进 Party 房 | POST | `/_v2/party/room/inviteUserRoom` | `partyRoomInviteUserRoom` | `inviteYxAccIds*`、`roomId*` | KakaServiceBridge |
| Party 房进场特效 | POST | `/_v2/party/room/openEffect` | `partyRoomOpenEffect` | `type`、`roomId*` | KakaNativeRooms |
| 同款坐骑快捷推送配置 | POST | `/_v2/mount/quick/config` | `mountQuickConfig` | `yxRoomId` | KakaMemberCenter |
| 撤回 Party 房公屏消息 | POST | `/_v2/party/msg/delete` | `partyMsgDelete` | `roomId*`、`msgIdServer*`、`msgTimetag*`、`fromAccid*` | 仅客户端 |
| Party 房幸运数字抽数 | POST | `/_v2/party/luckyNumber/generate` | `partyLuckyNumberGenerate` | `roomId*` | KakaRoomActivity |
| Party 活动分享 | POST | `/_v2/party/event/share` | `partyEventShare` | `eventId*`、`inviteYxAccIds*` | KakaMemberCenter |
| Party 活动创建 | POST | `/_v2/party/event/create` | `partyEventCreate` | `partyRoomId*`、`title*`、`description`、`coverUrl*`、`startTimeMs*`、`endTimeMs*` | KakaMemberCenter |
| Party 活动编辑 | POST | `/_v2/party/event/edit` | `partyEventEdit` | `eventId*`、`title`、`description`、`coverUrl`、`startTimeMs`、`endTimeMs` | KakaMemberCenter |
| Party 活动取消 | POST | `/_v2/party/event/cancel` | `partyEventCancel` | `eventId*` | KakaMemberCenter |
| Party 活动预约 | POST | `/_v2/party/event/subscribe` | `partyEventSubscribe` | `eventId*` | KakaMemberCenter |
| Club 申请加入 | POST | `/_v2/club/apply` | `clubApply` | `clubId*` | KakaMemberCenter |
| Club 申请退出 | POST | `/_v2/club/exit/request` | `clubExitRequest` | `clubId*` | KakaMemberCenter |
| 创建 Party 房 | POST | `/_v2/party/room/create` | `partyRoomCreate` | `roomName*`、`roomAvatar`、`greetingMessage*`、`roomLanguage*`、`roomTempId`、`roomType`、`bgImgId` | KakaServiceBridge |
| 修改 Party 房资料 | POST | `/_v2/party/room/updateRoom` | `partyRoomUpdateRoom` | `roomId*`、`roomName`、`greetingMessage`、`roomLanguage`、`roomAvatar`、`roomType` | KakaServiceBridge |
| Party 房锁房 / 解锁 | POST | `/_v2/party/room/lockRoom` | `partyRoomLockRoom` | `roomId*`、`lockRoomFlag*`、`password` | KakaServiceBridge |
| 播放 / 暂停音乐 | POST | `/_v2/party/music/play` | `partyMusicPlay` | `songId`、`roomId*`、`musicType`、`playMode`、`volume`、`actionType*` | KakaVoiceRoomMusic |
| 修改音乐播放设置 | POST | `/_v2/party/music/update` | `partyMusicUpdate` | `roomId*`、`songId`、`volume`、`playMode`、`playStatus` | KakaVoiceRoomMusic |
| 开启 / 关闭音乐 | POST | `/_v2/party/music/enableMusic` | `partyMusicEnableMusic` | `roomId*`、`isEnable*`、`yxRoomId*` | KakaVoiceRoomMusic |
| 修改 Party 申请上麦开关 | POST | `/_v2/party/room/updateOnSeatEnable` | `partyRoomUpdateOnSeatEnable` | `roomId*`、`enable*` | KakaServiceBridge |
| 关闭 Party 接待位 | POST | `/_v2/party/seat/closeHostSeat` | `partySeatCloseHostSeat` | `roomId*`、`yxRoomId*`、`seatIndex`、`roomTempId` | KakaServiceBridge |
| 放弃 Party 排麦申请 | POST | `/_v2/party/seat/giveUpQueueSeat` | `partySeatGiveUpQueueSeat` | `roomId*`、`yxRoomId*` | KakaRealtimeMedia |
| 锁定或解锁 Party 麦位 | POST | `/_v2/party/seat/lockSeat` | `partySeatLockSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`operatorType*`、`roomTempId` | KakaServiceBridge |
| 拒绝 Party 排麦申请 | POST | `/_v2/party/seat/refuseQueueSeat` | `partySeatRefuseQueueSeat` | `roomId*`、`targetUserId*`、`yxRoomId*` | KakaServiceBridge |
| 同意 Party 上麦申请 | POST | `/_v2/party/seat/agreeSeat` | `partySeatAgreeSeat` | `roomId*`、`seatIndex*`、`targetUserId*`、`operatorType*`、`yxRoomId*`、`roomTempId` | KakaServiceBridge |
| Party 下麦 | POST | `/_v2/party/seat/downSeat` | `partySeatDownSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`isSelf`、`roomTempId`、`isAdmin` | KakaRealtimeMedia |
| Party 抱上麦或抱下麦 | POST | `/_v2/party/seat/holdSeat` | `partySeatHoldSeat` | `roomId*`、`seatIndex*`、`targetUserId*`、`operatorType*`、`yxRoomId*`、`roomTempId` | KakaServiceBridge |
| 申请 Party 上麦 | POST | `/_v2/party/seat/onSeat` | `partySeatOnSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`isSelf`、`roomTempId`、`isAdmin` | KakaRealtimeMedia |
| 禁用或解禁 Party 麦克风 | POST | `/_v2/party/seat/prohibitSeat` | `partySeatProhibitSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`operatorType*`、`roomTempId` | KakaServiceBridge |
| 更新 Party 麦位媒体开关 | POST | `/_v2/party/seat/updateMedia` | `partySeatUpdateMedia` | `roomId*`、`seatIndex*`、`type*`、`enable*`、`yxRoomId*` | KakaRealtimeMedia |
| 进入 Party 房间 | POST | `/_v2/party/room/enter` | `partyRoomEnter` | `roomId*`、`password`、`roomTempId`、`isAnchor` | KakaAccountStore、KakaRealtimeMedia |
| 退出 Party 房间 | POST | `/_v2/party/room/exitRoom` | `partyRoomExitRoom` | `roomId*`、`seatIndex*`、`yxRoomId*` | KakaRealtimeMedia |
| 将用户踢出 Party 房间 | POST | `/_v2/party/room/kickOutRoom` | `partyRoomKickOutRoom` | `roomId*`、`seatIndex*`、`targetUserId*`、`yxRoomId*`、`banType` | KakaServiceBridge |
| 设置或撤销 Party 房管 | POST | `/_v2/party/room/setAdmin` | `partyRoomSetAdmin` | `roomId*`、`userId*`、`operationType*` | KakaServiceBridge |
| 切换麦位 | POST | `/_v2/party/seat/exchangeSeat` | `partySeatExchangeSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`operatorType*`、`seatType*`、`roomTempId*` | KakaRealtimeMedia |
| 邀请用户上麦 | POST | `/_v2/party/seat/inviteOnSeat` | `partySeatInviteOnSeat` | `roomId*`、`seatIndex*`、`targetUserId*`、`operatorType*`、`yxRoomId*`、`roomTempId*` | KakaVoiceRoomModeration |
| 响应视频位邀请 | POST | `/_v2/party/seat/respondInvite` | `partySeatRespondInvite` | `roomId*`、`yxRoomId*`、`seatIndex*`、`inviteId*`、`action*`、`roomTempId` | KakaNativeRooms |
| 设置接待位 | POST | `/_v2/party/seat/setHostSeat` | `partySeatSetHostSeat` | `roomId*`、`seatIndex*`、`yxRoomId*`、`roomTempId` | KakaServiceBridge |
| 切换房间模板 | POST | `/_v2/party/seat/switchRoomTemp` | `partySeatSwitchRoomTemp` | `roomId*`、`yxRoomId*`、`roomTempId*`、`oldTempId` | KakaRealtimeMedia |
| 宝石兑换钻石 | POST | `/_v2/gem/exchangeDiamond` | `gemExchangeDiamond` | `gemNum*` | KakaMemberCenter |
| 购买商城道具 | POST | `/_v2/itemShop/purchase` | `itemShopPurchase` | `shopConfigId*`、`skuId*`、`quantity*` | KakaMemberCenter |
| 领取游戏留存任务奖励 | POST | `/_v2/gameRetention/claim` | `gameRetentionClaim` | `taskId*` | KakaMemberCenter |
| 领取全部已完成的游戏留存任务奖励 | POST | `/_v2/gameRetention/claimAll` | `gameRetentionClaimAll` | 无 | KakaMemberCenter |
| 发送付费弹幕 | POST | `/_v2/party/bullet/send` | `partyBulletSend` | `roomId*`、`content*`、`bulletScope*`、`originBillId`、`yxRoomId*`、`hostUserId*` | KakaRoomActivity |
| Party背包送礼 | POST | `/_v2/party/gift/sendGiftFromBackpack` | `partyGiftSendGiftFromBackpack` | `giftId*`、`num*`、`yxAccidList*`、`roomId*` | KakaRoomActivity |
| Party付费及幸运送礼 | POST | `/_v2/party/gift/sendGift` | `partyGiftSendGift` | `yxAccidList*`、`giftId*`、`num*`、`scene`、`roomId*`、`hitTargetUserId`、`hitTargetYxAccid` | KakaLiveGifts |
| 派对 PK 模板列表 | POST | `/_v2/party/battle/templates` | `partyBattleTemplates` | 无 | KakaRoomActivity |
| 派对 PK 结算详情 | POST | `/_v2/party/battle/settlement` | `partyBattleSettlement` | `pkId*` | KakaRoomActivity |
| 派对 PK 上麦申请列表 | POST | `/_v2/party/battle/applications` | `partyBattleApplications` | `roomId*` | KakaRoomActivity |
| 派对 PK 状态 | POST | `/_v2/party/battle/state` | `partyBattleState` | `roomId*` | KakaRoomActivity |
| 发起派对 PK | POST | `/_v2/party/battle/start` | `partyBattleStart` | `roomId*`、`templateId*`、`durationSec*`、`hostInitialTeam` | KakaRoomActivity |
| 立即开始派对 PK | POST | `/_v2/party/battle/startNow` | `partyBattleStartNow` | `pkId*` | KakaRoomActivity |
| 强制结束派对 PK | POST | `/_v2/party/battle/forceEnd` | `partyBattleForceEnd` | `pkId*` | KakaRoomActivity |
| 审核派对 PK 上麦申请 | POST | `/_v2/party/battle/approveApply` | `partyBattleApproveApply` | `pkId*`、`applyId*`、`approve*` | KakaRoomActivity |
| 宝箱领奖状态确认 | POST | `/_v2/party/megaJackpot/rewardConfirm` | `partyMegaJackpotRewardConfirm` | `boxId*` | KakaRoomActivity |
| 宝箱离房兼容接口 | POST | `/_v2/party/megaJackpot/leave` | `partyMegaJackpotLeave` | `boxId*` | KakaRoomActivity |
| 宝箱房间状态 | POST | `/_v2/party/megaJackpot/roomState` | `partyMegaJackpotRoomState` | `roomId*` | KakaRoomActivity |
| 宝箱详情 | POST | `/_v2/party/megaJackpot/detail` | `partyMegaJackpotDetail` | `boxId*` | KakaRoomActivity |
| 宝箱开奖结果 | POST | `/_v2/party/megaJackpot/result` | `partyMegaJackpotResult` | `boxId*` | KakaRoomActivity |
| 宝箱购票 | POST | `/_v2/party/megaJackpot/buyTicket` | `partyMegaJackpotBuyTicket` | `boxId*`、`ticketCount*`、`requestId*` | KakaRoomActivity |
| 幸运转盘配置 | POST | `/_v2/party/superWheel/config` | `partySuperWheelConfig` | 无 | KakaRoomActivity |
| 幸运转盘状态 | POST | `/_v2/party/superWheel/state` | `partySuperWheelState` | `roomId*` | KakaRoomActivity |
| 开启幸运转盘 | POST | `/_v2/party/superWheel/open` | `partySuperWheelOpen` | `roomId*`、`entryFee*` | KakaRoomActivity |
| 加入幸运转盘 | POST | `/_v2/party/superWheel/join` | `partySuperWheelJoin` | `roundId*` | KakaRoomActivity |
| 幸运转盘加注 | POST | `/_v2/party/superWheel/bet` | `partySuperWheelBet` | `roundId*`、`amount*` | KakaRoomActivity |
| Party 房可选游戏列表 | POST | `/_v2/party/room/game/list` | `partyRoomGameList` | `roomId*` | KakaRoomActivity |
| Party 房游戏状态 | POST | `/_v2/party/room/game/status` | `partyRoomGameStatus` | `roomId*` | KakaRoomActivity |
| 开启 Party 房游戏 | POST | `/_v2/party/room/game/start` | `partyRoomGameStart` | `roomId*`、`expectedVersion*`、`operationId*`、`gameId*` | KakaRoomActivity |
| 切换 Party 房游戏 | POST | `/_v2/party/room/game/change` | `partyRoomGameChange` | `roomId*`、`expectedVersion*`、`operationId*`、`gameId*` | KakaRoomActivity |
| 关闭 Party 房游戏 | POST | `/_v2/party/room/game/close` | `partyRoomGameClose` | `roomId*`、`expectedVersion*`、`operationId*` | KakaRoomActivity |
| 查询 Party 房节目单 | POST | `/_v2/party/program/list` | `partyProgramList` | `roomId*`、`mode` | KakaRoomActivity |
| 查询节目候选表演者 | POST | `/_v2/party/program/performers` | `partyProgramPerformers` | `roomId*` | KakaRoomActivity |
| 创建 Party 房节目 | POST | `/_v2/party/program/create` | `partyProgramCreate` | `roomId*`、`programName*`、`performerId*`、`requestId*`、`mode` | KakaRoomActivity |
| 编辑 Party 房节目 | POST | `/_v2/party/program/update` | `partyProgramUpdate` | `roomId*`、`programId*`、`programName*`、`performerId*`、`expectedEditVersion*`、`mode` | KakaRoomActivity |
| 删除 Party 房节目 | POST | `/_v2/party/program/delete` | `partyProgramDelete` | `roomId*`、`programId*`、`expectedEditVersion`、`mode` | KakaRoomActivity |
| 启用或停用 Party 房节目单 | POST | `/_v2/party/program/setEnabled` | `partyProgramSetEnabled` | `roomId*`、`enabled*`、`expectedRoomRevision`、`mode` | KakaRoomActivity |
| 记录节目想看 | POST | `/_v2/party/program/want` | `partyProgramWant` | `roomId*`、`programId*`、`mode` | KakaRoomActivity |
| 标记 Party 房节目单已读 | POST | `/_v2/party/program/read` | `partyProgramRead` | `roomId*`、`seenCreationVersion*`、`mode` | KakaRoomActivity |
| 查询节目赞助订单状态 | POST | `/_v2/party/program/sponsorStatus` | `partyProgramSponsorStatus` | `roomId*`、`requestId*` | KakaRoomActivity |
| 充值钻石套餐列表 | POST | `/_v2/pay/rechargeList` | `payRechargeList` | 无 | KakaCommerce |
| 创建充值订单 | POST | `/_v2/pay/createOrder` | `payCreateOrder` | `vipFlag*`、`skuInfoId*`、`productId*`、`paymentMethodType*`、`showType` | KakaCommerce |
| Google IAP 验证 | POST | `/_v2/pay/verifyGooglePurchase` | `payVerifyGooglePurchase` | `orderId*`、`productId*`、`purchaseToken*`、`callbackResult*` | Google Play |
| 订单状态(轮询) | POST | `/_v2/pay/orderStatus` | `payOrderStatus` | `orderCode*` | KakaCommerce |
| iOS 内购验单 | POST | `/_v2/pay/verifyIosPurchase` | `payVerifyIosPurchase` | `transactionId*`、`payload*`、`callbackResult*` | KakaCommerce |
| 引导用常用充值档 | POST | `/_v2/pay/commonRecharge` | `payCommonRecharge` | 无 | KakaCommerce |
| Special Offer 状态与配置 | POST | `/_v2/pay/special-offer/state` | `paySpecialOfferState` | 无 | KakaNativeStudio |
| Special Offer 触发上报 | POST | `/_v2/pay/special-offer/trigger` | `paySpecialOfferTrigger` | 无 | KakaNativeStudio |
| Special Offer 重置 | POST | `/_v2/pay/special-offer/reset` | `paySpecialOfferReset` | 无 | KakaCommerce |
| 根据目标等级获取充值挡位 | POST | `/_v2/pay/partyRoomRecharge` | `payPartyRoomRecharge` | `roomTempLevel` | KakaVoiceCreation |
| 查询充值返奖记录 | POST | `/_v2/rechargeIncentive/info` | `rechargeIncentiveInfo` | 无 | KakaMemberCenter |
| 领取一笔充值返奖 | POST | `/_v2/rechargeIncentive/claim` | `rechargeIncentiveClaim` | `recordId*` | KakaMemberCenter |
| 代充服务商列表 | POST | `/_v2/agent/getAgentUserList` | `agentGetAgentUserList` | `keyword` | KakaMemberCenter |
| 查询首充礼包入口及档位 | POST | `/_v2/firstPack/getEntryInfo` | `firstPackGetEntryInfo` | `source` | KakaMemberCenter |
| 领取首充礼包分日奖励 | POST | `/_v2/firstPack/claim` | `firstPackClaim` | `rewardDay*`、`source` | KakaMemberCenter |
| 获取金库入口状态 | POST | `/_v2/rebate/hasUnclaimed` | `rebateHasUnclaimed` | 无 | KakaMemberCenter |
| 获取金库投资计划 | POST | `/_v2/rebate/investPlans` | `rebateInvestPlans` | `searchValue` | KakaMemberCenter |
| 一键领取今日金库返利 | POST | `/_v2/rebate/claim` | `rebateClaim` | 无 | KakaMemberCenter |
| 获取金库历史计划 | POST | `/_v2/rebate/rebateHistory` | `rebateRebateHistory` | 无 | KakaMemberCenter |
| 获取今日金库返利详情 | POST | `/_v2/rebate/today` | `rebateToday` | 无 | KakaMemberCenter |
| 获取进行中的金库计划 | POST | `/_v2/rebate/plans` | `rebatePlans` | 无 | KakaMemberCenter |
| 获取金库领取流水 | POST | `/_v2/rebate/history` | `rebateHistory` | `page`、`size` | KakaMemberCenter |
| 房间火箭当前状态 | POST | `/_v2/rocket/state` | `rocketState` | `roomId*`、`roomType` | KakaRoomActivity |
| 火箭礼物面板 | POST | `/_v2/rocket/giftPanel` | `rocketGiftPanel` | `roomType`、`roomId` | KakaRoomActivity |
| 火箭可领奖列表 | POST | `/_v2/rocket/claim/list` | `rocketClaimList` | `roomId*`、`roomType` | KakaRoomActivity |
| 火箭瓜分资格 | POST | `/_v2/rocket/claim/eligibility` | `rocketClaimEligibility` | `roomId*`、`periodNo`、`roomType` | KakaRoomActivity |
| 火箭开奖宝箱领奖 | POST | `/_v2/rocket/claim` | `rocketClaim` | `claimId*` | KakaRoomActivity |
| 动态列表 | POST | `/_v2/test/feed/list` | `testFeedList` | `pageNum*`、`pageSize*`、`tagFilter`、`onlyVip` | 仅 Debug |
| 回声测试 | GET | `/_v2/test/echo` | `testEcho` | `msg`、`times` | 仅 Debug |
| 提交五星好评截图 | POST | `/_v2/task/submitReview` | `taskSubmitReview` | `imgUrl*` | 仅客户端 |
| 任务奖励跑马灯 | POST | `/_v2/task/marquee` | `taskMarquee` | 无 | KakaMemberCenter |
| 评价弹窗展示决策 | POST | `/_v2/ratingPopup/decide` | `ratingPopupDecide` | 无 | 仅客户端 |
| 上报实际展示的评价或任务弹窗 | POST | `/_v2/ratingPopup/report` | `ratingPopupReport` | `popupType` | 仅客户端 |
| 查询普通商店评价审核结果 | POST | `/_v2/ratingPopup/evaluation/status` | `ratingPopupEvaluationStatus` | 无 | 仅客户端 |
| 查询商店评价资格与审核详情 | POST | `/_v2/appstore/evaluation/record/queryForceEvaluationV2` | `appstoreEvaluationRecordQueryForceEvaluationV2` | 无 | 仅客户端 |
| 上报 Live 公屏任务 | POST | `/_v2/task/reportPublicChat` | `taskReportPublicChat` | `content*` | KakaRoomChat |
| 上报 Party 公屏任务 | POST | `/_v2/task/reportPartyPublicChat` | `taskReportPartyPublicChat` | `content*` | KakaRoomChat |
| 选择任务跳转直播间 | POST | `/_v2/task/supportPoolLiveRoom` | `taskSupportPoolLiveRoom` | 无 | KakaNativeRooms |
| 选择福利任务 Party 房 | POST | `/_v2/task/partyRoom` | `taskPartyRoom` | 无 | KakaNativeRooms |
| 查询任务引导弹窗配置 | POST | `/_v2/popup/mergeAllPopupV2` | `popupMergeAllPopupV2` | 无 | KakaMemberCenter |
| 获取用户资料 | GET | `/_v2/test/user/profile` | `testUserProfile` | `userId*` | 仅 Debug |
| 快速登录 | POST | `/_v2/auth/login/quick` | `authLoginQuick` | `deviceNo*`、`password`、`adId`、`adjustInviteCode`、`userLocationAddressVO`、`userLocationAddressVO.latitude`、`userLocationAddressVO.longitude`、`userLocationAddressVO.country` | KakaRemoteClient |
| 获取我的资料 | POST | `/_v2/user/info` | `userInfo` | 无 | AppDelegate、KakaAccountStore、KakaCommerce、KakaLiveGifts、KakaLivePrivateCall、KakaMemberCenter、KakaNativeRooms、KakaNativeStudio、KakaServiceBridge |
| 更新我的资料 | POST | `/_v2/user/update` | `userUpdate` | `countryId`、`nickname`、`signature`、`gender`、`birthday`、`icon` | KakaAvatarUpload、KakaServiceBridge |
| OSS 直传签名(头像/图片) | POST | `/_v2/user/ossParam` | `userOssParam` | 无 | KakaAvatarUpload |
| 关系列表(关注/粉丝/朋友) | POST | `/_v2/user/relations` | `userRelations` | `currentPage`、`pageSize`、`type*` | KakaMemberCenter、KakaNativeStore、KakaServiceBridge |
| 关注/取消关注/拉黑 | POST | `/_v2/user/followUser` | `userFollowUser` | `followUserId*`、`followType*` | KakaServiceBridge |
| 关注中在线主播(消息页直播栏) | POST | `/_v2/user/follow/anchors-online` | `userFollowAnchorsOnline` | 无 | KakaMemberCenter |
| 客服账号列表 | POST | `/_v2/user/customer-service` | `userCustomerService` | 无 | KakaRoomChat |
| 客服常见问题 | POST | `/_v2/user/customer/problems` | `userCustomerProblems` | 无 | KakaServiceBridge |
| 等级详情(成长值+阶梯) | POST | `/_v2/user/levelInfo` | `userLevelInfo` | 无 | KakaCommerce |
| 用户/主播个人名片 | POST | `/_v2/user/personalCard` | `userPersonalCard` | `userId*` | KakaRoomActivity、KakaRoomChat、KakaServiceBridge |
| 获取用户任务列表 | POST | `/_v2/task/list` | `taskList` | 无 | KakaMemberCenter |
| 领取用户任务奖励 | POST | `/_v2/task/claim` | `taskClaim` | `taskCode*` | KakaMemberCenter |
| 获取关注中直播主播 | POST | `/_v2/user/follow/anchors-live` | `userFollowAnchorsLive` | `currentPage`、`pageSize` | KakaNativeRooms |
| 拉黑用户 | POST | `/_v2/user/block/add` | `userBlockAdd` | `userId`、`yxAccid`、`type` | KakaRoomChat |
| 解除拉黑 | POST | `/_v2/user/block/remove` | `userBlockRemove` | `userId`、`yxAccid`、`type` | KakaRoomChat |
| 我拉黑的用户列表 | POST | `/_v2/user/block/list` | `userBlockList` | `currentPage`、`pageSize` | KakaMemberCenter |
| 我拉黑的用户ID集合 | POST | `/_v2/user/block/ids` | `userBlockIds` | 无 | KakaNativeRooms |
| 对方是否拉黑我(不区分type) | POST | `/_v2/user/block/status` | `userBlockStatus` | `userId`、`yxAccid` | KakaLivePrivateCall |
| 是否被指定主播正式拉黑 | POST | `/_v2/user/block/anchor-check` | `userBlockAnchorCheck` | `userId`、`yxAccid` | KakaLivePrivateCall、KakaRoomChat |
| 我是否拉黑了对方 | POST | `/_v2/user/block/self-check` | `userBlockSelfCheck` | `userId`、`yxAccid` | KakaLivePrivateCall、KakaRoomChat |
| 用户主页详情 | POST | `/_v2/user/profile` | `userProfile` | `userId*` | KakaMemberCenter |
| 个人主页礼物墙(按Tab) | POST | `/_v2/user/giftWall` | `userGiftWall` | `userId*`、`tab*` | KakaMemberCenter |
| 精品包用户主动联系上报 | POST | `/_v2/user/reportContact` | `userReportContact` | `anchorId*`、`messageId*` | KakaRoomChat |
| 勋章穿戴摘要 | POST | `/_v2/user/medal/summary` | `userMedalSummary` | `userId` | KakaMemberCenter |
| 勋章墙列表 | POST | `/_v2/user/medal/wall` | `userMedalWall` | `userId` | KakaMemberCenter |
| 勋章系列详情 | POST | `/_v2/user/medal/detail` | `userMedalDetail` | `userId`、`seriesId*` | KakaMemberCenter |
| 本人勋章任务进度 | POST | `/_v2/user/medal/progress` | `userMedalProgress` | `seriesId*` | KakaMemberCenter |
| 佩戴勋章 | POST | `/_v2/user/medal/wear/equip` | `userMedalWearEquip` | `userMedalId*`、`slotNo*` | KakaMemberCenter |
| 卸下勋章 | POST | `/_v2/user/medal/wear/unequip` | `userMedalWearUnequip` | `slotNo*` | KakaMemberCenter |
| 替换佩戴勋章 | POST | `/_v2/user/medal/wear/replace` | `userMedalWearReplace` | `userMedalId*`、`slotNo*` | KakaMemberCenter |
| 交换佩戴勋章位置 | POST | `/_v2/user/medal/wear/swap` | `userMedalWearSwap` | `userMedalId*`、`slotNo*` | KakaMemberCenter |
| 邀请活动展示配置 | POST | `/_v2/invite/fission/displayConfig` | `inviteFissionDisplayConfig` | 无 | KakaMemberCenter |
| 本人邀请码和分享内容 | POST | `/_v2/invite/fission/myCode` | `inviteFissionMyCode` | 无 | KakaMemberCenter |
| 我的邀请奖励和近七天记录 | POST | `/_v2/invite/fission/myInvitees` | `inviteFissionMyInvitees` | 无 | KakaMemberCenter |
| 邀请奖励滚动播报 | POST | `/_v2/invite/fission/marquee` | `inviteFissionMarquee` | 无 | KakaMemberCenter |
| 累计邀请奖励排行榜 | POST | `/_v2/invite/fission/leaderboard` | `inviteFissionLeaderboard` | 无 | KakaMemberCenter |
| 邀请码绑定预探测 | POST | `/_v2/invite/fission/bindInfo` | `inviteFissionBindInfo` | 无 | KakaMemberCenter |
| 填写邀请码绑定邀请人 | POST | `/_v2/invite/fission/bind` | `inviteFissionBind` | `inviteCode*` | KakaMemberCenter |
| 用户等级权益详情 | POST | `/_v2/user/level/detail` | `userLevelDetail` | 无 | KakaMemberCenter |
| 领取用户等级权益 | POST | `/_v2/user/level/benefit/claim` | `userLevelBenefitClaim` | `userLevel*`、`benefitType*`、`propId*` | KakaMemberCenter |
| 设置来电勿扰 | POST | `/_v2/user/disturb` | `userDisturb` | `searchValue*` | KakaMemberCenter |
| 发送账号绑定验证码 | POST | `/_v2/user/account/info/send` | `userAccountInfoSend` | `accountName*`、`accountType*`、`areaCode` | KakaNativeStudio |
| 提交账号绑定 | POST | `/_v2/user/account/info/bind` | `userAccountInfoBind` | `accountName*`、`accountType*`、`areaCode`、`code*` | KakaNativeStudio |
| VIP 特权 + 当前状态 | POST | `/_v2/vip/info` | `vipInfo` | 无 | KakaMemberCenter |
| 获取VIP支付模板 | POST | `/_v2/vip/packages` | `vipPackages` | 无 | KakaMemberCenter |
| VIP首购弹窗信息 | POST | `/_v2/vip/firstPurchase/popup` | `vipFirstPurchasePopup` | 无 | KakaMemberCenter |
| 查询钻石消费明细 | POST | `/_v2/wallet/diamond/flow/list` | `walletDiamondFlowList` | `pageNum*`、`pageSize*` | KakaMemberCenter |
