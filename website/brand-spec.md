# Vava 官网视觉规范

网页延续 iPhone 登录页的明亮配色。官网用朋友合影和两行标题介绍直播、语音房和创作。协议页聚焦阅读，顶部保留方形 Vava 图标和直达链接，省略大图。所有页面使用英语，公开联系方式仅为 kakahelputimes2222@gmail.com。

## 视觉和交互

- [site.css](public/site.css) 使用浅紫白底 `#f5f6fc`、深色标题 `#1d1a32` 和正文 `#4c4e68`。紫色 `#613ad4` 用于链接和写词练习。隐私政策与使用条款的标题区分别使用天空蓝和浅珊瑚色。
- 正文沿用系统无衬线字体，阅读列最大宽度 43rem。宽屏使用侧边目录，窄屏将目录移至正文上方。页面内容按容器自然增高，允许手势缩放。
- 写词练习使用 [KakaWritingPrompt](../ios/Kaka/KakaPractice.swift) 中的题目和三个提示词。展开题目和跳转目录均可在禁用 JavaScript 时使用。
- 在 App 内，返回和关闭使用 Vava 自有控件图像与原生玻璃材质。网页不重复绘制原生控件，不自动播放媒体或动效。

## 素材来源

| 网页资源 | Vava 项目原图 |
| --- | --- |
| [页头、浏览器标签和主屏幕图标](public/media/vava.png) | [VavaBrand](../ios/Kaka/Images.xcassets/VavaBrand.imageset/vava-logo.png) |
| [首页合影](public/media/friends.webp) | [原版 WelcomeFriends](../assets/brand/archive/WelcomeFriends.jpg) |
| [语音房配图](public/media/room.webp) | [耳机与朋友](../ios/Kaka/Images.xcassets/HostConversation.imageset/entry-reunion.jpg) |
| [写词配图](public/media/writing.webp) | [共同创作](../ios/Kaka/Images.xcassets/WritingSession.imageset/entry-writing-table.jpg) |
