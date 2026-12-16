# 原生应用素材

iOS 主屏幕与官网使用[用户提供的 Vava 图标原图](../assets/brand/vava-logo-original.png)。系统与 SwiftUI 启动层共用[背景](../ios/Kaka/VavaMicSky.jpg)和[手写字标](../ios/Kaka/VavaWordmark.png)，两份图片独立打包。日常操作使用 [controls](../ios/Kaka/images/controls) 的原创线性图标，远程头像、封面和礼物保留原色。

两张原创图集与[生成提示词和切片顺序](../assets/navigation/line-icons.json)保存在 [assets/navigation](../assets/navigation)。Xcode 通过 App Artwork 文件夹引用收录切片。

[启动、欢迎与登录图的编辑记录](../assets/brand/vava-entry-prompts.json)包含原图、提示词和交付路径。[手写字标原图](../ios/Kaka/VavaWordmark.png)用于启动、欢迎、登录、直播首页、语音房大厅与应用内加载提示。

## 个人页与弹窗

个人页采用四张原创唱片封套风格插图，见[生成提示词与文件路径](../assets/brand/vava-profile-prompts.json)。应用通过 [Images.xcassets](../ios/Kaka/Images.xcassets) 加载独立图片。旧版[八张素材预览](../assets/brand/vava-mixtape-preview.jpg)和[切片记录](../assets/brand/vava-mixtape-prompts.json)仍可用于查阅其他弹窗的素材。

| 图片 | 尺寸 | 用途 |
| --- | --- | --- |
| [VavaDaybreak](../ios/Kaka/Images.xcassets/VavaDaybreak.imageset/VavaDaybreak.jpg) | 1440 × 720 | 个人页通栏封面，云层、城市与黑胶唱片 |
| [VavaFriends](../ios/Kaka/Images.xcassets/VavaFriends.imageset/VavaFriends.jpg) | 840 × 420 | 社区入口，对话气泡 |
| [VavaCrystal](../ios/Kaka/Images.xcassets/VavaCrystal.imageset/VavaCrystal.jpg) | 840 × 420 | 钱包入口，零钱与紫色钱包 |
| [VavaFreestyleBeat](../ios/Kaka/Images.xcassets/VavaFreestyleBeat.imageset/VavaFreestyleBeat.jpg) | 1260 × 420 | 即兴练习入口，节拍图 |
| `VavaFreestyleMic` | 1254 × 412 | 主播资料中的 Party 房间入口 |
| `VavaVinyl` | 1254 × 415 | 主播直播入口、直播与房间音乐页 |
| `VavaRipple` | 1254 × 412 | 钱包余额、即兴练习与接词 |

## 消息页

消息页区分暂无会话和未读已清空两种状态。[早期插图记录](../assets/brand/vava-inbox-prompts.json)中的首条消息插图已更换。搜索和分页沿用原有的线性图标。

| 图片 | 尺寸 | 用途 |
| --- | --- | --- |
| [VavaFirstMessage](../ios/Kaka/Images.xcassets/VavaFirstMessage.imageset/VavaFirstMessage.jpg) | 1190 × 529 | 暂无会话时展示三位朋友在日落时分享语音的原创插图 |
| [VavaCaughtUp](../ios/Kaka/Images.xcassets/VavaCaughtUp.imageset/VavaCaughtUp.png) | 480 × 320 | 无未读消息，燕子停在拆开的信封上，透明底 |

## 资产目录与直接打包的启动图像

| 资源 | 尺寸 | 用途 |
| --- | --- | --- |
| `AppIcon` | 40 至 1024 像素 | iOS 主屏幕图标 |
| `VavaWordmark.png` | 900 × 300 | 启动及加载动画，欢迎、登录、直播和语音房页头 |
| `WelcomeFriends` | 887 × 1774 | 欢迎页，晴空下戴耳机的朋友与同伴 |
| `LoginTogether` | 887 × 1774 | 登录选择和邮箱表单，两位朋友在户外球场用手麦即兴接词 |
| `HostConversation` | 1536 × 1024 | 旧消息页的海边咖啡馆合照，动态页仍在使用 |
| `WritingSession` | 1536 × 1024 | 写词练习的多人合影 |
| `SocialCover` | 1774 × 887 | 主播资料缺少房间封面时的海边合影 |
| `VavaMicSky.jpg` | 911 × 1727 | 启动页和会话恢复界面的麦克风与浅蓝飘带 |
| `VavaSky.jpg` | 911 × 1727 | 应用背景的浅蓝飘带 |
| `VavaGem` | 540 × 540 | 钱包余额、语音房内充值和起始档位 |
| `VavaGemPair`、`VavaGemTrio` | 216 × 138、216 × 164 | 充值档位的双钻和三钻 |
| `VavaGemCluster`、`VavaGemPile` | 216 × 123、216 × 150 | 较高档位的钻石组合 |

其余生成原图保存在项目的素材源目录。房间封面和头像优先使用服务端提供的数据。直播媒体由 Agora 传输，语音房节拍声由应用生成。
