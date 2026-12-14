# Kaka

Kaka 是全英文 iPhone 说唱交流应用。客户端使用真实邮箱账号、直播与语音房目录、原生实时通道及 StoreKit。设备保留当前已验证账号的房间书签、私人笔记和词谱草稿。

## 工程入口

- 用 Xcode 27.1 或兼容版本打开 `ios/Kaka.xcworkspace`，选择 Kaka Scheme。物理设备构建使用项目现有的开发签名配置。
- `SceneDelegate.swift` 用 UIKit 建立窗口，SwiftUI 实现账号、直播、语音、词谱和个人页。iOS 26 及以上的底栏和主操作使用系统 Liquid Glass。
- 首次配置依赖时，在仓库根目录运行 `bundle install`，然后执行 `bundle exec pod install --project-directory=ios`。CocoaPods 负责 Agora 和 NIM 依赖。
- Xcode 从 `ios/Kaka/images/controls` 收录线性控件图标，从 `ios/Kaka/Images.xcassets` 收录 App Icon 和原生图像资源，并直接收录 LaunchScreen。

## 服务配置

本机配置放在被 Git 忽略的 `ios/Kaka/KakaService.private.json`。写入 `origin`、`appId` 和网关要求的 `aesKey`、`aesIv` 后，Xcode 将它加入原生资源。可选字段有 `termsURL`、`privacyURL`、语音心跳用的 `socketAesKey`、以及部署在同一网关的词谱 `versePath`。应用身份继续使用 Kaka 的 Bundle ID。部署时确认所有配置和协议属于实际运营环境，供应商私有模型密钥只放服务端。

- [后端覆盖和联调验收](docs/BACKEND_COVERAGE.md)

### 本机写词

未配置 `versePath` 时，Debug 模拟器可以直接使用个人 Groq 密钥。Mac 登录钥匙串内的项目名为 `Kaka Verse - Groq`，账户为 `GROQ_API_KEY`。密钥不要填进工程配置或 Xcode Scheme。

1. 在 Xcode 里运行新版 Kaka Debug，登录自己的账号。只保留一个已启动的模拟器。
2. 保存草稿、结束通话后，双击 [EnableKakaGroq.command](tools/EnableKakaGroq.command)，按回车重新打开 Kaka。若 macOS 请求钥匙串权限，确认是上述项目后允许本次读取。
3. 在这次启动中生成一次歌词。App 将密钥保存到该模拟器中当前账号的钥匙串，以后可从 Xcode 正常启动。更换模拟器、账号或轮换密钥后需要重新导入。

生成时，主题、节拍、风格、小节数和韵式会发送给 Groq。请求不含 Kaka 登录凭据、房间 ID 或其他草稿。真机和 Release 构建仅使用已配置的网关。已配置网关时，模拟器也只使用网关。

## 项目文档

- [产品范围](docs/DEVELOPMENT_REQUIREMENTS.md)
- [技术版本](docs/TECH_STACK.md)
- [视觉与 Duo](docs/UI_DESIGN_FUSION.md)
- [素材](docs/MEDIA_INVENTORY.md) · [资源大小](docs/SIZE_BUDGET.md)

真实服务的源码、依赖和资源与 iOS 编译、设备媒体、账号权限及沙盒结算属于不同验收项。
