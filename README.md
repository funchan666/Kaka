# Vava

[最新产品说明图（模拟器截图）](docs/Vava-产品说明图.jpg) · [早期设计总览（18 个界面）](docs/Vava-产品设计图.jpg) · [个人页、练习与房间弹窗（手机竖版）](docs/Vava-二级页面与弹窗.jpg)

产品说明图（3200 × 1800）收录 16 个模拟器画面，包含五个主页面、写词与即兴练习、启动登录、房间菜单、排行榜、动态详情、个人资料、社区和每日奖励。后两张图为早期静态设计示意，礼物价格与余额为示例。

Vava 是一款用英语交流的 iPhone 社交应用。用户可以看直播、参加语音派对、发动态、私聊和写词。客户端支持 Apple 登录和邮箱密码登录。设备保留当前已验证账号的房间书签、私人笔记和词谱草稿。

## 工程入口

- 双击根目录的 [Open Kaka.command](Open%20Kaka.command)，或用 Xcode 打开 [ios/Kaka.xcworkspace](ios/Kaka.xcworkspace)，选择 Kaka Scheme。建议使用 Xcode 27.1 或兼容版本。物理设备构建使用项目现有的开发签名配置。
- 如果看到 `Library 'Pods-Kaka' not found`，先关闭单独打开的 `Kaka.xcodeproj` 窗口，再打开上面的工作区。工作区同时加载 Kaka 和 Pods 两个工程，Xcode 才能在链接前构建 `libPods-Kaka.a`。
- `SceneDelegate.swift` 用 UIKit 建立窗口，SwiftUI 提供直播、语音房、动态、消息和个人页五个主入口。动态支持发布图文，也可从写词草稿中选取四句加入正文。写词面板可收起，返回后保留编辑进度。底栏单独占位，iOS 26 及以上的工具栏和部分操作使用系统 Liquid Glass。
- 首次配置依赖时，在仓库根目录运行 `bundle install`，然后执行 `bundle exec pod install --project-directory=ios`。CocoaPods 负责 Agora 和 NIM 依赖。
- Xcode 从 `ios/Kaka/images/controls` 收录线性控件图标，从 `ios/Kaka/Images.xcassets` 收录 AppIcon 和其他原生图像资源。VavaLaunch.storyboard 和 SwiftUI 启动界面共享冰蓝底色、双气泡和独立打包的 VavaWordmark.png 手写字标。

## 服务配置

FL-Vava 使用团队平台的 opiV2 正式配置。Debug 和 Release 使用正式导出中的包名。Apple 登录、推送描述文件、NIM 证书和内购商品必须与该包名匹配。

所有 opiV2 请求经 [Supabase Edge Function](supabase/functions/vava-gateway/index.ts) 转发到 FL-Vava 正式网关。App 发送业务原名，中转负责正式别名、请求加密和响应解密。正式网关 AES、IV 和别名表只放在 Supabase Secrets。部署和更新见[中转说明](supabase/README.md)。

Git 忽略的 `ios/Kaka/KakaService.private.json` 仅提供中转地址 `relayURL`、项目公开键 `publishableKey`、租户标识 `scope`。构建脚本和客户端均限定 FL-Vava 项目与网关路径。账号、草稿和订单仍按租户隔离。

登录和冷启动恢复会话时，App 在线获取运行配置以及开放的接口。服务不可用时提示重试，不读取上次配置或切回旧网关。关注关系、最近访问的语音房和用户资料均来自服务端。登录凭证、个人创作、书签、隐藏偏好和未完成的购买仍按账号隔离保留。

同一项目的 [vava-relay](supabase/functions/vava-relay/index.ts) 处理写词、OSS 上传、媒体下载、视频播放地址和官网阅读。业务接口仍保存原始媒体链接，下载时才换成中转请求。媒体域名来自服务端 CDN 配置、上传许可和精确白名单。请求失败不会切回直连，也不会用本地备份替代。

进入 Party、续接或重连时，`vava-relay` 核验会话，从同一份 `config/open` 读取 `socketUrl` 和 16 字节的 `socketAesKey`。新版 iOS 只向该项目的 `/presence` 取票和建立 WSS 连接。中转发出房间心跳后才开放上麦申请。密钥未下发或断线时保留收听，自动重试。旧客户端继续使用原有协议。

私信历史只向云信云端查询。关闭 SDK 的会话数据库备份和私聊、聊天室附件自动下载。App 经 Supabase 下载聊天图片与语音。云信消息及其原生附件发送、Agora 实时音视频、Apple 原生流程及依赖原站身份的游戏和活动页保持各自的连接。登录凭证、创作记录与未完成订单按原有契约保留，不作离线响应使用。

- [后端覆盖和联调验收](docs/BACKEND_COVERAGE.md)

### 官网与协议

[官网](https://kaka-mic.pages.dev/)、[隐私政策](https://kaka-mic.pages.dev/privacy)和[用户协议](https://kaka-mic.pages.dev/terms)共用 `Info.plist` 中的 `KakaWebsiteURL`。登录页和账号设置都通过 [KakaWebPage.swift](ios/Kaka/KakaWebPage.swift) 打开站点。每次打开都经过 Supabase 请求官网页面、样式和图片，失败时显示重试。网站文件独立于 App 资源，协议更新仅需重新部署网站。

Cloudflare Pages 项目为 `kaka-mic`，生产分支为 `main`。从仓库根目录运行 `wrangler pages deploy website/public --project-name=kaka-mic --branch=main` 更新静态站点。仅发布 [website/public](website/public) 目录。`_headers` 禁止缓存，`404.html` 保证错误路径不会返回首页。

### 登录与写词

未登录时欢迎页直接提供两种登录方式。勾选协议后可使用 Apple 或邮箱密码登录。新邮箱会注册，手机号验证码用于绑定。不同登录方式可能对应不同账号，不自动合并数据。详见[后端能力核对](docs/BACKEND_COVERAGE.md)和[接口清单](docs/V2_REQUESTS.md)。

Debug 和 Release 共用 [写词中转](supabase/functions/vava-relay/verse.ts)。中转先通过 FL-Vava 验证登录态，再用 `VAVA_GROQ_API_KEY` 调用 Groq 的 `openai/gpt-oss-20b`。只有写词指令、主题、风格、节拍、小节数和韵式传给模型。Vava 账号、房间和其他草稿不会传给 Groq。

[Xcode 构建脚本](ios/scripts/provision-services.sh) 不再读取写词密钥，会清理构建目录中旧版的密钥文件。旧包内曾分发的密钥仍可被提取。更换旧密钥时须考虑旧版写词会受影响。客户端和单个 Edge 实例都有频率限制，全局预算需在服务商侧管理。

## 项目文档

- [产品范围](docs/DEVELOPMENT_REQUIREMENTS.md)
- [技术版本](docs/TECH_STACK.md)
- [视觉与 Duo](docs/UI_DESIGN_FUSION.md)
- [素材](docs/MEDIA_INVENTORY.md) · [资源大小](docs/SIZE_BUDGET.md)

真实服务的源码、依赖和资源与 iOS 编译、设备媒体、账号权限及沙盒结算属于不同验收项。
