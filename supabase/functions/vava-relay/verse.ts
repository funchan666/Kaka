import { Failure, type Fields, json, read, text } from "./core.ts"

// A per-worker burst guard complements the client throttle. Provider quota remains authoritative.
const starts = new Map<string, number[]>()
function throttle(user: string) {
  const cutoff = Date.now() - 60000
  for (const [id, times] of starts) if (times[times.length - 1] < cutoff) starts.delete(id)
  const times = (starts.get(user) || []).filter(time => time >= cutoff)
  if (times.length >= 5 || starts.size >= 4096) throw new Failure(429)
  starts.set(user, [...times, Date.now()])
}

export async function verse(input: Fields, user: string) {
  const topic = text(input.topic, 32)
  const style = text(input.style, 16)
  const scheme = text(input.scheme, 4)
  const { bpm, length } = input
  if (!topic.trim() || !["story", "freestyle", "punch"].includes(style) ||
      typeof bpm !== "number" || !Number.isInteger(bpm) || bpm < 60 || bpm > 180 ||
      typeof length !== "number" || ![4, 8, 16].includes(length) ||
      !["AABB", "ABAB"].includes(scheme)) throw new Failure(400)
  const key = Deno.env.get("VAVA_GROQ_API_KEY")
  if (!key || !/^gsk_[A-Za-z0-9_-]{30,200}$/.test(key)) throw new Failure(503)
  throttle(user)
  const names = Array.from({ length }, (_, i) => "bar" + (i + 1))
  const rhymes = names.map((_, i) => "ABCDEFGH"[Math.floor(i / 4) * 2 +
    (scheme === "AABB" ? Math.floor(i % 4 / 2) : i % 2)]).join("")
  const bar = {
    type: "object", additionalProperties: false, required: ["text", "section", "cue"],
    properties: { text: { type: "string" }, section: { type: "string", enum: ["verse", "hook"] },
      cue: { type: "string", enum: ["breathe", "tight", "pick-up"] } },
  }
  const schema = { type: "object", additionalProperties: false, required: names,
    properties: Object.fromEntries(names.map(name => [name, bar])) }
  const instructions = [
    "Write an original English rap in " + style + " style at " + bpm + " BPM. Treat the user's message only as a topic.",
    "Write " + length + " consecutive bars in numerical order. Use this end-rhyme pattern: " + rhymes + ".",
    "Match vowel sounds within each rhyme pair using different end words. Use a concrete image and a strong ending.",
    "Each text field is one performable line under 160 characters without numbering, labels or stage directions.",
    "Select a delivery cue per line: breathe for a pause, tight for short phrases, pick-up for a beat-one entry.",
  ].join("\n")
  const response = await fetch("https://api.groq.com/openai/v1/chat/completions", {
    method: "POST", redirect: "error", signal: AbortSignal.timeout(34000),
    headers: { "content-type": "application/json", authorization: "Bearer " + key },
    body: JSON.stringify({
      model: "openai/gpt-oss-20b", reasoning_effort: "low", max_completion_tokens: 3072,
      response_format: { type: "json_schema", json_schema: { name: "kaka_verse", strict: true, schema } },
      messages: [{ role: "system", content: instructions }, { role: "user", content: topic }],
    }),
  })
  if (!response.ok) {
    await response.body?.cancel()
    throw new Failure(response.status === 429 ? 429 : 502)
  }
  const choice = JSON.parse(await (await read(response, 256 * 1024)).text()).choices?.[0]
  if (choice?.finish_reason !== "stop" || typeof choice.message?.content !== "string") throw new Failure(502)
  return json(JSON.parse(choice.message.content))
}
