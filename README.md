# Kaka

Kaka 是全英文 iPhone 说唱交流应用。客户端支持设备、Apple 和邮箱登录，提供直播与语音房目录、原生实时通道及 StoreKit。设备保留当前已验证账号的房间书签、私人笔记和词谱草稿。

## 工程入口

- 双击根目录的 [Open Kaka.command](Open%20Kaka.command)，或用 Xcode 打开 [ios/Kaka.xcworkspace](ios/Kaka.xcworkspace)，选择 Kaka Scheme。建议使用 Xcode 27.1 或兼容版本。物理设备构建使用项目现有的开发签名配置。
- 如果看到 `Library 'Pods-Kaka' not found`，先关闭单独打开的 `Kaka.xcodeproj` 窗口，再打开上面的工作区。工作区同时加载 Kaka 和 Pods 两个工程，Xcode 才能在链接前构建 `libPods-Kaka.a`。
- `SceneDelegate.swift` 用 UIKit 建立窗口，SwiftUI 实现账号、直播、语音、词谱和个人页。iOS 26 及以上的底栏和主操作使用系统 Liquid Glass。
- 首次配置依赖时，在仓库根目录运行 `bundle install`，然后执行 `bundle exec pod install --project-directory=ios`。CocoaPods 负责 Agora 和 NIM 依赖。
- Xcode 从 `ios/Kaka/images/controls` 收录线性控件图标，从 `ios/Kaka/Images.xcassets` 收录 App Icon 和原生图像资源，并直接收录 LaunchScreen。

## 服务配置

本机配置放在被 Git 忽略的 `ios/Kaka/KakaService.private.json`。写入 `origin`、`appId` 和网关要求的 `aesKey`、`aesIv` 后，Xcode 将它加入原生资源。为登录页配置 `termsURL` 和 `privacyURL` 两个 HTTPS 链接，也可在 Info.plist 中提供 `KakaTermsURL` 和 `KakaPrivacyURL`。语音心跳可配置 `socketAesKey`。应用身份继续使用 Kaka 的 Bundle ID。部署时确认所有配置和协议属于实际运营环境。

- [后端覆盖和联调验收](docs/BACKEND_COVERAGE.md)

### 登录与写词

勾选协议后点 Sign in to Kaka 可用设备号登录。其他入口提供 Apple、邮箱密码（新邮箱会注册）和快速登录。手机号验证码用于绑定。不同登录方式可能对应不同账号，不自动合并数据。快速登录的凭证换取方式需联调。详见[后端能力核对](docs/BACKEND_COVERAGE.md)和[接口清单](docs/V2_REQUESTS.md)。

Debug 和 Release 都由 [iOS 写词模块](ios/Kaka/KakaGroqVerse.swift) 直接调用 Groq 的 `openai/gpt-oss-20b`，无需单独部署写词服务。发给模型的内容限于生成指令和主题、节拍、风格、小节数、韵式。房间关联、其他草稿和 Kaka 账号信息保留在本机。

在构建 Mac 上，使用“钥匙串访问”保存通用密码，名称为 `Kaka Verse - Groq`，账户为 `GROQ_API_KEY`，密码为 Kaka 专用的 Groq 密钥。[Xcode 构建脚本](ios/scripts/provision-services.sh) 读取该条目并写入构建产物。用户无需输入密钥。钥匙串不可读或密钥格式错误时，构建会发出警告，该版本无法生成歌词，已有草稿仍可编辑。

**发布风险**　安装包中包含可提取的共享密钥。持有者可能绕过 App 的请求限制并占用项目额度。建议使用独立项目并限制可用模型和消费额度。更换密钥后需重新构建和分发，撤销旧密钥会影响旧版写词。详见 [Groq 密钥安全指引](https://console.groq.com/docs/production-readiness/security-onboarding)。

## 项目文档

- [产品范围](docs/DEVELOPMENT_REQUIREMENTS.md)
- [技术版本](docs/TECH_STACK.md)
- [视觉与 Duo](docs/UI_DESIGN_FUSION.md)
- [素材](docs/MEDIA_INVENTORY.md) · [资源大小](docs/SIZE_BUDGET.md)

真实服务的源码、依赖和资源与 iOS 编译、设备媒体、账号权限及沙盒结算属于不同验收项。
