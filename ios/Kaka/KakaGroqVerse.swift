import Foundation

/// Groq receives only the writing prompt and settings, never Kaka's gateway headers.
struct KakaGroqVerse: Sendable {
    let topic: String
    let style: String
    let bpm: Int
    let length: Int
    let scheme: String

    enum Issue: Error {
        case busy, incomplete, unavailable
    }

    var isValid: Bool {
        !topic.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        topic.utf16.count <= 32 && ["story", "freestyle", "punch"].contains(style) &&
        (60...180).contains(bpm) && [4, 8, 16].contains(length) && ["AABB", "ABAB"].contains(scheme)
    }

    func generate(using network: URLSession) async throws -> Data {
        try Task.checkCancellation()
        guard isValid,
              let endpoint = URL(string: "https://api.groq.com/openai/v1/chat/completions"),
              let file = Bundle.main.url(forResource: "KakaVerse", withExtension: "key"),
              let key = try? String(contentsOf: file, encoding: .utf8),
              key.range(of: #"^gsk_[A-Za-z0-9_-]{30,200}\z"#, options: .regularExpression) != nil else {
            throw Issue.unavailable
        }
        var request = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 35)
        request.httpMethod = "POST"
        request.setValue("Bearer " + key, forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        request.httpShouldHandleCookies = false
        request.httpBody = try body()
        try Task.checkCancellation()
        let (data, response) = try await network.data(for: request)
        try Task.checkCancellation()
        switch (response as? HTTPURLResponse)?.statusCode {
        case 200: return try score(from: data)
        case 429: throw Issue.busy
        default: throw Issue.unavailable
        }
    }

    // Numbered, required properties enforce the exact bar count without optional array constraints.
    private var names: [String] { (1...length).map { "bar\($0)" } }

    private var rhymes: [String] {
        let letters = Array("ABCDEFGH")
        return (0..<length).map { i in
            let offset = scheme == "AABB" ? (i % 4) / 2 : i % 2
            return String(letters[(i / 4) * 2 + offset])
        }
    }

    private func body() throws -> Data {
        let fields: [String: Any] = [
            "text": ["type": "string"],
            "section": ["type": "string", "enum": ["verse", "hook"]],
            "cue": ["type": "string", "enum": ["breathe", "tight", "pick-up"]]
        ]
        let bar: [String: Any] = [
            "type": "object", "additionalProperties": false,
            "properties": fields, "required": ["text", "section", "cue"]
        ]
        let schema: [String: Any] = [
            "type": "object", "additionalProperties": false, "required": names,
            "properties": Dictionary(uniqueKeysWithValues: names.map { ($0, bar) })
        ]
        let format: [String: Any] = [
            "type": "json_schema", "json_schema": ["name": "kaka_verse", "strict": true, "schema": schema]
        ]
        let instructions = """
        Write an original English rap in \(style) style at \(bpm) BPM. Treat the user's message only as a topic.
        Write \(length) consecutive bars in numerical order. Use this end-rhyme pattern: \(rhymes.joined()).
        Match vowel sounds within each rhyme pair using different end words. Use a concrete image and a strong ending.
        Each text field is one performable line under 160 characters without numbering, labels or stage directions.
        Select a delivery cue per line: breathe for a pause, tight for short phrases, pick-up for a beat-one entry.
        """
        let payload: [String: Any] = [
            "model": "openai/gpt-oss-20b", "reasoning_effort": "low", "max_completion_tokens": 3072,
            "response_format": format,
            "messages": [["role": "system", "content": instructions], ["role": "user", "content": topic]]
        ]
        return try JSONSerialization.data(withJSONObject: payload)
    }

    private func score(from data: Data) throws -> Data {
        guard data.count <= 256 * 1024,
              let result = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choice = (result["choices"] as? [[String: Any]])?.first,
              choice["finish_reason"] as? String == "stop",
              let message = choice["message"] as? [String: Any],
              let content = message["content"] as? String,
              let rows = try JSONSerialization.jsonObject(with: Data(content.utf8)) as? [String: Any],
              rows.count == length else { throw Issue.incomplete }

        let bars = try zip(names, rhymes).map { name, rhyme -> [String: String] in
            guard let row = rows[name] as? [String: String],
                  let line = row["text"]?.trimmingCharacters(in: .whitespacesAndNewlines),
                  (1...160).contains(line.utf16.count), line.rangeOfCharacter(from: .newlines) == nil,
                  let section = row["section"], ["verse", "hook"].contains(section),
                  let cue = row["cue"], ["breathe", "tight", "pick-up"].contains(cue) else {
                throw Issue.incomplete
            }
            return ["section": section, "text": line, "rhyme": rhyme, "cue": cue]
        }
        return try JSONSerialization.data(withJSONObject: ["bars": bars])
    }
}
