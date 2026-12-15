# Kaka 官网视觉规范

网页延续 iPhone 登录页的舞台海报风格。官网用两行大标题和演出实拍感照片介绍直播、语音房和创作。协议页聚焦阅读，顶部保留字标和直达链接，省略大图。所有页面使用英语，公开联系方式仅为 kakahelputimes2222@gmail.com。

## 视觉和交互

- [site.css](public/site.css) 使用炭黑底 `#0e0f12`、近白标题 `#f8f8fa`、正文 `#ced0d9`。淡紫 `#bab3ff` 强调链接和写词练习，薄荷色 `#66e3cf` 标记章节与键盘焦点。
- 正文沿用系统无衬线字体，阅读列最大宽度 43rem。宽屏使用侧边目录，窄屏将目录移至正文上方。页面内容按容器自然增高，允许手势缩放。
- 写词练习使用 [KakaWritingPrompt](../ios/Kaka/KakaPractice.swift) 中的题目和三个提示词。展开题目和跳转目录均可在禁用 JavaScript 时使用。
- 在 App 内，返回和关闭使用 Kaka 自有控件图像与原生玻璃材质。网页不重复绘制原生控件，不自动播放媒体或动效。

## 素材来源

| 网页资源 | Kaka 项目原图 |
| --- | --- |
| [白色字标](public/media/wordmark.webp) | [KakaWordmark](../ios/Kaka/Images.xcassets/KakaWordmark.imageset/kaka-wordmark.png) |
| [站点图标](public/media/kaka.png) | [KakaBrand](../ios/Kaka/Images.xcassets/KakaBrand.imageset/kaka-logo.png) |
| [演出舞台](public/media/stage.webp) | [EntryStage](../ios/Kaka/Images.xcassets/EntryStage.imageset/entry-stage.png) |
| [语音房配图](public/media/room.webp) | [耳机与朋友](../assets/brand/entry-reunion-original.png) |
| [写词配图](public/media/writing.webp) | [共同创作](../assets/brand/entry-writing-table-original.png) |
