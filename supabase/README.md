# FL-Vava 网关

[项目控制台](https://supabase.com/dashboard/project/jkabpqpnbskzhwchzplu/functions/vava-gateway/details) 管理 `vava-gateway`。iOS 的 `relayURL` 使用该项目的 HTTPS 地址和路径 `/functions/v1/vava-gateway`。项目无需业务数据库或 Supabase Auth 用户表。

## 请求和鉴权

FL-Vava（`47247436`）的 iOS 包名为 `io.vavastudios.cyhpher`。网关精确匹配该包名，并继续接受 `VAVA_TENANT.bundleID` 对应的已有客户端。两者使用相同的租户、路径和会话校验。

客户端向函数发送 JSON POST，`apikey` 使用项目默认公开键。它只标识项目。函数关闭旧式 JWT 校验，校验包名、租户标识和可用路径。用户权限由 FL-Vava 服务核验。登录、刷新、启动及 CDN 配置按各自协议访问，其余路径要求当前用户的 Bearer 凭证。不要在客户端放入管理密钥。

`body` 保留原始 JSON 字符串，避免 JavaScript 对长整数重新编码。中转只访问指定 HTTPS 上游，不跟随重定向，不记录请求或响应内容，不保存会话，不自动重试写操作。启动响应附带应用 ID、上游域名和可用路径。iOS 用域名及应用 ID 核对租户标识，原域名仍用于 H5 来源检查。

## 更新正式配置

以下四项在 [Edge Function Secrets](https://supabase.com/dashboard/project/jkabpqpnbskzhwchzplu/functions/secrets) 中维护。每项分别对 UTF-8 JSON 做 gzip 压缩和标准 Base64 编码。编码只用于传输。更新时在内存中处理，不在仓库、构建产物或日志中保存原值。

| 名称 | JSON 内容 |
| --- | --- |
| `VAVA_TENANT` | `bundleID`、`origin`、字符串 `appId`、`aesKey`、`aesIv`、`scope` 和请求头映射 `headers`。AES 参数各为 16 字节。 |
| `VAVA_ROUTES` | `paths` 为正式路径映射，`available` 为已发布且在 iOS 范围内的原路径数组，`gets` 为 GET 原路径数组。 |
| `VAVA_FIELDS_A`、`VAVA_FIELDS_B` | 业务字段映射按原名排序后分两组，每项为独立 JSON 对象。 |

各映射均从原名指向已发布别名。租户标识为 HTTPS 上游源站地址、一个零字节及应用 ID 依次拼接后计算的 SHA-256 小写十六进制值。源站地址末尾不带斜杠。保持租户标识稳定才能继续关联原账号草稿和未完成订单。

更新时将后台已发布的映射与[业务清单](../docs/V2_REQUESTS.md)核对，检查 Secret 摘要、已部署源码及鉴权设置。当前 iOS 范围含 288 条正式业务路径。网关源码在加载路由表时排除限时优惠、VIP 首购弹窗和代充服务商列表，启动配置与请求校验使用同一份过滤后的清单。客户端的路径限制不能代替后端权限控制。部署后按[联调清单](../docs/BACKEND_COVERAGE.md#联调验收)另行验收。

## 媒体和写词中转

[线上 vava-relay](https://supabase.com/dashboard/project/jkabpqpnbskzhwchzplu/functions/vava-relay/details) 与业务网关使用同一个项目。部署 [index.ts](functions/vava-relay/index.ts) 及同目录的 core、media、verse 三个模块。两项函数均使用自定义鉴权。项目公开键本身不能授权付费写词或上传。

| 路径 | 行为 |
| --- | --- |
| POST /verse | 先在原网关调用 `/_v2/user/info` 验证当前用户。只接受主题、风格、BPM、小节数和韵式。服务端固定模型与输出结构，每个实例每分钟同一身份最多 5 次。供应商鉴权错误不触发 Vava 退出。 |
| POST /upload | 请求体为单行 JSON、换行及二进制文件。校验账号、文件类型与容量，服务端申请 `/_v2/user/ossParam`，生成随机文件名后上传到指定 OSS。图片限 4 MiB，音乐限 10 MiB。返回原站链接，不能把中转票据写回业务字段。 |
| POST /grant | 验证用户后从启动配置、CDN 进包配置和 OSS 许可取得可信来源。上传许可里的 `cdnUrl` 与 `host` 分别核验并登记。返回 15 分钟有效的加密票据。客户端按会话在内存中复用不超过 13 分钟。 |
| POST /media、/play | 只接受有效票据及已允许的 HTTPS 来源。前者直接传输资源，后者签发一小时有效的播放链接。GET 和 HEAD /stream 支持单段 Range 及 HLS 子资源。禁止客户端指定任意代理目标，禁止跟随跳转。 |
| POST /presence | 核验当前会话和十进制房间号，重新读取启动配置。只返回绑定房间、有效期 60 秒的加密票据。缺密钥则返回不可用。 |
| GET /presence | 通过 WebSocket 升级请求头 `apikey` 和 `x-vava-presence` 验证项目与票据。客户端仅能应答当前麦序，中转向上游发送在线状态及房间心跳。 |
| POST /heartbeat | 仅兼容已安装的旧客户端，维持原有签名地址响应。新版不调用。 |
| GET /site/ | 只访问官网三页、样式和指定站点图片。登录前可用。iOS 用独立的 WebKit 资源处理器加载，不携带会话。 |

新增 Secrets 使用原始字符串，无需 gzip。不要在仓库、命令行、日志、网页地址或 App 包内放入私密值。

- `VAVA_GROQ_API_KEY` 为本应用专用的 Groq 凭据。旧安装包可能持有旧密钥，轮换需考虑旧版兼容。
- `VAVA_RELAY_KEY` 为独立随机生成的 32 字节小写十六进制密钥。轮换会使已签发的媒体、播放和心跳票据失效。三类票据分别校验用途。
- `VAVA_MEDIA_ORIGINS` 用逗号分隔额外的精确 HTTPS 来源，初始纳入[云信文档](https://doc.commsease.com/messaging2/guide/DcyMjA1Njk?platform=client)列出的两个下载域名。其他域名需要核实后单独补充。不要配置通配域名。
- `VAVA_CDN_ORIGIN` 单独登记已核实的 FL-Vava 正式图片来源。取自 `config/open` 下发的 `cdnDomainConfig.defaultCdnUrl`，只填写精确 HTTPS 源站，不带路径、末尾斜杠或查询参数。仅 `/media` 在验证票据有效后额外检查这个来源，已签发的票据也能使用。默认 CDN 迁移时同步核对并替换或删除此项。播放和 HLS 子资源仍按原票据校验。

排查下载 403 时先看 `/grant` 状态，再看 `vava-relay` 的 `media-denied`。每个运行实例按原因最多记录一次，`ticket` 表示票据无效或过期，`format` 表示 URL 不符合要求，`origin` 表示来源未获准。不要把用户传来的地址直接加入白名单。

新版 App 的启动请求使用 `clientRuntimeOnly`。业务网关只返回 RTC App ID、云信 App Key 和通知账号这三个运行字段，保持续签信息、CDN 目录、租户校验和其他业务字段。旧版未带此参数时仍保留原始响应，不能将客户端筛选视为对旧接口的权限封锁。

新版语音房只连接本项目的 WSS。中转按 [Supabase 的 WebSocket 生命周期说明](https://supabase.com/kb/troubleshooting/edge-functions-worker-timeouts-and-websocket-drops) 将 `EdgeRuntime.waitUntil` 绑定到连接关闭。首次连通即请求麦序，之后每 20 秒请求一次，超过 12 秒未应答则关闭两端。约 80 秒起提示客户端通过同一个项目重新取票续接，旧连接最长 135 秒。具体交接和断线行为见 [Party 约定](../docs/PARTY_V2.md)。

Apple 系统流程、云信 IM 与原生附件发送、Agora 实时传输、活动和游戏原站会话保留现有协议。
