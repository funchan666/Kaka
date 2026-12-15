# 静态资源大小

以下为 Kaka 原生 target 中各资源的源文件字节数。

| 资源 | 文件数 | 字节 |
| --- | ---: | ---: |
| 线性控件图标 `images/controls/line-*.png` | 32 | 549,704 |
| `Images.xcassets` 图像 | 20 | 4,341,252 |
| `Images.xcassets` 清单 | 14 | 3,758 |
| `LaunchScreen.storyboard` 与 `PrivacyInfo.xcprivacy` | 2 | 7,913 |
| 合计 | 68 | 4,902,627 |

两张原始图集存放在 `assets/navigation`，应用使用切片。App Artwork 只引用 `ios/Kaka/images/controls`，同级的 56 个旧版文件（3,863,108 字节）已从这一资源引用中移出。

直播媒体走 Agora 实时通道。上表仅统计静态资源源文件。原生代码、第三方 SDK、私有配置、签名、App Thinning、.app 和 IPA 的大小以实际产物为准。包体目标为 50,000,000 字节。
