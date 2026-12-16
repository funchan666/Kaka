# FL-Vava 网关

[项目控制台](https://supabase.com/dashboard/project/jkabpqpnbskzhwchzplu/functions/vava-gateway/details) 管理 `vava-gateway`。iOS 的 `relayURL` 使用该项目的 HTTPS 地址和路径 `/functions/v1/vava-gateway`。项目无需业务数据库或 Supabase Auth 用户表。

## 请求和鉴权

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

更新时将后台已发布的映射与[业务清单](../docs/V2_REQUESTS.md)核对，检查 Secret 摘要、已部署源码及鉴权设置。当前 iOS 范围含 352 条业务路径和 5 条仅供 Debug 客户端调用的路径。客户端编译条件不能代替后端权限控制。部署后按[联调清单](../docs/BACKEND_COVERAGE.md#联调验收)另行验收。
