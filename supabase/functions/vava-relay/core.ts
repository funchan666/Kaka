// Deliberately separate from V2. No caller can choose a business route or upstream headers.
export type Fields = Record<string, unknown>
export class Failure {
  constructor(readonly status: number, readonly code = status) {}
}
export const headers = {
  "cache-control": "private, no-store",
  "x-content-type-options": "nosniff",
  "referrer-policy": "no-referrer",
}
export function json(result: unknown) {
  return Response.json({ code: 0, result }, { headers })
}
export function object(value: unknown): Fields {
  if (!value || typeof value !== "object" || Array.isArray(value)) throw new Failure(400)
  return value as Fields
}
export function text(value: unknown, max = 8192): string {
  if (typeof value !== "string" || !value.length || value.length > max || /[\x00-\x1f\x7f]/.test(value)) {
    throw new Failure(400)
  }
  return value
}
export function origin() {
  const url = new URL(Deno.env.get("SUPABASE_URL") || "")
  if (url.protocol !== "https:" || !/^[a-z0-9]+\.supabase\.co$/.test(url.host)) throw new Failure(503)
  return url.origin
}
export function projectKey() {
  const key = JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") || "{}").default
  if (!key || typeof key !== "string") throw new Failure(503)
  return key
}
export async function read(request: Request | Response, maximum: number) {
  if (!request.body || Number(request.headers.get("content-length")) > maximum) throw new Failure(413)
  const reader = request.body.getReader()
  const chunks: ArrayBuffer[] = []
  let count = 0
  for (;;) {
    const { done, value } = await reader.read()
    if (done) break
    count += value.byteLength
    if (count > maximum) {
      await reader.cancel()
      throw new Failure(413)
    }
    chunks.push(Uint8Array.from(value).buffer)
  }
  if (!count) throw new Failure(400)
  return new Blob(chunks)
}
export function parse(source: string) {
  try { return object(JSON.parse(source)) } catch { throw new Failure(400) }
}

export type Identity = ReturnType<typeof identity>
export function identity(input: Fields) {
  return {
    deviceNo: text(input.deviceNo, 36), bundleID: text(input.bundleID, 255),
    appVersion: text(input.appVersion, 64), timeZone: text(input.timeZone, 128),
    scope: text(input.scope, 64), bearer: text(input.bearer),
  }
}
export async function business(session: Identity, path: "/_v2/user/info" | "/_v2/user/ossParam" |
                              "/_v2/config/open" | "/_v2/config/entry") {
  const { bearer, ...common } = session
  const body = path === "/_v2/config/open" ? { language: ["en"], timezone: common.timeZone } : {}
  const response = await fetch(origin() + "/functions/v1/vava-gateway", {
    method: "POST", redirect: "error", signal: AbortSignal.timeout(24000),
    headers: { "content-type": "application/json", apikey: projectKey() },
    body: JSON.stringify({ ...common, path, body: JSON.stringify(body),
      bearer: path.startsWith("/_v2/user/") ? bearer : undefined }),
  })
  if (!response.ok) {
    await response.body?.cancel()
    throw new Failure(response.status === 401 && path === "/_v2/user/info" ? 401 : 502)
  }
  const raw = await (await read(response, 2 * 1024 * 1024)).text()
  // Preserve long numeric user IDs exactly. Never serialize profile data back to the caller.
  const reply = JSON.parse(raw, function (key, value, context?: { source?: string }) {
    if (key === "userId" && typeof value === "number") {
      if (context?.source) return context.source
      if (!Number.isSafeInteger(value)) throw new Failure(502)
    }
    return value
  })
  if (reply.code !== 0) {
    if (path === "/_v2/user/info" && (reply.code === 401 || (reply.code >= 40101 && reply.code <= 40105))) {
      throw new Failure(401, reply.code)
    }
    throw new Failure(reply.code === 429 ? 429 : 502)
  }
  return object(reply.result)
}
