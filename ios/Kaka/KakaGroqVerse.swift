import Foundation

/// The app sends writing options to Vava. The model and provider credentials stay on the relay.
struct KakaGroqVerse: Sendable {
    let topic: String
    let style: String
    let bpm: Int
    let length: Int
    let scheme: String

    enum Issue: Error {
        case incomplete
    }

    var isValid: Bool {
        !topic.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        topic.utf16.count <= 32 && ["story", "freestyle", "punch"].contains(style) &&
        (60...180).contains(bpm) && [4, 8, 16].contains(length) && ["AABB", "ABAB"].contains(scheme)
    }

    var options: [String: Any] {
        ["topic": topic, "style": style, "bpm": bpm, "length": length, "scheme": scheme]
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

    func score(from data: Data) throws -> Data {
        guard data.count <= 256 * 1024,
              let rows = try JSONSerialization.jsonObject(with: data) as? [String: Any],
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
