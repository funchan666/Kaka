import { business, Failure, type Fields, headers, type Identity, json, object, origin, parse, read, text } from "./core.ts"

const types: Record<string, string> = {
  jpg: "image/jpeg", m4a: "audio/mp4", aac: "audio/aac", wav: "audio/wav", mp3: "audio/mpeg",
}
const megabyte = 1024 * 1024

// At most one event per reason per worker. Never record the requested address or the ticket.
const reported = new Set<string>()
function denied(reason: "ticket" | "format" | "origin"): never {
  if (!reported.has(reason)) {
    reported.add(reason)
    console.warn("media-denied " + reason)
  }
  throw new Failure(403)
}

// Only deployment settings and credentials received directly from FL-Vava can add an origin.
// Never infer trust from profile data, URLs in messages, a filename, or a client-provided host.
function https(source: unknown) {
  const url = new URL(text(source, 4096))
  if (url.protocol !== "https:" || url.username || url.password || url.port || url.hash ||
      !/^[a-z0-9-]+(?:\.[a-z0-9-]+)*\.[a-z]{2,63}$/.test(url.hostname) ||
      /\.(?:internal|localhost|local|lan|home|invalid|test)$/.test(url.hostname) ||
      url.origin === origin()) throw new Failure(403)
  return url
}
export async function upload(input: Fields, session: Identity, user: string, file: Blob) {
  const ext = text(input.suffix, 4)
  if (!Object.hasOwn(types, ext) || types[ext] !== input.contentType || !file.size ||
      file.size > (ext === "jpg" ? 4 : 10) * megabyte || input.account !== user) throw new Failure(400)
  const bytes = new Uint8Array(await file.slice(0, 12).arrayBuffer())
  const tag = new TextDecoder().decode(bytes)
  const valid = ext === "jpg" ? bytes[0] === 255 && bytes[1] === 216 && bytes[2] === 255 :
    ext === "m4a" ? tag.slice(4, 8) === "ftyp" :
    ext === "wav" ? tag.startsWith("RIFF") && tag.endsWith("WAVE") :
    tag.startsWith("ID3") || (bytes[0] === 255 && (bytes[1] & 224) === 224)
  if (!valid) throw new Failure(400)
  const permit = await business(session, "/_v2/user/ossParam")
  const destination = https(permit.host)
  const base = https(permit.cdnUrl || permit.host)
  if (base.search) throw new Failure(502)
  const key = user + "/" + crypto.randomUUID() + "." + ext
  const form = new FormData()
  form.set("key", key)
  form.set("OSSAccessKeyId", text(permit.accessid, 65536))
  form.set("policy", text(permit.policy, 65536))
  form.set("Signature", text(permit.signature, 65536))
  form.set("success_action_status", "200")
  form.set("file", file.slice(0, file.size, types[ext]), ext === "jpg" ? "portrait.jpg" : "media." + ext)
  const response = await fetch(destination, {
    method: "POST", body: form, redirect: "error", signal: AbortSignal.timeout(85000),
  })
  await response.body?.cancel()
  if (!response.ok) throw new Failure(502)
  base.pathname = base.pathname.replace(/\/?$/, "/") + key
  return json({ url: base.href })
}

// Opaque, purpose-bound tickets keep signed source URLs and Vava login tokens out of access logs.
const encoder = new TextEncoder()
async function ticketKey() {
  const value = Deno.env.get("VAVA_RELAY_KEY")
  if (!value || !/^[a-f0-9]{64}$/.test(value)) throw new Failure(503)
  const raw = Uint8Array.from(value.match(/../g)!, pair => parseInt(pair, 16))
  return await crypto.subtle.importKey("raw", raw, "AES-GCM", false, ["encrypt", "decrypt"])
}
export async function seal(purpose: string, value: Fields) {
  const iv = crypto.getRandomValues(new Uint8Array(12))
  const encrypted = await crypto.subtle.encrypt({ name: "AES-GCM", iv, additionalData: encoder.encode(purpose) },
    await ticketKey(), encoder.encode(JSON.stringify(value)))
  const bytes = new Uint8Array(12 + encrypted.byteLength)
  bytes.set(iv)
  bytes.set(new Uint8Array(encrypted), 12)
  return btoa(String.fromCharCode(...bytes)).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/, "")
}
export async function open(purpose: string, token: unknown) {
  const key = await ticketKey()
  try {
    const bytes = Uint8Array.from(atob(text(token, 16384).replaceAll("-", "+").replaceAll("_", "/")), c => c.charCodeAt(0))
    const data = await crypto.subtle.decrypt({
      name: "AES-GCM", iv: bytes.slice(0, 12), additionalData: encoder.encode(purpose),
    }, key, bytes.slice(12))
    const value = parse(new TextDecoder().decode(data))
    if (typeof value.until !== "number" || Date.now() >= value.until) throw new Failure(403)
    return value
  } catch { throw new Failure(403) }
}

export async function grant(session: Identity) {
  const hosts = new Set<string>()
  function add(source: unknown) {
    if (typeof source !== "string" || !source) return
    try {
      const url = https(source.includes("://") ? source : "https://" + source)
      if (!url.search) hosts.add(url.origin)
    } catch { /* discard malformed or insecure origins */ }
  }
  const configured = Deno.env.get("VAVA_MEDIA_ORIGINS") || ""
  configured.split(",").forEach(address => add(address.trim()))
  async function directoryHosts() {
    // Keep the same preference as iOS, but let entry recover a missing or malformed directory.
    for (const path of ["/_v2/config/open", "/_v2/config/entry"] as const) {
      try {
        const raw = (await business(session, path)).cdnDomainConfig
        const directory = typeof raw === "string" ? parse(raw) : object(raw)
        const cdn = https(directory.defaultCdnUrl)
        if (cdn.search) continue
        add(cdn.href)
        if (Array.isArray(directory.needReplaceCdnDomains)) directory.needReplaceCdnDomains.forEach(add)
        return
      } catch { /* Never add an origin supplied by the requesting device. */ }
    }
  }
  // Independent sources. One unavailable provider must not block the other approved hosts.
  await Promise.allSettled([directoryHosts(), business(session, "/_v2/user/ossParam").then(permit => {
    // A CDN and its backing OSS bucket may both occur in historical media references.
    add(permit.cdnUrl)
    add(permit.host)
  })])
  if (!hosts.size || hosts.size > 64) throw new Failure(503)
  return json({ ticket: await seal("media", { hosts: [...hosts], until: Date.now() + 900000 }) })
}

// The tenant's published default image origin can also be approved at deployment time.
// Check it after opening the ticket, so a partial CDN directory in a still-valid ticket
// does not leave the app without images until the next grant.
function approvedImageOrigin(): string | null {
  const raw = Deno.env.get("VAVA_CDN_ORIGIN")
  if (!raw) return null
  try {
    const url = https(raw)
    return raw === url.origin ? url.origin : null
  } catch { return null }
}

function permitted(url: URL, hosts: unknown, download = false) {
  if (!Array.isArray(hosts) || !hosts.length) return denied("ticket")
  if (hosts.includes(url.origin)) return url
  if (download && url.origin === approvedImageOrigin()) return url
  return denied("origin")
}
async function playback(url: URL, hosts: unknown, until: number) {
  const suffix = url.pathname.match(/\.[a-zA-Z0-9]{1,6}$/)?.[0] || ".bin"
  const ticket = await seal("stream", { url: url.href, hosts, until })
  return origin() + "/functions/v1/vava-relay/stream/" + ticket + suffix
}
export async function media(input: Fields, play: boolean) {
  const { hosts } = await open("media", input.ticket).catch(error => {
    if (error instanceof Failure && error.status === 403) return denied("ticket")
    throw error
  })
  let url: URL
  try {
    url = https(input.url)
  } catch {
    return denied("format")
  }
  permitted(url, hosts, !play)
  if (play) return json({ url: await playback(url, hosts, Date.now() + 3600000) })
  return await fetchFile(url, null, false)
}
export async function stream(request: Request, token: string) {
  const grant = await open("stream", token)
  const url = permitted(https(grant.url), grant.hosts)
  const range = request.headers.get("range")
  if (range && !/^bytes=(?:\d{1,16}-\d{0,16}|-\d{1,16})$/.test(range)) throw new Failure(416)
  return await fetchFile(url, range, request.method === "HEAD", grant)
}

async function fetchFile(url: URL, range: string | null, head: boolean, grant?: Fields) {
  const playlist = /\.m3u8$/i.test(url.pathname)
  const outgoing = new Headers({ "accept-encoding": "identity" })
  if (range && !playlist) outgoing.set("range", range)
  const response = await fetch(url, {
    method: head ? "HEAD" : "GET", redirect: "error", headers: outgoing, signal: AbortSignal.timeout(100000),
  })
  const result = new Headers(headers)
  const type = (response.headers.get("content-type") || "application/octet-stream").split(";")[0].toLowerCase()
  if (![200, 206].includes(response.status) || response.headers.has("content-encoding") &&
      response.headers.get("content-encoding") !== "identity") {
    await response.body?.cancel()
    throw new Failure(response.status === 416 ? 416 : 502)
  }
  if (grant && (playlist || type.includes("mpegurl"))) {
    result.set("content-type", "application/vnd.apple.mpegurl")
    if (head) return new Response(null, { headers: result })
    const source = await (await read(response, 512 * 1024)).text()
    if (!source.startsWith("#EXTM3U")) throw new Failure(502)
    // HLS players also request child playlists, segments, initialization maps and keys.
    const rewrite = async (ref: string) => {
      const child = permitted(https(new URL(ref, url).href), grant.hosts)
      return await playback(child, grant.hosts, grant.until as number)
    }
    const lines = source.split(/\r?\n/)
    if (lines.length > 4096) throw new Failure(502)
    for (let i = 0; i < lines.length; i++) {
      let line = lines[i].trim()
      if (!line) continue
      if (!line.startsWith("#")) line = await rewrite(line)
      else {
        for (const match of line.matchAll(/URI="([^"]+)"/g)) {
          line = line.replace(match[0], 'URI="' + await rewrite(match[1]) + '"')
        }
      }
      lines[i] = line
    }
    return new Response(lines.join("\n"), { headers: result })
  }
  if (!/^(?:audio|video|image)\//.test(type) && !["application/octet-stream", "binary/octet-stream",
      "application/zip", "application/x-svga", "application/svga", "application/mp4", "application/x-mpegurl"].includes(type)) {
    await response.body?.cancel()
    throw new Failure(415)
  }
  result.set("content-type", type === "image/svg+xml" ? "application/octet-stream" : type)
  result.set("content-security-policy", "default-src 'none'; sandbox")
  for (const name of ["content-length", "content-range", "accept-ranges", "last-modified", "etag"]) {
    const value = response.headers.get(name)
    if (value) result.set(name, value)
  }
  return new Response(head ? null : response.body, { status: response.status, headers: result })
}
