// Only the iOS opiV2 contract is accepted. Never log request bodies, headers or upstream errors.
type Names = Record<string, string>
type Tenant = {
  appId: string
  bundleID: string
  origin: string
  scope: string
  aesKey: string
  aesIv: string
  headers: Names
}
type Routes = { paths: Names; available: string[]; gets: string[] }
type Input = {
  bundleID: string
  scope: string
  path: string
  body: string
  deviceNo: string
  appVersion: string
  timeZone: string
  bearer?: string
  renewal?: string
  pushToken?: string
  clientRuntimeOnly?: boolean
}

const encoder = new TextEncoder()
const decoder = new TextDecoder("utf-8", { fatal: true })
const open = "/_v2/config/open"
const publicPaths = new Set([open, "/_v2/config/entry", "/_v2/auth/apple/login",
  "/_v2/auth/email/login", "/_v2/auth/token/refresh"])
const maxBytes = 8 * 1024 * 1024
const responseHeaders = {
  "content-type": "application/json; charset=utf-8",
  "cache-control": "no-store, private",
  "x-content-type-options": "nosniff",
}

function fail(status: number) {
  return new Response(JSON.stringify({ code: status }), { status, headers: responseHeaders })
}

async function secret<T>(key: string): Promise<T> {
  const value = Deno.env.get(key)
  if (!value) throw Error("configuration")
  const bytes = Uint8Array.from(atob(value), c => c.charCodeAt(0))
  const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream("gzip"))
  return await new Response(stream).json() as T
}

async function contract() {
  const [tenant, routes, a, b] = await Promise.all([
    secret<Tenant>("VAVA_TENANT"), secret<Routes>("VAVA_ROUTES"),
    secret<Names>("VAVA_FIELDS_A"), secret<Names>("VAVA_FIELDS_B"),
  ])
  const origin = new URL(tenant.origin)
  if (origin.protocol !== "https:" || origin.origin !== tenant.origin ||
      !routes.available.includes(open) || encoder.encode(tenant.aesIv).length !== 16 ||
      encoder.encode(tenant.aesKey).length !== 16) throw Error("configuration")
  const reserved = new Set(["appid", "authorization", "accept", "accept-language", "content-type", "timezone"])
  const headers = Object.values(tenant.headers).map(name => name.toLowerCase())
  if (headers.some(h => reserved.has(h) || !/^[a-z][-a-z0-9]*$/.test(h)) ||
      headers.length !== new Set(headers).size ||
      ["deviceNo", "appVersion", "language", "refreshToken", "pushToken"].some(k => !tenant.headers[k]) ||
      routes.available.some(path => !path.startsWith("/_v2/") || !routes.paths[path])) throw Error("routes")
  const fields = new Map([...Object.entries(a), ...Object.entries(b)])
  const originals = new Map<string, string>()
  for (const [name, alias] of fields) {
    if (!alias || originals.has(alias) || fields.has(alias)) throw Error("field mapping")
    originals.set(alias, name)
  }
  const key = await crypto.subtle.importKey("raw", encoder.encode(tenant.aesKey),
    "AES-CBC", false, ["encrypt", "decrypt"])
  const algorithm = { name: "AES-CBC", iv: encoder.encode(tenant.aesIv) }
  return { tenant, routes, fields, originals, key, algorithm }
}

// Deployment configuration only. Responses and session data never enter this object.
const configuration = contract().catch(() => null)
type Contract = Awaited<ReturnType<typeof contract>>

// Change just the JSON key tokens. Re-serializing parsed JS numbers loses Int64 IDs
// and precise decimal values. JSON embedded inside strings (e.g. receipts) stays opaque.
function rename(text: string, names: Map<string, string>, strict: boolean): string {
  JSON.parse(text)
  return text.replace(/"(?:[^"\\]|\\.)*"(\s*:)?/g, (token: string, colon?: string) => {
    if (!colon) return token
    const original = JSON.parse(token.slice(0, -colon.length))
    const mapped = names.get(original)
    if (mapped === undefined) {
      if (strict) throw Error("unknown key")
      return token
    }
    return JSON.stringify(mapped) + ":"
  })
}

async function encrypt(data: string, context: Contract) {
  const bytes = new Uint8Array(await crypto.subtle.encrypt(context.algorithm, context.key,
    encoder.encode(rename(data, context.fields, true))))
  const pairs = Array.from({ length: 256 }, (_, i) => i.toString(16).padStart(2, "0"))
  const chunks: string[] = []
  for (let offset = 0; offset < bytes.length; offset += 8192) {
    chunks.push(Array.from(bytes.subarray(offset, offset + 8192), v => pairs[v]).join(""))
  }
  return chunks.join("")
}

async function decrypt(hex: string, context: Contract) {
  if (!hex || hex.length % 32 !== 0 || !/^[\da-f]+$/i.test(hex)) throw Error("bad result")
  const bytes = new Uint8Array(hex.length / 2)
  for (let i = 0; i < bytes.length; i++) bytes[i] = parseInt(hex.slice(2 * i, 2 * i + 2), 16)
  const data = await crypto.subtle.decrypt(context.algorithm, context.key, bytes)
  return rename(decoder.decode(data), context.originals, false)
}

// Extract the JSON value without re-encoding numeric identifiers in plaintext responses.
function fieldRange(text: string, field: string): [number, number] | null {
  let depth = 0
  let start = -1
  for (const match of text.matchAll(/"(?:[^"\\]|\\.)*"(\s*:)?|[{}\[\],]/g)) {
    const token = match[0]
    if (start >= 0 && depth === 1 && (token === "," || token === "}")) {
      return [start, match.index!]
    }
    if (token === "{" || token === "[") depth++
    else if (token === "}" || token === "]") depth--
    else if (depth === 1 && match[1] && JSON.parse(token.slice(0, -match[1].length)) === field) {
      start = match.index! + token.length
    }
  }
  return null
}

function rawResult(text: string): string {
  const range = fieldRange(text, "result")
  return range ? text.slice(range[0], range[1]).trim() : "null"
}

async function decodeResult(text: string, result: unknown, context: Contract) {
  if (typeof result !== "string") return rename(rawResult(text), context.originals, false)
  if (result.length % 32 === 0 && /^[\da-f]+$/i.test(result)) return await decrypt(result, context)
  if (/^\s*[\[{]/.test(result)) {
    try { return rename(result, context.originals, false) } catch { /* ordinary text */ }
  }
  return JSON.stringify(result)
}

async function readBody(request: Request) {
  if (!request.body || Number(request.headers.get("content-length")) > maxBytes) throw Error()
  const reader = request.body.getReader()
  const chunks: ArrayBuffer[] = []
  let length = 0
  for (;;) {
    const { done, value } = await reader.read()
    if (done) break
    length += value.byteLength
    if (length > maxBytes) {
      await reader.cancel()
      throw Error()
    }
    chunks.push(Uint8Array.from(value).buffer)
  }
  return JSON.parse(await new Blob(chunks).text()) as Input
}

function validToken(s: unknown): s is string {
  return typeof s === "string" && s.length > 0 && s.length <= 8192 && !/[^\x21-\x7e]/.test(s)
}

async function relay(input: Input, context: Contract) {
  const { routes, tenant } = context
  if (!input || input.bundleID !== tenant.bundleID || input.scope !== tenant.scope ||
      !routes.available.includes(input.path)) return fail(403)
  const path = routes.paths[input.path]
  if (!/^\/[-A-Za-z0-9_]+(?:\/[-A-Za-z0-9_]+)*$/.test(path || "")) return fail(503)
  const url = new URL(path, tenant.origin)
  if (url.origin !== tenant.origin) return fail(503)
  if (!validToken(input.deviceNo) || !/^[\da-f-]{36}$/i.test(input.deviceNo) ||
      !validToken(input.appVersion) || input.appVersion.length > 64 ||
      !validToken(input.timeZone) || input.timeZone.length > 128 ||
      typeof input.body !== "string") return fail(400)

  const headers = new Headers({
    "content-type": "application/json;charset=UTF-8",
    "cache-control": "no-store",
    "accept": "application/json, text/plain",
    "accept-language": "en",
    "appId": tenant.appId,
    "timeZone": input.timeZone,
  })
  const names = tenant.headers
  headers.set(names.deviceNo, input.deviceNo)
  headers.set(names.appVersion, input.appVersion)
  headers.set(names.language, "en")
  if (!publicPaths.has(input.path)) {
    if (!validToken(input.bearer)) return fail(401)
    headers.set("Authorization", "Bearer " + input.bearer)
  }
  if (input.path === open && input.renewal !== undefined) {
    if (!validToken(input.renewal)) return fail(400)
    headers.set(names.refreshToken, input.renewal)
  }
  if (input.pushToken !== undefined) {
    if (!validToken(input.pushToken) || !/^[0-9a-f]{2,512}$/i.test(input.pushToken)) return fail(400)
    headers.set(names.pushToken, input.pushToken)
  }

  const get = routes.gets.includes(input.path)
  let body: string | undefined
  try {
    const payload = JSON.parse(input.body)
    if (!payload || Array.isArray(payload) || typeof payload !== "object") return fail(400)
    if (get) {
      for (const [key, value] of Object.entries(payload)) {
        if (!["msg", "times", "userId"].includes(key) ||
            !["number", "string"].includes(typeof value)) return fail(400)
        url.searchParams.set(key, String(value))
      }
    } else {
      body = await encrypt(input.body, context)
    }
  } catch {
    return fail(400)
  }

  // No retry or redirect. Only the upstream service decides whether a purchase was credited.
  const response = await fetch(url, {
    method: get ? "GET" : "POST", headers, body, redirect: "error",
    signal: AbortSignal.timeout(22000),
  })
  if (!response.ok) {
    await response.body?.cancel()
    return fail(response.status)
  }
  const text = await response.text()
  const envelope = JSON.parse(text)
  if (!/^-?\d+$/.test(String(envelope?.code))) return fail(502)
  const code = Number(envelope.code)
  if (!Number.isSafeInteger(code)) return fail(502)
  if (code !== 0) return new Response(JSON.stringify({ code }), { headers: responseHeaders })
  let result = await decodeResult(text, envelope.result, context)
  if (input.path === open && input.clientRuntimeOnly === true) {
    // Keep renewal fields and long IDs byte-for-byte. Only the SDK configuration is needed on iOS.
    // The relay and older binaries still consume the original runtime response.
    const range = fieldRange(result, "runtimeConfig")
    if (!range) return fail(502)
    const [start, end] = range
    const { rtcAppId, imAppKey, noticeAccount } = JSON.parse(result.slice(start, end))
    if (![rtcAppId, imAppKey, noticeAccount].every(v => typeof v === "string" && v)) return fail(502)
    result = result.slice(0, start) + JSON.stringify({ rtcAppId, imAppKey, noticeAccount }) + result.slice(end)
  }
  const info = input.path === open ? ',"service":' + JSON.stringify({
    appId: tenant.appId, origin: tenant.origin, available: routes.available,
  }) : ""
  return new Response('{"code":0,"result":' + result + info + '}', { headers: responseHeaders })
}

Deno.serve(async request => {
  if (request.method !== "POST") return fail(405)
  if (request.headers.get("content-type")?.split(";")[0] !== "application/json") return fail(415)
  const project = JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") || "{}")
  if (!project.default || request.headers.get("apikey") !== project.default) return fail(403)
  let input: Input
  try { input = await readBody(request) } catch { return fail(400) }
  try {
    const context = await configuration
    if (!context) return fail(503)
    return await relay(input, context)
  } catch (error) {
    return fail(error instanceof DOMException && error.name === "TimeoutError" ? 504 : 502)
  }
})
