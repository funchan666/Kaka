import SwiftUI
import Combine
import UIKit

enum KakaPracticeTool: String, Identifiable {
    case relay = "Pass the mic"
    case quiz = "Rhyme rush"
    case bank = "Rhyme book"
    case tempo = "Tap tempo"
    case stage = "Solo rehearsal"
    var id: String { rawValue }
}

struct KakaPracticeShelf: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scene
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var today = KakaWritingPrompt.daily(at: Date())
    @State private var alternate: KakaWritingPrompt?
    let saved: [String: String]
    let write: (KakaWritingPrompt) -> Void
    let resume: (String) -> Void
    let show: (KakaPracticeTool) -> Void

    private var prompt: KakaWritingPrompt { alternate ?? today }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 10) {
                KakaRoomActionGroup {
                    KakaSectionHeading(alternate == nil ? "Daily four" : "Four-bar challenge")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 14) {
                        if alternate != nil {
                            PracticeLink("Today") { switchPrompt(nil) }
                        }
                        PracticeLink("Shuffle") {
                            switchPrompt(KakaWritingPrompt.deck.filter { $0 != prompt && $0 != today }.randomElement())
                        }
                    }
                }
                Button {
                    write(prompt)
                } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        KakaEditorialPhoto(asset: "WritingSession")
                            .aspectRatio(2.45, contentMode: .fit)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(prompt.title)
                                .font(.system(.title, design: .rounded).weight(.heavy))
                                .tracking(-0.7)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(prompt.words.joined(separator: "  ·  "))
                                .font(.headline.weight(.bold))
                                .foregroundStyle(KakaTheme.accent)
                                .fixedSize(horizontal: false, vertical: true)
                            HStack(spacing: 12) {
                                Text("Use all three words in four bars.")
                                    .font(.subheadline)
                                    .foregroundStyle(KakaTheme.muted)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                                KakaNativeImage(asset: "line-pencil.png").scaledToFit()
                                    .frame(width: 21, height: 21)
                                    .foregroundStyle(KakaTheme.base)
                                    .frame(width: 44, height: 44)
                                    .kakaGlass(Circle(), tint: KakaTheme.accent)
                                    .accessibilityHidden(true)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(KakaTheme.ink)
                    .background(KakaTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(KakaPressStyle())
                .id(prompt.title)
                .transition(reduceMotion ? .identity : .opacity.combined(with: .scale(scale: 0.97)))
                if let draftID = saved[prompt.title] {
                    PracticeLink("Open saved four") { resume(draftID) }
                }
            }
            VStack(alignment: .leading, spacing: 12) {
                KakaSectionHeading("Warm up")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10),
                                          count: typeSize >= .xxLarge ? 1 : 2), spacing: 10) {
                    KakaActionTile(title: KakaPracticeTool.relay.rawValue, detail: "Solo or take turns",
                                   icon: "mic", tint: KakaTheme.liveAccent) { show(.relay) }
                    KakaActionTile(title: KakaPracticeTool.quiz.rawValue, detail: "Eight quick rounds",
                                   icon: "ranks", tint: KakaTheme.accent) { show(.quiz) }
                    KakaActionTile(title: KakaPracticeTool.bank.rawValue, detail: "Pick a rhyming pair",
                                   icon: "bookmark", tint: KakaTheme.accent) { show(.bank) }
                    KakaActionTile(title: KakaPracticeTool.tempo.rawValue, detail: "Test your timing",
                                   icon: "signal", tint: KakaTheme.voiceAccent) { show(.tempo) }
                }
            }
        }
        .onChange(of: scene) { if $0 == .active { refreshDay() } }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in refreshDay() }
        .onAppear(perform: refreshDay)
    }

    private func refreshDay() {
        let day = KakaWritingPrompt.daily(at: Date())
        if today != day { today = day; alternate = nil }
    }

    private func switchPrompt(_ next: KakaWritingPrompt?) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.26)) { alternate = next }
    }
}

struct KakaPromptProgress: View {
    @ScaledMetric(relativeTo: .subheadline) private var wordWidth: CGFloat = 94
    let prompt: KakaWritingPrompt
    let lines: [String]

    var body: some View {
        let words = KakaWritingPrompt.words(in: lines)
        let matched = prompt.words.filter { words.contains($0.lowercased()) }
        let complete = matched.count == prompt.words.count &&
            lines.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        VStack(alignment: .leading, spacing: 6) {
            Text(complete ? "Challenge complete" : "\(matched.count) of \(prompt.words.count) words used")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(complete ? KakaTheme.accent : KakaTheme.ink)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: wordWidth), spacing: 6)], alignment: .leading, spacing: 4) {
                ForEach(prompt.words, id: \.self) { word in
                    let hit = matched.contains(word)
                    HStack(spacing: 4) {
                        if hit {
                            KakaNativeImage(asset: "line-check.png")
                                .scaledToFit().frame(width: 14, height: 14).accessibilityHidden(true)
                        }
                        Text(word).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundStyle(hit ? KakaTheme.accent : KakaTheme.muted)
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(hit ? "Used" : "Not used")
                }
            }
        }
    }
}

struct KakaPracticeSheet: View {
    let tool: KakaPracticeTool
    let bpm: Int
    let lines: [String]
    let write: (KakaWritingPrompt) -> Void
    let setTempo: (Int) -> Void

    var body: some View {
        KakaStudioSheet(title: tool.rawValue, art: tool == .stage || tool == .tempo ? .voice : .studio) {
            switch tool {
            case .relay: WordRelayView(write: write)
            case .quiz: RhymeRushView(write: write)
            case .bank: RhymeBookView(write: lines.isEmpty ? write : nil)
            case .tempo: TapTempoView(bpm: bpm, apply: setTempo)
            case .stage: KakaSoloRehearsal(lines: lines, bpm: bpm)
            }
        }
    }
}

private struct PracticeLink: View {
    let label: String
    let action: () -> Void
    init(_ label: String, action: @escaping () -> Void) {
        self.label = label
        self.action = action
    }
    var body: some View {
        Button(action: action) {
            Text(label).font(.subheadline.weight(.semibold))
                .foregroundStyle(KakaTheme.accent)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct PracticeWord: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let word: String

    var body: some View {
        Text(word)
            .font(.system(.largeTitle, design: .rounded).weight(.heavy))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 116)
            .id(word)
            .transition(reduceMotion ? .identity : .opacity.combined(with: .scale(scale: 0.94)))
            .background {
                KakaEditorialPhoto(asset: "VavaRipple")
                    .overlay(.white.opacity(0.46))
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .animation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.86), value: word)
            .accessibilityAddTraits(.isHeader)
    }
}

private struct WordRelayView: View {
    @Environment(\.scenePhase) private var scene
    @State private var game = KakaWordRelay()
    let write: (KakaWritingPrompt) -> Void

    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            switch game.phase {
            case .setup:
                Text("Rap a line with the word on screen. Tap Used for a point or Skip for a new word. Keep your own score, then pass the phone.")
                    .foregroundStyle(KakaTheme.muted)
                Text("Players").font(.headline)
                KakaSectionPicker(titles: ["Solo", "2", "3", "4"], selected: game.players - 1, compact: true) {
                    game.players = $0 + 1
                }
                Text("Time per turn").font(.headline)
                KakaSectionPicker(titles: ["30 sec", "60 sec", "90 sec"], selected: game.seconds / 30 - 1, compact: true) {
                    game.seconds = ($0 + 1) * 30
                }
                KakaStudioButton(title: "Get ready", emphasis: true) { game.begin() }
            case .ready, .paused:
                if game.phase == .ready, let last = game.turns.last {
                    Text("Player \(game.player - 1) used \(last.count) words. Pass the phone.")
                        .foregroundStyle(KakaTheme.accent)
                }
                PracticeWord(word: game.players == 1 ? "Solo" : "Player \(game.player)")
                Text("\(Int(ceil(game.remaining))) seconds left")
                    .foregroundStyle(KakaTheme.muted)
                KakaStudioButton(title: game.phase == .paused ? "Resume" : "Start turn",
                                 icon: "line-play.png", emphasis: true) { game.play(at: now) }
                PracticeLink("Reset game") { game = KakaWordRelay() }
            case .playing:
                HStack {
                    Text("Player \(game.player) · \(game.used.count) used").font(.headline)
                    Spacer()
                    Text("\(Int(ceil(game.remaining)))s")
                        .font(.title2.bold().monospacedDigit()).foregroundStyle(KakaTheme.accent)
                }
                PracticeWord(word: game.word)
                HStack(spacing: 10) {
                    KakaStudioButton(title: "Skip") { game.mark(usedWord: false, at: now) }
                    KakaStudioButton(title: "Used", icon: "line-check.png", emphasis: true) {
                        game.mark(usedWord: true, at: now)
                    }
                }
                PracticeLink("Pause") { game.pause(at: now) }
            case .results: results
            }
        }
        .task(id: game.phase == .playing) {
            while game.phase == .playing && !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: 100_000_000) } catch { return }
                game.update(at: now)
            }
        }
        .onChange(of: scene) { if $0 != .active { game.pause(at: now) } }
        .onDisappear { game.pause(at: now) }
    }

    private var results: some View {
        let best = game.turns.map(\.count).max() ?? 0
        return VStack(alignment: .leading, spacing: 14) {
            Text(game.players == 1 ? "Time’s up" : "Final scores").font(.title.bold())
            ForEach(1...game.turns.count, id: \.self) { player in
                let used = game.turns[player - 1]
                let leads = game.players > 1 && best > 0 && used.count == best
                VStack(alignment: .leading, spacing: 5) {
                    Text("Player \(player) · \(used.count) words" + (leads ? " · Top score" : ""))
                        .font(.headline).foregroundStyle(leads ? KakaTheme.accent : KakaTheme.ink)
                    if !used.isEmpty {
                        let seeds = Array(used.prefix(3))
                        Text(seeds.joined(separator: "   /   ")).foregroundStyle(KakaTheme.muted)
                        PracticeLink("Write with these words") {
                            write(.fromGame(seeds))
                        }
                    }
                }
            }
            KakaStudioButton(title: "Play again", emphasis: true) { game.begin() }
            PracticeLink("Change setup") { game = KakaWordRelay() }
        }
    }
}

private struct RhymeRushView: View {
    @State private var round = KakaRhymes.round()
    @State private var index = 0
    @State private var answer: String?
    @State private var missed: [KakaRhymes.Question] = []
    let write: (KakaWritingPrompt) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if index < round.count {
                let question = round[index]
                Text("Round \(index + 1) of \(round.count)").font(.subheadline.monospacedDigit())
                    .foregroundStyle(KakaTheme.accent)
                Text("Which word rhymes with…").foregroundStyle(KakaTheme.muted)
                PracticeWord(word: question.word)
                ForEach(question.choices, id: \.self) { word in
                    choice(word, for: question)
                }
                if let answer {
                    Text(answer == question.answer ? "That’s a match!" : "\(question.word) rhymes with \(question.answer).")
                        .font(.headline).foregroundStyle(KakaTheme.accent)
                    KakaStudioButton(title: index + 1 == round.count ? "See results" : "Next word", emphasis: true) {
                        self.answer = nil
                        index += 1
                    }
                }
            } else {
                Text("\(round.count - missed.count) of \(round.count) correct").font(.title.bold())
                if !missed.isEmpty {
                    KakaStudioButton(title: "Retry missed words", emphasis: true) {
                        reset(missed.shuffled())
                    }
                }
                KakaStudioButton(title: "New round", emphasis: missed.isEmpty) { reset(KakaRhymes.round()) }
                Text("Pick a pair to write four bars").font(.headline)
                ForEach(round) { pair in
                    KakaStudioRow(title: "\(pair.word)   /   \(pair.answer)",
                                  detail: missed.contains(where: { $0.id == pair.id }) ? "Missed" : nil,
                                  icon: "line-pencil.png", grouped: true) {
                        write(.fromGame([pair.word, pair.answer]))
                    }
                }
            }
        }
    }

    private func choice(_ word: String, for question: KakaRhymes.Question) -> some View {
        let correct = answer != nil && question.answer == word
        let wrong = answer == word && !correct
        return Button {
            guard answer == nil else { return }
            answer = word
            if word != question.answer { missed.append(question) }
        } label: {
            HStack {
                Text(word).font(.headline)
                Spacer()
                if correct {
                    KakaNativeImage(asset: "line-check.png").scaledToFit().frame(width: 20, height: 20)
                        .accessibilityHidden(true)
                } else if wrong {
                    Text("Your pick").font(.caption)
                }
            }
            .foregroundStyle(correct ? KakaTheme.base : (wrong ? KakaTheme.liveAccent : KakaTheme.ink))
            .padding(.horizontal, 16).padding(.vertical, 10)
            .frame(minHeight: 48)
            .modifier(KakaControlSurface(fill: correct ? KakaTheme.accent : KakaTheme.surface))
        }
        .buttonStyle(.plain)
        .accessibilityValue(correct ? "Correct answer" : (wrong ? "Your pick" : ""))
        .disabled(answer != nil)
    }

    private func reset(_ questions: [KakaRhymes.Question]) {
        index = 0
        answer = nil
        missed = []
        round = questions
    }
}

private struct RhymeBookView: View {
    @ScaledMetric(relativeTo: .subheadline) private var wordWidth: CGFloat = 100
    @State private var query = ""
    @State private var copied: String?
    @FocusState private var searching: Bool
    @State private var choosing: [String] = []
    @State private var picks: [String] = []
    let write: ((KakaWritingPrompt) -> Void)?

    var body: some View {
        let families = KakaRhymes.matching(query)
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                KakaNativeImage(asset: "line-search.png").scaledToFit().frame(width: 20, height: 20)
                    .accessibilityHidden(true)
                TextField("Find a word", text: $query)
                    .textInputAutocapitalization(.never).disableAutocorrection(true)
                    .focused($searching).submitLabel(.search)
                    .onSubmit { searching = false }
                if !query.isEmpty {
                    PracticeLink("Clear") { query = "" }
                }
            }
            .frame(minHeight: 48).padding(.horizontal, 12)
            .modifier(KakaControlSurface(fill: KakaTheme.surface))
            Text(write == nil ? "Search by the first letters of a word. Tap any word to copy it." : "Tap a word to copy it, or pick two rhymes for a four-bar challenge.")
                .font(.subheadline).foregroundStyle(KakaTheme.muted)
            if families.isEmpty {
                Text("No match in this collection. Try “light” or “sound”.").font(.headline)
            } else {
                LazyVStack(alignment: .leading, spacing: 16) {
                    ForEach(families, id: \.self) { words in
                        family(words)
                    }
                }
            }
        }
        .task(id: copied) {
            guard let copied else { return }
            do { try await Task.sleep(nanoseconds: 1_500_000_000) } catch { return }
            if self.copied == copied { self.copied = nil }
        }
    }

    private func family(_ words: [String]) -> some View {
        let prefix = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let first = words.first { $0.lowercased().hasPrefix(prefix) } ?? words[0]
        let picking = choosing == words
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(first).font(.title3.bold()).foregroundStyle(KakaTheme.accent)
                Spacer()
                if write != nil {
                    PracticeLink(picking ? "Cancel" : "Pick a pair") {
                        searching = false
                        copied = nil
                        picks = []
                        choosing = picking ? [] : words
                    }
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: wordWidth), spacing: 6)], spacing: 6) {
                ForEach(words, id: \.self) { word in
                    let picked = picking && picks.contains(word)
                    Button {
                        searching = false
                        if picking {
                            if picked { picks.removeAll { $0 == word } }
                            else {
                                if picks.count == 2 { picks.removeFirst() }
                                picks.append(word)
                            }
                            return
                        }
                        UIPasteboard.general.string = word
                        copied = word
                    } label: {
                        Text(copied == word ? "Copied" : word)
                            .font(.subheadline.weight(.medium))
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(picked ? KakaTheme.base : (copied == word ? KakaTheme.accent : KakaTheme.ink))
                            .modifier(KakaControlSurface(fill: picked ? KakaTheme.accent : KakaTheme.surface))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(picking ? "Select \(word)" : "Copy \(word)")
                    .accessibilityAddTraits(picked ? .isSelected : [])
                    .accessibilityValue(copied == word ? "Copied" : "")
                }
            }
            if picking, let write {
                if picks.count == 2 {
                    KakaStudioButton(title: "Write with " + picks.joined(separator: " and "), emphasis: true) {
                        guard picks.count == 2 else { return }
                        write(.fromGame(picks))
                    }
                } else {
                    Text(picks.isEmpty ? "Choose two words above." : "Pick a rhyme for " + picks[0] + ".")
                        .font(.footnote).foregroundStyle(KakaTheme.muted).frame(minHeight: 44)
                }
            }
        }
    }
}

private struct TapTempoView: View {
    let bpm: Int
    let apply: (Int) -> Void
    @State private var mode = 0
    @State private var input = KakaTempoTaps()
    @State private var best: Int?
    @State private var guide: Int?
    @Environment(\.scenePhase) private var scene

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            KakaSectionPicker(titles: ["Find BPM", "Keep time"], selected: mode) {
                mode = $0
                input = KakaTempoTaps()
                guide = nil
            }
            if mode == 0 {
                Text("Tap along to a track. Four taps give an estimate, eight give a steadier reading.")
                    .foregroundStyle(KakaTheme.muted)
                PracticeWord(word: input.measured.map { "\(Int($0.rounded())) BPM" } ?? "Tap to start")
            } else {
                Text("Watch four beats, then tap eight times at the same speed. A smaller timing error is better.")
                    .foregroundStyle(KakaTheme.muted)
                Text("\(bpm) BPM").font(.title.bold().monospacedDigit())
                KakaBeatCount(active: guide)
                KakaStudioButton(title: guide == nil ? "Show four beats" : "Watch the count") {
                    input = KakaTempoTaps()
                    guide = 0
                }
                .disabled(guide != nil)
            }
            if mode == 1, let error = input.meanError(at: bpm) {
                Text("Average miss: \(error) ms").font(.title2.bold().monospacedDigit())
                Text("Best this session: \(best ?? error) ms").foregroundStyle(KakaTheme.accent)
                KakaStudioButton(title: "Try again", emphasis: true) { input = KakaTempoTaps() }
            } else {
                Button {
                    input.tap(at: ProcessInfo.processInfo.systemUptime)
                    if mode == 1, let error = input.meanError(at: bpm) { best = min(best ?? error, error) }
                } label: {
                    VStack(spacing: 6) {
                        Text("Tap").font(.title.bold())
                        Text(mode == 0 && input.taps.count == 8 ? "Last 8 taps" : "\(input.taps.count) of 8")
                            .font(.subheadline.monospacedDigit())
                    }
                    .foregroundStyle(KakaTheme.base)
                    .frame(maxWidth: .infinity, minHeight: 128)
                    .modifier(KakaControlSurface(fill: KakaTheme.accent))
                }
                .buttonStyle(.plain)
                .disabled(guide != nil)
                .opacity(guide == nil ? 1 : 0.5)
                if mode == 0, let measured = input.measured {
                    let rounded = Int(measured.rounded())
                    if (60...180).contains(rounded) {
                        KakaStudioButton(title: "Use \(rounded) BPM for my next verse") { apply(rounded) }
                    } else {
                        Text("Verse tempo needs to be between 60 and 180 BPM. Try tapping at half or double speed.")
                            .foregroundStyle(KakaTheme.muted)
                    }
                }
                PracticeLink("Reset") {
                    input = KakaTempoTaps()
                    guide = nil
                }
            }
        }
        .task(id: guide != nil) {
            guard guide != nil else { return }
            for pulse in 0..<4 {
                guide = pulse
                do { try await Task.sleep(nanoseconds: UInt64(60_000_000_000 / bpm)) }
                catch { return }
            }
            guide = nil
        }
        .onChange(of: scene) { phase in
            if phase != .active { guide = nil }
            if phase != .active && (mode == 0 || input.taps.count < 8) { input = KakaTempoTaps() }
        }
    }
}

/// Keep the keyboard dismissal fixed even when the suggested words need to scroll.
struct KakaBarTools: View {
    let line: String
    let missing: [String]
    let rhymeWord: String?
    let rhymes: [String]
    let hasNext: Bool
    let append: (String) -> Void
    let next: () -> Void
    let done: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            if !missing.isEmpty || !rhymes.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        if !missing.isEmpty { suggestions("To use", missing) }
                        if let rhymeWord, !rhymes.isEmpty {
                            suggestions("Rhymes with \(rhymeWord)", rhymes)
                        }
                    }
                }
            }
            HStack(spacing: 16) {
                Text("\(line.utf16.count)/160")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(line.utf16.count > 160 ? KakaTheme.liveAccent : KakaTheme.muted)
                    .accessibilityLabel("\(line.utf16.count) of 160 characters")
                Spacer(minLength: 0)
                if hasNext { PracticeLink("Next bar", action: next) }
                PracticeLink("Done", action: done)
            }
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private func suggestions(_ title: String, _ words: [String]) -> some View {
        Text(title).font(.caption).foregroundStyle(KakaTheme.muted)
        ForEach(words, id: \.self) { word in
            let length = line.utf16.count + word.utf16.count + (line.isEmpty || line.last?.isWhitespace == true ? 0 : 1)
            Button { append(word) } label: {
                Text(word).font(.subheadline.weight(.semibold))
                    .foregroundStyle(KakaTheme.ink)
                    .padding(.horizontal, 12)
                    .frame(minWidth: 44, minHeight: 32)
                    .background(KakaTheme.ink.opacity(0.12), in: Capsule())
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(length > 160).opacity(length > 160 ? 0.45 : 1)
            .accessibilityLabel("Add \(word) to the end of this bar")
        }
    }
}


struct VavaChallenge: Equatable {
    let prompt: KakaWritingPrompt
    let bpm: Int
}

struct VavaStudioButton: View {
    @EnvironmentObject private var store: KakaNativeStore

    var body: some View {
        Button { store.openStudio() } label: {
            KakaGlyph("write", size: 23)
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(KakaTheme.accent, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(KakaPressStyle())
        .accessibilityLabel(store.studioVisited ? "Resume verse studio" : "Open verse studio")
        .accessibilityHint("Write lyrics or draft with AI.")
    }
}

struct VavaFreestyleLink: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var presenting = false
    var compact = false

    var body: some View {
        Button { presenting = true } label: {
            if compact {
                HStack(spacing: 6) {
                    KakaGlyph("mic", size: 19)
                    Text("Freestyle").font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(KakaTheme.accent)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            } else {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Freestyle")
                            .font(.system(.title2, design: .rounded).weight(.heavy))
                        Text("A new word every bar")
                            .font(.subheadline.weight(.medium))
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    KakaGlyph("play", size: 22)
                        .foregroundStyle(KakaTheme.accent)
                        .frame(width: 48, height: 48)
                        .background(KakaTheme.surface, in: Circle())
                }
                .padding(18)
                .frame(maxWidth: .infinity, minHeight: 112)
                .foregroundStyle(KakaTheme.ink)
                .multilineTextAlignment(.leading)
                .background {
                    KakaEditorialPhoto(asset: "VavaFreestyleMic", alignment: .leading)
                        .overlay(LinearGradient(colors: [.white.opacity(0.40), .white.opacity(0.55), .clear],
                                                startPoint: .leading, endPoint: .trailing))
                        .overlay(.white.opacity(typeSize >= .xxLarge ? 0.62 : 0))
                }
                .clipShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(KakaPressStyle())
        .sheet(isPresented: $presenting) { VavaFreestyle() }
    }
}

struct VavaFreestyle: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scene
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var bars = 8
    @State private var tempo = 92
    @State private var words = Array(KakaWritingPrompt.relayWords.shuffled().prefix(16))
    @State private var start: TimeInterval?
    @State private var elapsed: TimeInterval = 0
    @State private var beat = 0

    private var finished: Bool { beat >= bars * 4 }
    private var position: Int { min(bars - 1, beat / 4) }
    private var current: String { words[position] }

    var body: some View {
        KakaStudioSheet(title: "Freestyle") {
            VStack(spacing: 16) {
                Text(finished ? "Set complete" : "Bar \(position + 1) of \(bars)")
                    .font(.headline.monospacedDigit()).foregroundStyle(KakaTheme.accent)
                Text(current.capitalized)
                    .font(.system(size: 55, weight: .heavy, design: .rounded))
                    .minimumScaleFactor(0.42).lineLimit(1)
                    .id(current)
                    .transition(reduceMotion ? .identity : .opacity.combined(with: .scale(scale: 0.93)))
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: current)
                HStack(spacing: 8) {
                    ForEach(0..<4, id: \.self) { index in
                        let active = !finished && index == beat % 4
                        Text(String(index + 1))
                            .font(.headline.bold())
                            .foregroundStyle(active ? .white : KakaTheme.ink)
                            .frame(width: 44, height: 44)
                            .background(active ? KakaTheme.accent : Color.white.opacity(0.74), in: Circle())
                            .scaleEffect(active && !reduceMotion ? 1.08 : 1)
                            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: active)
                    }
                }
                .accessibilityHidden(true)
                Text(position + 1 < bars ? "Up next · " + words[position + 1] : "Last word")
                    .font(.subheadline.weight(.semibold))
            }
            .padding(.vertical, 30).padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .background {
                KakaEditorialPhoto(asset: "VavaRipple")
                    .overlay(.white.opacity(0.48))
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            if beat > 0 {
                Text(words.prefix(position + 1).joined(separator: "  ·  "))
                    .font(.subheadline).foregroundStyle(KakaTheme.muted)
            } else {
                Text("Rap a line in four beats. Follow the count, then switch to the next word.")
                    .foregroundStyle(KakaTheme.muted)
            }
            choices("Tempo", values: [76, 92, 108, 128], unit: "BPM", value: $tempo)
            choices("Length", values: [4, 8, 16], unit: "bars", value: $bars)
            KakaRoomActionGroup {
                KakaStudioButton(title: "Shuffle") {
                    reset()
                    words = Array(KakaWritingPrompt.relayWords.shuffled().prefix(16))
                }
                .disabled(start != nil)
                KakaStudioButton(title: start != nil ? "Pause" : finished ? "Replay" : elapsed > 0 ? "Resume" : "Start",
                                 icon: start != nil ? "line-stop.png" : "line-play.png", emphasis: true) {
                    if start != nil { pause() }
                    else {
                        if finished { reset() }
                        start = ProcessInfo.processInfo.systemUptime
                    }
                }
            }
            if start == nil {
                KakaStudioButton(title: "Write four bars with “\(current)”", icon: "line-write.png") {
                    dismiss()
                    store.openStudio(challenge: VavaChallenge(prompt: .fromGame([current]), bpm: tempo))
                }
            }
        }
        .task(id: start) {
            guard let origin = start else { return }
            let interval = 60.0 / Double(tempo)
            while !Task.isCancelled && self.start == origin {
                let played = elapsed + ProcessInfo.processInfo.systemUptime - origin
                beat = min(bars * 4, Int(played / interval))
                if finished { start = nil; break }
                let remaining = max(0.005, Double(beat + 1) * interval - played)
                try? await Task.sleep(nanoseconds: UInt64(remaining * 1_000_000_000))
            }
        }
        .onChange(of: scene) { if $0 != .active { pause() } }
        .onDisappear { pause() }
    }

    private func choices(_ title: String, values: [Int], unit: String, value: Binding<Int>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(title) · \(unit)").font(.subheadline.bold())
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: typeSize.isAccessibilitySize ? 2 : values.count)) {
                ForEach(values, id: \.self) { number in
                    let selected = number == value.wrappedValue
                    Button {
                        if !selected { reset(); value.wrappedValue = number }
                    } label: {
                        Text(String(number)).font(.headline.monospacedDigit())
                            .foregroundStyle(selected ? .white : KakaTheme.ink)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(selected ? KakaTheme.accent : KakaTheme.surface, in: Capsule())
                    }
                    .buttonStyle(KakaPressStyle())
                    .accessibilityLabel("\(number) \(unit)")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .disabled(start != nil)
        }
    }

    private func pause() {
        if let start { elapsed += ProcessInfo.processInfo.systemUptime - start }
        start = nil
    }

    private func reset() {
        start = nil
        elapsed = 0
        beat = 0
    }
}


/// A cue is a draft, never a message until the existing chat composer sends it.
struct VavaCypherInvite: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var prompt = KakaWritingPrompt.daily(at: Date())
    @State private var pair = false
    let insert: (String) -> Void

    private var invitation: String {
        if pair {
            return "Let’s trade bars about “\(prompt.title)”. I’ll start with \(prompt.words[0]), you finish with \(prompt.words[1])."
        }
        return "Four bars, three words: \(prompt.words.joined(separator: ", ")). Who’s got the first verse?"
    }

    var body: some View {
        KakaStudioSheet(title: "Start a cypher") {
            KakaRoomActionGroup {
                KakaStudioButton(title: "Four bars", emphasis: !pair) { pair = false }
                KakaStudioButton(title: "Trade lines", emphasis: pair) { pair = true }
            }
            VStack(alignment: .leading, spacing: 14) {
                KakaEditorialPhoto(asset: "WritingSession").aspectRatio(2.35, contentMode: .fit)
                Text(invitation)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .padding(.horizontal, 16)
                    .fixedSize(horizontal: false, vertical: true)
                    .id(invitation)
                    .transition(.opacity)
                Button {
                    if let other = KakaWritingPrompt.deck.filter({ $0 != prompt }).randomElement() {
                        prompt = other
                    }
                } label: {
                    HStack {
                        KakaGlyph("signal", size: 20)
                        Text("New prompt").font(.subheadline.bold())
                    }
                    .foregroundStyle(KakaTheme.accent)
                    .frame(minHeight: 44)
                    .padding(.horizontal, 16)
                }
                .buttonStyle(KakaPressStyle())
            }
            .padding(.bottom, 8)
            .background(KakaTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: invitation)
            KakaStudioButton(title: "Add to message", icon: "line-write.png", emphasis: true) {
                insert(invitation)
                dismiss()
            }
        }
    }
}
