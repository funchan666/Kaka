# 原生应用素材

iOS 主屏幕与官网使用[用户提供的 Vava 图标原图](../assets/brand/vava-logo-original.png)。系统与 SwiftUI 启动层共用冰蓝背景、双气泡和[手写字标](../ios/Kaka/VavaWordmark.png)。日常操作使用 [controls](../ios/Kaka/images/controls) 的原创线性图标，远程头像、封面和礼物保留原色。

两张原创图集与[生成提示词和切片顺序](../assets/navigation/line-icons.json)保存在 [assets/navigation](../assets/navigation)。Xcode 通过 App Artwork 文件夹引用收录切片。

## 当前原生素材

| 资源 | 像素尺寸 | 用途 |
| --- | --- | --- |
| [AppIcon](../ios/Kaka/Images.xcassets/AppIcon.appiconset) | 40 至 1024 | iOS 主屏幕图标 |
| [VavaBubbles](../ios/Kaka/Images.xcassets/VavaBubbles.imageset/VavaBubbles.png) | 1536 × 1024 | 从 Vava 桌面图标提取并调整的透明双气泡，供启动、直播与 Party 页头及消息初始空状态使用 |
| [VavaWordmark](../ios/Kaka/VavaWordmark.png) | 900 × 300 | 启动、欢迎和邮箱登录、直播与 Party 页头、应用内加载状态 |
| [WelcomeFriends](../ios/Kaka/Images.xcassets/WelcomeFriends.imageset/WelcomeFriends.jpg) | 1122 × 1402 | 欢迎页的球场街拍风场景 |
| [VavaDaybreak](../ios/Kaka/Images.xcassets/VavaDaybreak.imageset/VavaDaybreak.jpg) | 1620 × 648 | 个人页的城市屋顶横幅，无独立封面的成员页也使用此装饰图 |
| [VavaGem](../ios/Kaka/Images.xcassets/VavaGem.imageset) | 540 × 540 | 钱包和房间充值的钻石单位 |

两幅场景图为 Vava 专属生成素材，只用于界面装饰。消息、动态和房间中的人物及内容均按业务数据展示。说唱主题通过声波、写词、节拍和即兴练习呈现。

[旧入口](../assets/brand/vava-entry-prompts.json)、[个人页](../assets/brand/vava-profile-prompts.json)、[消息](../assets/brand/vava-inbox-prompts.json)与[弹窗](../assets/brand/vava-mixtape-prompts.json)的素材记录对应历史设计，文件名可能已移除或复用。

房间封面和头像优先使用服务端提供的数据。直播媒体由 Agora 传输，语音房节拍声由应用生成。
