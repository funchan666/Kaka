# Kaka Party v2 接口对照

依据 `openapi-12211335-20261214_164036.html` 的 `party` 分组和 iOS 调用点整理。该栏共 159 条 POST 路径，现有客户端使用 60 条，另有 99 条未启用。RTC 用户凭证在该栏目之外。下表记录源码调用范围，未经过线上联调。

## 网关与业务约定

- 使用 Kaka 的主网关、`appId`、`deviceNo`、`appVersion` 和当前 Bearer 会话。按原始路径、原始字段发送 JSON，响应沿用 `code = 0` 和 `result`。写操作返回布尔值 `false` 时按失败处理。不要将文档示例应用的混淆名称或凭证用于 Kaka。
- 直播间的观众只可向主播发起一对一私 Call。公开直播流保持观看模式。上下麦、麦位审批和发布语音仅在 Party 语音位开放。
- Party 频道取自 `room/enter` 的 `agoraChannelId`。入房与续签使用 `POST /_v2/discover/rtc/user-token` 的 `uid` 和 `rtcToken`。退出时携带房间 ID、麦序及云信聊天室 ID。
- 普通目录首屏发送 `version = v2`，翻页带上快照 `snapshotId` 和上一页末行的 `score` 作为 `offset`。最近、关注和成员列表各自沿用上页末行的时间游标。`total` 只表示当页数量。
- 房锁状态用于展示，是否预先询问密码以 `needPassword` 为准。服务端返回 `10006` 时要求输入或重试，`10025` 表示密码尝试已锁定。
- 客户端仅展示可用入口。礼物按真实接收人、礼物架与扣费结果处理，音乐由服务端云播放器播放。

## 现有调用

按 Swift 调用文件分组。列出文档要求的顶层请求字段，省略可选字段和公共请求头。排麦列表同时用于媒体状态同步和房管审核。

### [KakaServiceBridge.swift](../ios/Kaka/KakaServiceBridge.swift)（40）

| 功能 | POST 路径 | 文档必填字段 |
| --- | --- | --- |
| 语音房语言列表 | `/_v2/party/room/language/list` | 无 |
| 语音房类型列表 | `/_v2/party/room/getRoomTypeList` | 无 |
| 语音房麦位模板列表 | `/_v2/party/room/getRoomTempList` | `type` |
| 创房条件 | `/_v2/party/room/getCreateRoomConditions` | 无 |
| 语音房一键发送词条 | `/_v2/party/room/getQuickPhrases` | 无 |
| 语音房公告 | `/_v2/party/room/getAnnouncement` | `roomId` |
| 语音房排麦队列 | `/_v2/party/seat/getQueueSeatList` | `roomId` |
| 魅力榜 | `/_v2/party/room/rank/getCharmRanks` | `rankType` |
| 用户财富榜 | `/_v2/party/room/rank/getUserRichRanks` | `rankType` |
| Party 财富榜 | `/_v2/party/room/rank/getPartyRichRanks` | `rankType` |
| 房间贡献榜 | `/_v2/party/room/rank/getContributionRanks` | `rankType`、`roomId` |
| 房间榜 | `/_v2/party/room/rank/getRoomRanks` | `rankType` |
| 房间荣誉榜 | `/_v2/party/room/rank/getHonorRanks` | `rankType`、`roomId` |
| 语音房列表 | `/_v2/party/room/list` | 无 |
| 最近进入的语音房 | `/_v2/party/room/recent/list` | 无 |
| 关注的人的语音房 | `/_v2/party/room/followed/list` | 无 |
| 我的语音房 | `/_v2/party/room/getMyRoomAndFamilyInfo` | 无 |
| 首页Banner | `/_v2/party/room/homeBanner/list` | 无 |
| 语音房在线列表 | `/_v2/party/room/getViewers` | `roomId` |
| 语音房推荐邀请列表 | `/_v2/party/room/getRecommendInviteList` | `roomId` |
| 语音房资料卡 | `/_v2/party/room/getRoomInfoCard` | `userId` |
| 语音房踢出黑名单 | `/_v2/party/room/getKickOutBlacklist` | `roomId` |
| 语音房背景图（V2） | `/_v2/party/room/v2/getBgImages` | 无 |
| 解除踢出拉黑 | `/_v2/party/room/removeKickOutBlacklist` | `roomId`、`targetUserId` |
| 修改语音房公告 | `/_v2/party/room/editAnnouncement` | `roomId` |
| 设置语音房背景图 | `/_v2/party/room/setBgImages` | `roomId`、`bgImgId` |
| 邀请进语音房 | `/_v2/party/room/inviteUserRoom` | `inviteYxAccIds`、`roomId` |
| 创建语音房 | `/_v2/party/room/create` | `roomName`、`greetingMessage`、`roomLanguage` |
| 修改语音房资料 | `/_v2/party/room/updateRoom` | `roomId` |
| 语音房锁房/解锁 | `/_v2/party/room/lockRoom` | `roomId`、`lockRoomFlag` |
| 修改申请上麦开关 | `/_v2/party/room/updateOnSeatEnable` | `roomId`、`enable` |
| 关闭接待位 | `/_v2/party/seat/closeHostSeat` | `roomId`、`yxRoomId` |
| 锁定或解锁麦位 | `/_v2/party/seat/lockSeat` | `roomId`、`seatIndex`、`yxRoomId`、`operatorType` |
| 拒绝排麦申请 | `/_v2/party/seat/refuseQueueSeat` | `roomId`、`targetUserId`、`yxRoomId` |
| 同意上麦申请 | `/_v2/party/seat/agreeSeat` | `roomId`、`seatIndex`、`targetUserId`、`operatorType`、`yxRoomId` |
| 将成员移下麦 | `/_v2/party/seat/holdSeat` | `roomId`、`seatIndex`、`targetUserId`、`operatorType`、`yxRoomId` |
| 禁用或解禁麦克风 | `/_v2/party/seat/prohibitSeat` | `roomId`、`seatIndex`、`yxRoomId`、`operatorType` |
| 将用户踢出语音房间 | `/_v2/party/room/kickOutRoom` | `roomId`、`seatIndex`、`targetUserId`、`yxRoomId` |
| 设置或撤销语音房管 | `/_v2/party/room/setAdmin` | `roomId`、`userId`、`operationType` |
| 设置接待位 | `/_v2/party/seat/setHostSeat` | `roomId`、`seatIndex`、`yxRoomId` |

### [KakaRealtimeMedia.swift](../ios/Kaka/KakaRealtimeMedia.swift)（10）

| 功能 | POST 路径 | 文档必填字段 |
| --- | --- | --- |
| 语音房麦位列表 | `/_v2/party/seat/list` | `roomId` |
| 语音房当前背景图 | `/_v2/party/room/getRoomBgImage` | `roomId` |
| 放弃排麦申请 | `/_v2/party/seat/giveUpQueueSeat` | `roomId`、`yxRoomId` |
| 下麦 | `/_v2/party/seat/downSeat` | `roomId`、`seatIndex`、`yxRoomId` |
| 申请上麦 | `/_v2/party/seat/onSeat` | `roomId`、`seatIndex`、`yxRoomId` |
| 更新麦位媒体开关 | `/_v2/party/seat/updateMedia` | `roomId`、`seatIndex`、`type`、`enable`、`yxRoomId` |
| 进入语音房间 | `/_v2/party/room/enter` | `roomId` |
| 退出语音房间 | `/_v2/party/room/exitRoom` | `roomId`、`seatIndex`、`yxRoomId` |
| 切换麦位 | `/_v2/party/seat/exchangeSeat` | `roomId`、`seatIndex`、`yxRoomId`、`operatorType`、`seatType`、`roomTempId` |
| 切换房间模板 | `/_v2/party/seat/switchRoomTemp` | `roomId`、`yxRoomId`、`roomTempId` |

### [KakaVoiceRoomMusic.swift](../ios/Kaka/KakaVoiceRoomMusic.swift)（7）

| 功能 | POST 路径 | 文档必填字段 |
| --- | --- | --- |
| 语音房音乐列表 | `/_v2/party/music/list` | `musicType` |
| 语音房音乐设置 | `/_v2/party/music/settings` | `roomId` |
| 收藏/取消收藏音乐 | `/_v2/party/music/like` | `songId`、`type` |
| 上传本地音乐 | `/_v2/party/music/uploadLocalMusic` | `roomId`、`musicList` |
| 播放/暂停音乐 | `/_v2/party/music/play` | `roomId`、`actionType` |
| 修改音乐播放设置 | `/_v2/party/music/update` | `roomId` |
| 开启/关闭音乐 | `/_v2/party/music/enableMusic` | `roomId`、`isEnable`、`yxRoomId` |

### [KakaRoomChat.swift](../ios/Kaka/KakaRoomChat.swift)（1）

| 功能 | POST 路径 | 文档必填字段 |
| --- | --- | --- |
| 语音房表情 | `/_v2/party/room/getPartyRoomEmojis` | 无 |

### [KakaLiveGifts.swift](../ios/Kaka/KakaLiveGifts.swift)（2）

| 功能 | POST 路径 | 文档必填字段 |
| --- | --- | --- |
| 礼物架 | `/_v2/party/gift/getPartyRoomGift` | 无 |
| 语音房送礼 | `/_v2/party/gift/sendGift` | `yxAccidList`、`giftId`、`num`、`roomId` |

## 本次未启用

以下接口在文档中有定义。旧背景列表已有 v2 替代，视频麦位邀请、游戏、付费玩法、活动创建和其他独立业务没有随现有语音房迁移开通。此清单不代表需要后端补接口。

| 路径前缀 | 未使用的相对路径 |
| --- | --- |
| `/_v2/activity/` | `getActivityById` |
| `/_v2/club/` | `apply`、`card`、`exit/request`、`memberCard`、`members`、`myApplications`、`task/panel` |
| `/_v2/gameRetention/` | `claim`、`claimAll`、`go`、`heartbeat`、`panel`、`rank` |
| `/_v2/gem/` | `exchange/record`、`exchangeDiamond` |
| `/_v2/item/` | `markRead`、`ops`、`page`、`redDot` |
| `/_v2/itemShop/` | `detail`、`getItem`、`purchase` |
| `/_v2/leaderboard/` | `getRealTimeRanking`、`getUserRanking` |
| `/_v2/mount/` | `quick/config` |
| `/_v2/party/battle/` | `applications`、`approveApply`、`forceEnd`、`settlement`、`start`、`startNow`、`state`、`templates` |
| `/_v2/party/bullet/` | `config`、`send` |
| `/_v2/party/event/` | `cancel`、`create`、`createConfig`、`detail`、`edit`、`list`、`my/created`、`my/subscribed`、`share`、`subscribe`、`unsubscribe` |
| `/_v2/party/gift/` | `quickGiftList`、`sendGiftFromBackpack` |
| `/_v2/party/luckyNumber/` | `generate`、`getConfig`、`history`、`saveConfig` |
| `/_v2/party/megaJackpot/` | `buyTicket`、`detail`、`leave`、`result`、`rewardConfirm`、`roomState` |
| `/_v2/party/msg/` | `delete` |
| `/_v2/party/music/` | `removeLocalMusic` |
| `/_v2/party/program/` | `create`、`delete`、`list`、`performers`、`read`、`setEnabled`、`sponsorStatus`、`update`、`want` |
| `/_v2/party/room/` | `game/change`、`game/close`、`game/list`、`game/start`、`game/status`、`getBgImages`、`getFollowInfoList`、`getPartyBaseConfig`、`getPartyCallGiftList`、`getRulePageConfigByAct`、`getUserTaskPopInfo`、`openEffect`、`rank/getTop3RanksAvatar`、`top1/roomId` |
| `/_v2/party/seat/` | `inviteOnSeat`、`respondInvite` |
| `/_v2/party/superWheel/` | `bet`、`config`、`join`、`open`、`state` |
| `/_v2/party/user/` | `get`、`privilegeList`、`vehicleCard`、`wearMedal` |
| `/_v2/vehicle/` | `markRead`、`unread`、`wall` |
| `/_v2/weeklyStar/` | `giftRack` |
