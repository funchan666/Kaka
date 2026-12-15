# 原生应用素材

iOS 主屏幕、应用内品牌位置和官网统一使用[用户提供的 Vava 图标原图](../assets/brand/vava-logo-original.png)。启动背景和原色图标由系统与 SwiftUI 共用。日常操作使用 [controls](../ios/Kaka/images/controls) 的原创线性图标，远程头像、封面和礼物保留原色。

两张原创图集与[生成提示词和切片顺序](../assets/navigation/line-icons.json)保存在 [assets/navigation](../assets/navigation)。Xcode 通过 App Artwork 文件夹引用收录切片。

[早期品牌素材](../assets/brand/entry-prompts.json)记录了演出照片和原有单色字标。[启动、欢迎与登录图的编辑记录](../assets/brand/vava-entry-prompts.json)包含原图、提示词和交付路径。[旧版横向字标](../assets/brand/archive)已移出应用和官网发布目录。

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
| `VavaBrand` | 480 × 480 | 启动、加载、欢迎、登录、直播和语音房页头，官网与协议页同图 |
| `WelcomeFriends` | 887 × 1774 | 欢迎页，晴空下戴耳机的朋友与同伴 |
| `LoginTogether` | 887 × 1774 | 登录选择和邮箱表单，两位朋友在户外球场用手麦即兴接词 |
| `HostConversation` | 1536 × 1024 | 消息页的海边咖啡馆合照 |
| `WritingSession` | 1536 × 1024 | 写词练习的多人合影 |
| `SocialCover` | 1774 × 887 | 个人页，日落时分的海边合影 |
| `EntryStage` | 1122 × 1402 | 旧版一键登录页的舞台照片 |
| `VavaMicSky` | 911 × 1727 | 启动页和会话恢复界面的麦克风与浅蓝飘带 |
| `VavaSky.jpg` | 911 × 1727 | 应用其他页面与钱包的浅蓝飘带 |
| `VavaGem` | 540 × 540 | 钱包余额和钻石档位 |
| `Dock-stage`、`Dock-voice`、`Dock-notebook`、`Dock-crate` | 各 84 × 84 | 旧版底栏图标 |
| `WorkspaceStudioLight` | 1440 × 960 | 四个主页面顶部的紫粉录音室光影 |
| `LiveEmptyStage` | 1440 × 600 | 直播列表空状态与首屏加载失败 |
| `VerseSignalStudio` | 1440 × 720 | 写词页开场和生成状态的原创玻璃声波雕塑 |
| `ProfileSignalCover` | 1440 × 720 | 个人页的原创烟紫玻璃唱片封面 |

其余生成原图保存在项目的素材源目录。房间封面和头像优先使用服务端提供的数据。直播媒体由 Agora 传输，语音房节拍声由应用生成。
