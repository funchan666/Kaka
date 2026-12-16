# Vava

[产品设计总览（18 个界面）](docs/Vava-产品设计图.jpg) · [个人页、练习与房间弹窗（手机竖版）](docs/Vava-二级页面与弹窗.jpg)

两张图结合已保存的截图、项目原图和新版布局制作，仅作静态设计示意。礼物价格与余额为示例。

Vava 是一款用英语交流的 iPhone 社交应用。用户可以看直播、参加语音派对、发动态、私聊和写词。客户端支持 Apple 登录和邮箱密码登录。设备保留当前已验证账号的房间书签、私人笔记和词谱草稿。

## 工程入口

- 双击根目录的 [Open Kaka.command](Open%20Kaka.command)，或用 Xcode 打开 [ios/Kaka.xcworkspace](ios/Kaka.xcworkspace)，选择 Kaka Scheme。建议使用 Xcode 27.1 或兼容版本。物理设备构建使用项目现有的开发签名配置。
- 如果看到 `Library 'Pods-Kaka' not found`，先关闭单独打开的 `Kaka.xcodeproj` 窗口，再打开上面的工作区。工作区同时加载 Kaka 和 Pods 两个工程，Xcode 才能在链接前构建 `libPods-Kaka.a`。
- `SceneDelegate.swift` 用 UIKit 建立窗口，SwiftUI 提供直播、语音房、动态、消息和个人页五个主入口。动态支持发布图文，也可从写词草稿中选取四句加入正文。写词面板可收起，返回后保留编辑进度。iOS 26 及以上的底栏和主操作使用系统 Liquid Glass。
- 首次配置依赖时，在仓库根目录运行 `bundle install`，然后执行 `bundle exec pod install --project-directory=ios`。CocoaPods 负责 Agora 和 NIM 依赖。
- Xcode 从 `ios/Kaka/images/controls` 收录线性控件图标，从 `ios/Kaka/Images.xcassets` 收录 AppIcon、VavaBrand 和其他原生图像资源。VavaLaunch.storyboard 和 SwiftUI 启动界面共享独立打包的 VavaMicSky.jpg 背景与 VavaWordmark.png 手写字标。

## 服务配置

FL-Vava 使用团队平台的 opiV2 正式配置。Debug 和 Release 使用正式导出中的包名。Apple 登录、推送描述文件、NIM 证书和内购商品必须与该包名匹配。

所有 opiV2 请求经 [Supabase Edge Function](supabase/functions/vava-gateway/index.ts) 转发到 FL-Vava 正式网关。App 发送业务原名，中转负责正式别名、请求加密和响应解密。正式网关 AES、IV 和别名表只放在 Supabase Secrets。部署和更新见[中转说明](supabase/README.md)。

Git 忽略的 `ios/Kaka/KakaService.private.json` 仅提供中转地址 `relayURL`、项目公开键 `publishableKey`、租户标识 `scope`。构建脚本按这三个字段生成资源。切换中转地址不会改变原应用的账号、草稿和订单归属。

登录和冷启动恢复会话时，App 在线获取运行配置以及开放的接口。服务不可用时提示重试，不读取上次配置或切回旧网关。关注关系、最近访问的语音房和用户资料均来自服务端。登录凭证、个人创作、书签、隐藏偏好和未完成的购买仍按账号隔离保留。

进入 Party 时，若当前会话缺少心跳密钥，客户端会立即重新请求 `config/open`，在房间内等待时自动重试。取得同一份配置中的 `socketUrl` 和 16 字节的 `runtimeConfig.socketAesKey` 后，客户端会在当前房间连接心跳。心跳就绪后可申请上麦，无需重启或重新登录。当前正式文档尚未列出该密钥，商城 SAPI 和 HTTP 网关密钥均不参与心跳。

- [后端覆盖和联调验收](docs/BACKEND_COVERAGE.md)

### 官网与协议

[官网](https://kaka-mic.pages.dev/)、[隐私政策](https://kaka-mic.pages.dev/privacy)和[用户协议](https://kaka-mic.pages.dev/terms)共用 `Info.plist` 中的 `KakaWebsiteURL`。登录页和账号设置都通过 [KakaWebPage.swift](ios/Kaka/KakaWebPage.swift) 打开站点。每次进入页面都会发起 HTTPS 请求，失败时显示重试。网站文件独立于 App 资源，协议更新仅需重新部署网站。

Cloudflare Pages 项目为 `kaka-mic`，生产分支为 `main`。从仓库根目录运行 `wrangler pages deploy website/public --project-name=kaka-mic --branch=main` 更新静态站点。仅发布 [website/public](website/public) 目录。`_headers` 禁止缓存，`404.html` 保证错误路径不会返回首页。

### 登录与写词

未登录时从欢迎页点 Step inside 进入登录选择页。勾选协议后可使用 Apple 或邮箱密码登录。新邮箱会注册，手机号验证码用于绑定。不同登录方式可能对应不同账号，不自动合并数据。详见[后端能力核对](docs/BACKEND_COVERAGE.md)和[接口清单](docs/V2_REQUESTS.md)。

Debug 和 Release 都由 [iOS 写词模块](ios/Kaka/KakaGroqVerse.swift) 直接调用 Groq 的 `openai/gpt-oss-20b`，无需单独部署写词服务。发给模型的内容限于生成指令和主题、节拍、风格、小节数、韵式。房间关联、其他草稿和 Vava 账号信息保留在本机。

在构建 Mac 上，使用“钥匙串访问”保存通用密码，名称为 `Kaka Verse - Groq`，账户为 `GROQ_API_KEY`，密码为 Vava 专用的 Groq 密钥。[Xcode 构建脚本](ios/scripts/provision-services.sh) 读取该条目并写入构建产物。用户无需输入密钥。钥匙串不可读或密钥格式错误时，构建会发出警告，该版本无法生成歌词，已有草稿仍可编辑。

**发布风险**　安装包中包含可提取的共享密钥。持有者可能绕过 App 的请求限制并占用项目额度。建议使用独立项目并限制可用模型和消费额度。更换密钥后需重新构建和分发，撤销旧密钥会影响旧版写词。详见 [Groq 密钥安全指引](https://console.groq.com/docs/production-readiness/security-onboarding)。

## 项目文档

- [产品范围](docs/DEVELOPMENT_REQUIREMENTS.md)
- [技术版本](docs/TECH_STACK.md)
- [视觉与 Duo](docs/UI_DESIGN_FUSION.md)
- [素材](docs/MEDIA_INVENTORY.md) · [资源大小](docs/SIZE_BUDGET.md)

真实服务的源码、依赖和资源与 iOS 编译、设备媒体、账号权限及沙盒结算属于不同验收项。
