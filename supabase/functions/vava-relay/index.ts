import { createCipheriv } from "node:crypto"
import { business, Failure, type Fields, headers, identity, type Identity, json, object, parse, projectKey, read, text } from "./core.ts"
import { grant, media, stream, upload } from "./media.ts"
import { verse } from "./verse.ts"

const pages = new Set(["/", "/terms", "/privacy", "/site.css", "/media/vava.png",
  "/media/friends.webp", "/media/room.webp", "/media/stage.webp", "/media/writing.webp"])
async function site(path: string) {
  if (!pages.has(path)) throw new Failure(404)
  const upstream = await fetch("https://kaka-mic.pages.dev" + path, {
    redirect: "error", signal: AbortSignal.timeout(15000),
  })
  const type = upstream.headers.get("content-type")?.split(";")[0]
  const expected = path.endsWith(".css") ? "text/css" : path.endsWith(".webp") ? "image/webp" :
    path.endsWith(".png") ? "image/png" : "text/html"
  if (upstream.status !== 200 || type !== expected) {
    await upstream.body?.cancel()
    throw new Failure(502)
  }
  // WebKit's private scheme handler selects MIME from the fixed path. Never serve active HTML here.
  return new Response(upstream.body, { headers: { ...headers, "content-type": "application/octet-stream" } })
}

async function heartbeat(session: Identity, input: Fields) {
  const startup = await business(session, "/_v2/config/open")
  const plan = object(startup.runtimeConfig)
  const key = plan.socketAesKey
  if (typeof key !== "string" || !key.trim() || new TextEncoder().encode(key).length !== 16) throw new Failure(503)
  const url = new URL(text(plan.socketUrl, 4096))
  if (url.protocol !== "wss:" || !url.hostname || url.username || url.password || url.hash) throw new Failure(502)
  const appToken = text(input.legacyToken ?? session.bearer)
  if (!/^[!-~]+$/.test(appToken)) throw new Failure(400)
  const cipher = createCipheriv("aes-128-ecb", new TextEncoder().encode(key), null)
  const ciphertext = cipher.update(JSON.stringify({ appToken }), "utf8", "hex") + cipher.final("hex")
  url.searchParams.set("ciphertext", ciphertext)
  return json({ url: url.href })
}

async function handle(request: Request) {
  const url = new URL(request.url)
  if (url.search) throw new Failure(400)
  const route = url.pathname.match(/^\/(?:functions\/v1\/)?vava-relay(\/.*)$/)?.[1] || ""
  if (request.method === "GET" && route.startsWith("/site/")) return await site(route.slice(5))
  const playback = route.match(/^\/stream\/([a-zA-Z0-9_-]+)\.[a-zA-Z0-9]{1,6}$/)
  if (playback && (request.method === "GET" || request.method === "HEAD")) return await stream(request, playback[1])
  if (request.method !== "POST") throw new Failure(405)
  if (request.headers.get("apikey") !== projectKey()) throw new Failure(403)
  const type = request.headers.get("content-type")?.split(";")[0]
  let input: Fields
  let file: Blob | undefined
  if (route === "/upload") {
    if (type !== "application/octet-stream") throw new Failure(415)
    // One compact JSON line followed by the original bytes. No tokens in the URL or form sent to OSS.
    const raw = await read(request, 10 * 1024 * 1024 + 32768)
    const prefix = new Uint8Array(await raw.slice(0, 32768).arrayBuffer())
    const end = prefix.indexOf(10)
    if (end < 1) throw new Failure(400)
    input = parse(new TextDecoder().decode(prefix.subarray(0, end)))
    file = raw.slice(end + 1)
  } else {
    if (type !== "application/json") throw new Failure(415)
    input = parse(await (await read(request, 32768)).text())
  }
  if (route === "/media" || route === "/play") return await media(input, route === "/play")
  if (!["/grant", "/upload", "/verse", "/heartbeat"].includes(route)) throw new Failure(404)
  const session = identity(input)
  const profile = await business(session, "/_v2/user/info")
  // user/info authenticates the token but its documented response need not contain a userId.
  if (!Object.keys(profile).length) throw new Failure(403)
  const user = String(profile.userId ?? "0")
  if (!/^\d{1,19}$/.test(user)) throw new Failure(403)
  if (route === "/grant") return await grant(session)
  if (route === "/verse") {
    const bucket = user !== "0" ? user : Array.from(new Uint8Array(await crypto.subtle.digest(
      "SHA-256", new TextEncoder().encode(session.bearer)))).join("-")
    return await verse(input, bucket)
  }
  if (route === "/heartbeat") return await heartbeat(session, input)
  if (file) {
    // Numeric folder only, never a permission check or a client-supplied object key.
    const folder = text(input.account, 19)
    if (!/^[1-9]\d{0,18}$/.test(folder) || (user !== "0" && user !== folder)) throw new Failure(403)
    return await upload(input, session, folder, file)
  }
  throw new Failure(400)
}

Deno.serve(async request => {
  try { return await handle(request) }
  catch (error) {
    const failure = error instanceof Failure ? error :
      new Failure(error instanceof DOMException && error.name === "TimeoutError" ? 504 : 502)
    return Response.json({ code: failure.code }, { status: failure.status, headers })
  }
})
