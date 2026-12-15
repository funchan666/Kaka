import Foundation

/// Local prompts are identified by title so completed fours can be reopened with the existing draft schema.
struct KakaWritingPrompt: Equatable {
    let title: String
    let words: [String]

    init(_ title: String, _ words: [String]) {
        self.title = title
        self.words = words
    }

    static let deck: [Self] = [
        .init("Five minutes before the show", ["mirror", "shoes", "crowd"]),
        .init("My first paycheck", ["pocket", "bus", "mom"]),
        .init("A voice note I never sent", ["static", "pause", "truth"]),
        .init("The city after the rain", ["street", "gold", "steps"]),
        .init("That one summer at the park", ["hoops", "shade", "radio"]),
        .init("Last slice at midnight", ["box", "roof", "moon"]),
        .init("Postcard from my future self", ["stamp", "dream", "home"]),
        .init("Nobody knew the words", ["stage", "lights", "silence"]),
        .init("The day my bike took flight", ["hill", "wind", "scars"]),
        .init("A beat on the kitchen table", ["spoon", "bass", "floor"]),
        .init("One more stop", ["window", "train", "name"]),
        .init("When the power went out", ["candle", "stars", "song"]),
        .init("A secret in the record shop", ["dust", "sleeve", "letter"]),
        .init("The last day of school", ["bell", "ink", "gate"]),
        .init("Birthday on a budget", ["cake", "change", "wish"]),
        .init("A stranger knows my hook", ["corner", "smile", "echo"]),
        .init("Home team down by two", ["clock", "bench", "net"]),
        .init("What the camera missed", ["flash", "laugh", "hands"]),
        .init("My old room looks smaller", ["wall", "height", "door"]),
        .init("One headphone each", ["wire", "beat", "seat"]),
        .init("First night in a new town", ["keys", "map", "neon"]),
        .init("Leaving before sunrise", ["bag", "cold", "sky"]),
        .init("A perfect wrong turn", ["sign", "coast", "waves"]),
        .init("Lost inside a video game", ["level", "coins", "life"]),
        .init("The bridge between us", ["river", "stone", "voice"]),
        .init("No signal for a weekend", ["lake", "fire", "time"]),
        .init("What I kept after the move", ["photo", "tape", "box"]),
        .init("If my sneakers could talk", ["laces", "miles", "dance"]),
        .init("The night shift", ["coffee", "street", "dawn"]),
        .init("Racing the elevator", ["stairs", "breath", "win"]),
        .init("The quietest seat in town", ["book", "glass", "clouds"])
    ]

    static func daily(at date: Date) -> Self {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        return deck[day % deck.count]
    }

    static func fromGame(_ words: [String]) -> Self {
        let title = words.count == 1 ? "One word / " + words[0] : words.joined(separator: " / ")
        return Self(title, words)
    }

    static func challenge(for title: String) -> Self? {
        if let daily = deck.first(where: { $0.title == title }) { return daily }
        let parts = title.components(separatedBy: " / ")
        if parts.count == 2, parts.first == "One word", relayWords.contains(parts[1]) {
            return fromGame([parts[1]])
        }
        guard (2...3).contains(parts.count), Set(parts).count == parts.count,
              parts.allSatisfy({ relayWords.contains($0) }) else { return nil }
        return fromGame(parts)
    }

    static let relayWords = Set(deck.flatMap(\.words) + KakaRhymes.families.flatMap { $0 })

    static func words(in lines: [String]) -> Set<String> {
        Set(lines.flatMap { $0.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init) })
    }
}

/// Curated English families, with one family per question and no spelling-based guesses.
enum KakaRhymes {
    static let families: [[String]] = [
        ["light", "night", "flight", "bright", "write", "kite", "height", "bite"],
        ["glow", "snow", "flow", "show", "slow", "throw", "know", "grow"],
        ["sound", "ground", "round", "found", "bound", "crowned", "pound", "around"],
        ["dream", "team", "stream", "beam", "cream", "theme", "scheme"],
        ["fire", "wire", "higher", "choir", "tire", "entire", "desire"],
        ["page", "stage", "age", "rage", "cage", "wage"],
        ["time", "climb", "rhyme", "dime", "prime", "chime", "lime"],
        ["beat", "street", "feet", "seat", "heat", "sweet", "repeat", "meet"],
        ["blue", "crew", "view", "true", "through", "new", "shoe", "knew"],
        ["train", "rain", "brain", "lane", "chain", "gain", "plane", "explain"],
        ["moon", "tune", "soon", "noon", "spoon", "June", "balloon"],
        ["heart", "start", "part", "art", "chart", "smart", "apart"],
        ["play", "day", "say", "away", "stay", "way", "spray", "display"],
        ["sky", "fly", "try", "high", "eye", "buy", "sigh", "reply"],
        ["soul", "whole", "roll", "goal", "bowl", "control", "stroll"],
        ["name", "game", "flame", "frame", "same", "claim", "fame"],
        ["mind", "find", "kind", "behind", "signed", "blind", "grind"],
        ["road", "code", "load", "mode", "showed", "owed", "episode"],
        ["track", "back", "stack", "black", "pack", "attack", "crack"],
        ["stone", "phone", "zone", "alone", "grown", "own", "tone"],
        ["voice", "choice", "rejoice"],
        ["rise", "eyes", "skies", "prize", "wise", "surprise", "disguise"],
        ["air", "chair", "care", "wear", "share", "stare", "there"],
        ["gold", "cold", "told", "hold", "bold", "old", "sold"],
        ["dust", "trust", "must", "rust", "just", "adjust"],
        ["room", "bloom", "boom", "gloom", "zoom", "perfume"],
        ["spark", "dark", "park", "mark", "shark", "remark"],
        ["line", "shine", "mine", "sign", "fine", "design", "combine"],
        ["chase", "place", "race", "face", "space", "grace", "base"],
        ["hop", "top", "shop", "stop", "drop", "pop"],
        ["sun", "run", "one", "fun", "done", "won", "begun"],
        ["sand", "hand", "band", "stand", "land", "planned", "grand"]
    ]

    static func suggestions(for word: String) -> [String] {
        let family = families.first { family in family.contains { $0.lowercased() == word } }
        return family?.filter { $0.lowercased() != word } ?? []
    }

    static func matching(_ search: String) -> [[String]] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return families }
        return families.filter { family in family.contains { $0.lowercased().hasPrefix(query) } }
    }

    struct Question: Identifiable {
        let word: String
        let answer: String
        let choices: [String]
        var id: String { word }
    }

    static func round() -> [Question] {
        families.shuffled().prefix(8).map { family in
            let pair = family.shuffled()
            let others = families.filter { $0 != family }.shuffled().prefix(3)
            let decoys = others.compactMap { $0.randomElement() }
            return Question(word: pair[0], answer: pair[1], choices: (decoys + [pair[1]]).shuffled())
        }
    }
}

/// A turn has a finite deck and a monotonic deadline. A tap after the deadline never earns a point.
struct KakaWordRelay {
    enum Phase { case setup, ready, playing, paused, results }
    var players = 2
    var seconds = 30
    private(set) var phase = Phase.setup
    private(set) var turns: [[String]] = []
    private(set) var used: [String] = []
    private(set) var remaining: TimeInterval = 0
    private var deadline: TimeInterval = 0
    private var deck: [String] = []
    var word: String { deck.last ?? "" }
    var player: Int { turns.count + 1 }

    mutating func begin() {
        turns = []
        prepare()
    }

    private mutating func prepare() {
        used = []
        remaining = TimeInterval(seconds)
        deck = KakaWritingPrompt.relayWords.shuffled()
        phase = .ready
    }

    mutating func play(at now: TimeInterval) {
        guard phase == .ready || phase == .paused else { return }
        deadline = now + remaining
        phase = .playing
    }

    mutating func update(at now: TimeInterval) {
        guard phase == .playing else { return }
        remaining = max(0, deadline - now)
        if remaining == 0 { advance() }
    }

    mutating func pause(at now: TimeInterval) {
        update(at: now)
        if phase == .playing { phase = .paused }
    }

    mutating func mark(usedWord: Bool, at now: TimeInterval) {
        update(at: now)
        guard phase == .playing, let current = deck.popLast() else { return }
        if usedWord { used.append(current) }
        if deck.isEmpty { advance() }
    }

    private mutating func advance() {
        turns.append(used)
        if turns.count < players { prepare() }
        else { phase = .results }
    }
}

struct KakaTempoTaps {
    private(set) var taps: [TimeInterval] = []
    var measured: Double? {
        guard taps.count >= 4, let first = taps.first, let last = taps.last, last > first else { return nil }
        return 60 * Double(taps.count - 1) / (last - first)
    }

    mutating func tap(at time: TimeInterval) {
        if let previous = taps.last {
            if time - previous < 0.15 { return }
            if time - previous > 1.6 { taps.removeAll() }
        }
        taps.append(time)
        if taps.count > 8 { taps.removeFirst() }
    }

    func meanError(at bpm: Int) -> Int? {
        guard taps.count == 8 else { return nil }
        let beat = 60 / Double(bpm)
        let errors = zip(taps, taps.dropFirst()).map { abs(($0.1 - $0.0) - beat) }
        return Int((errors.reduce(0, +) * 1_000 / Double(errors.count)).rounded())
    }
}
