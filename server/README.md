# Kaka 写词服务部署说明

iOS 通过 Kaka 主网关提交写词参数，服务端调用 Groq，用户无需配置密钥。随包提供 Swift / Vapor 服务和 Dockerfile。以下路由是本次新增，需在 Kaka 网关部署后才能使用。

## 后端接入

1. 在内网部署本目录的服务，监听 8080。只允许 Kaka 网关访问。由密钥管理系统在运行时注入下表中的两个变量。
2. 在现有网关注册 `POST /_v2/kaka/verse/generate`，沿用 Kaka v2 的 JSON、appId、deviceNo、appVersion 和用户 Bearer 鉴权。先核验 Kaka 应用和有效用户会话。会话过期时由网关沿用业务码 40101 至 40105，客户端可续签并重试一次。
3. 校验成功后向内网服务转发相同的 POST 路径和 JSON。网关必须**覆盖**下表中的内部请求头，剔除外部传入的同名头和用户凭证。内网链路使用受保护的网络或 TLS。无需将用户的令牌、设备标识、Cookie 或 IP 地址转发给写词服务。
4. 原样返回 HTTP 状态和 JSON，避免再包一层 `result`。关闭缓存和 POST 自动重试。Groq 请求超时为 35 秒，建议网关超时 40 秒，iOS 超时 45 秒。不要记录密钥、鉴权头、主题和生成内容。

| 运行时变量 | 配置位置与用途 |
| --- | --- |
| `GROQ_API_KEY` | 只在写词服务注入项目密钥。项目需可用 `openai/gpt-oss-20b`。 |
| `KAKA_GATEWAY_TOKEN` | 网关与写词服务共用的独立随机密钥。建议将 32 个随机字节编码成十六进制。切勿复用用户凭证或 Groq 密钥。 |

| 网关至写词服务的内部请求头 | 值 |
| --- | --- |
| `Authorization` | `Bearer <KAKA_GATEWAY_TOKEN>` |
| `X-Kaka-User-ID` | 网关从已验证会话取得的正整数 userId |
| `Content-Type` | `application/json` |

本机网关与容器部署在同一宿主机时，可在已注入环境变量的终端执行以下命令。

```sh
docker build -t kaka-verse .
docker run --rm -p 127.0.0.1:8080:8080 -e GROQ_API_KEY -e KAKA_GATEWAY_TOKEN kaka-verse
```

## 请求与响应

```json
{"topic":"The last train home","style":"story","bpm":92,"length":4,"scheme":"AABB"}
```

主题为 1 到 32 个 UTF-16 码元，风格可选 `story`、`freestyle`、`punch`。节拍范围为 60 到 180，长度可选 4、8、16 小节，韵式可选 AABB 或 ABAB。服务只将这些写词参数及生成指令交给 Groq。房间关联和草稿由 iOS 保存在本机。

成功响应示例

```json
{
  "code": 0,
  "result": {
    "bars": [
      {"section":"verse","text":"My sneakers tap a rhythm on the platform in the rain","rhyme":"A","cue":"tight"},
      {"section":"verse","text":"Two minutes past midnight, still waiting for that train","rhyme":"A","cue":"breathe"},
      {"section":"verse","text":"A paper cup rolls over in a strip of yellow light","rhyme":"B","cue":"pick-up"},
      {"section":"hook","text":"Leave the porch lamp burning, I'm coming home tonight","rhyme":"B","cue":"breathe"}
    ]
  }
}
```

每条歌词包含 `section`（verse 或 hook）、单行 `text`、韵脚组 `rhyme` 和演唱提示 `cue`（breathe、tight 或 pick-up）。服务端按请求长度核对小节数。曲谱使用 [Groq 严格结构化输出](https://console.groq.com/docs/structured-outputs)，项目密钥参照 [Groq 的安全配置指引](https://console.groq.com/docs/production-readiness/security-onboarding) 存放在服务端。

## 运行限制与验收

- HTTP 400 表示参数有误，403 表示内部鉴权失败，429 表示限流或同用户已有请求，502 表示上游异常或生成结果不完整。请求体上限为 2 KB。
- 单实例按一分钟窗口限制每位用户 5 次、全局 60 次，同一用户只允许 1 个在途请求，全局最多 8 个。多实例部署时在网关统一限流，并在 Groq 控制台设置项目预算。
- 上线前确认无效用户令牌和伪造身份请求被网关拒绝，确认不同小节数和韵式生成正确，并覆盖超时、额度耗尽、会话过期、重复提交。当前仅做源码核对，尚未构建镜像或联调线上服务。
