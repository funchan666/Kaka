# 原生应用素材

iOS 主屏幕与官网使用[用户提供的 Vava 图标原图](../assets/brand/vava-logo-original.png)。系统与 SwiftUI 启动层共用[背景](../ios/Kaka/VavaMicSky.jpg)和[手写字标](../ios/Kaka/VavaWordmark.png)，两份图片独立打包。日常操作使用 [controls](../ios/Kaka/images/controls) 的原创线性图标，远程头像、封面和礼物保留原色。

两张原创图集与[生成提示词和切片顺序](../assets/navigation/line-icons.json)保存在 [assets/navigation](../assets/navigation)。Xcode 通过 App Artwork 文件夹引用收录切片。

[早期品牌素材](../assets/brand/entry-prompts.json)记录了演出照片和原有单色字标。[启动、欢迎与登录图的编辑记录](../assets/brand/vava-entry-prompts.json)包含原图、提示词和交付路径。[手写字标原图](../assets/brand/archive/VavaWordmark.png)用于启动、欢迎、登录、直播首页、语音房大厅与应用内加载提示。

## 个人页与弹窗

个人页采用四张原创唱片封套风格插图，见[生成提示词与文件路径](../assets/brand/vava-profile-prompts.json)。应用通过 [Images.xcassets](../ios/Kaka/Images.xcassets) 加载独立图片。旧版[八张素材预览](../assets/brand/vava-mixtape-preview.jpg)和[切片记录](../assets/brand/vava-mixtape-prompts.json)仍可用于查阅其他弹窗的素材。

| 图片 | 尺寸 | 用途 |
| --- | --- | --- |
| [VavaDaybreak](../ios/Kaka/Images.xcassets/VavaDaybreak.imageset/VavaDaybreak.jpg) | 1440 × 720 | 个人页通栏封面，云层、城市与黑胶唱片 |
| [VavaFriends](../ios/Kaka/Images.xcassets/VavaFriends.imageset/VavaFriends.jpg) | 840 × 420 | 社区入口，对话气泡 |
| [VavaCrystal](../ios/Kaka/Images.xcassets/VavaCrystal.imageset/VavaCrystal.jpg) | 840 × 420 | 钱包入口，零钱与紫色钱包 |
| [VavaFreestyleBeat](../ios/Kaka/Images.xcassets/VavaFreestyleBeat.imageset/VavaFreestyleBeat.jpg) | 1260 × 420 | 即兴练习入口，节拍图 |
| `VavaFreestyleMic` | 1254 × 412 | 主播资料中的 Party 房间入口 |
| `VavaVinyl`、`VavaParcel` | 各 1254 × 415 | 唱片图用于主播直播入口和房间音乐页。原礼物横幅已从通用导航栏移除 |
| `VavaRipple` | 1254 × 412 | 钱包余额、即兴练习与接词 |
| `VavaPrism` | 1254 × 415 | 写词、动态与创作工具 |

## 消息页

两张[原创插图的提示词和资源路径](../assets/brand/vava-inbox-prompts.json)对应不同的会话状态。搜索和分页沿用原有的线性图标。

| 图片 | 尺寸 | 用途 |
| --- | --- | --- |
| [VavaFirstMessage](../ios/Kaka/Images.xcassets/VavaFirstMessage.imageset/VavaFirstMessage.jpg) | 1190 × 529 | 暂无会话时展示三位朋友在日落时分享语音的原创插图 |
| [VavaCaughtUp](../ios/Kaka/Images.xcassets/VavaCaughtUp.imageset/VavaCaughtUp.png) | 480 × 320 | 无未读消息，燕子停在拆开的信封上，透明底 |

## 历史资源

下表记录旧版用途。日常页面已停用旧版插图与立体按钮，原文件仍在工作区。App Artwork 只收录 controls 子目录，资产目录中的旧资源单独保留。旧版生成记录见 [image-prompts.json](../assets/brand/image-prompts.json) 和 [original-asset-plan.json](../assets/brand/original-asset-plan.json)。

| 图片 | 尺寸 | 用途 |
| --- | --- | --- |
| `entry-cypher-portrait.jpg` | 899 × 1750 | 欢迎页的说唱人物照，构图保留脸部和麦克风 |
| `entry-reunion.jpg` | 1448 × 1086 | 登录页的卡座合照 |
| `entry-writing-table.jpg` | 1448 × 1086 | 注册页的一起写词场景 |
| `live-deck.jpg` | 1320 × 880 | 小场地演出照，作为直播精选和常规房间的备用封面 |
| `voice-deck.jpg` | 1320 × 880 | 冷蓝录音台，供快速练习与语音房空状态使用 |
| `stage.jpg` | 960 × 1440 | 直播场景的备用舞台图 |
| `voice.jpg` | 1000 × 1500 | 语音房的备用排练台图 |
| `notebook.jpg` | 1000 × 1500 | 写词灵感卡的备用图 |
| `member-mark.jpg` | 384 × 384 | 资料页和房间内的备用头像 |
| `room-watch.png`、`room-listen.png`、`room-write.png` | 各 128 × 128 | 观看、监听、排练和写词入口 |
| `action-bookmark.png`、`action-check.png`、`action-close.png`、`action-delete.png`、`action-edit.png`、`action-forward.png`、`action-play.png`、`action-seat.png`、`action-stop.png` | 各 96 × 96 | 收藏、确认、关闭、删除、编辑、进入、播放、入座和停止 |

## 资产目录与直接打包的启动图像

| 资源 | 尺寸 | 用途 |
| --- | --- | --- |
| `AppIcon` | 40 至 1024 像素 | iOS 主屏幕图标 |
| `VavaBrand` | 480 × 480 | 保留素材，与官网及协议页同图，原生界面不展示 |
| `VavaWordmark.png` | 900 × 300 | 启动及加载动画，欢迎、登录、直播和语音房页头 |
| `WelcomeFriends` | 887 × 1774 | 欢迎页，晴空下戴耳机的朋友与同伴 |
| `LoginTogether` | 887 × 1774 | 登录选择和邮箱表单，两位朋友在户外球场用手麦即兴接词 |
| `HostConversation` | 1536 × 1024 | 旧消息页的海边咖啡馆合照，动态页仍在使用 |
| `WritingSession` | 1536 × 1024 | 写词练习的多人合影 |
| `SocialCover` | 1774 × 887 | 主播资料缺少房间封面时的海边合影 |
| `EntryStage` | 1122 × 1402 | 旧版一键登录页的舞台照片 |
| `VavaMicSky.jpg` | 911 × 1727 | 启动页和会话恢复界面的麦克风与浅蓝飘带 |
| `VavaSky.jpg` | 911 × 1727 | 应用其他页面与钱包的浅蓝飘带 |
| `VavaGem` | 540 × 540 | 钱包余额配图 |
| `Dock-stage`、`Dock-voice`、`Dock-notebook`、`Dock-crate` | 各 84 × 84 | 旧版底栏图标 |
| `WorkspaceStudioLight` | 1440 × 960 | 四个主页面顶部的紫粉录音室光影 |
| `LiveEmptyStage` | 1440 × 600 | 直播列表空状态与首屏加载失败 |
| `VerseSignalStudio` | 1440 × 720 | 写词页开场和生成状态的原创玻璃声波雕塑 |
| `ProfileSignalCover` | 1440 × 720 | 个人页的原创烟紫玻璃唱片封面 |

其余生成原图保存在项目的素材源目录。房间封面和头像优先使用服务端提供的数据。直播媒体由 Agora 传输，语音房节拍声由应用生成。
