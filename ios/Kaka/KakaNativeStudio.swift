import SwiftUI
import UIKit

struct KakaStudioIssue: LocalizedError {
    let text: String
    var errorDescription: String? { text }
}

private enum KakaStudioCopy {
    static let styles = ["freestyle": "Freestyle", "story": "Storytelling", "punch": "Punchlines"]
    static let cues = ["breathe": "Breathe at the end", "tight": "Keep phrases short", "pick-up": "Enter on beat one"]
    static let error = KakaTheme.liveAccent

    static func text(_ value: String, limit: Int) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        var remaining = limit
        return String(trimmed.prefix {
            remaining -= $0.utf16.count
            return remaining >= 0
        })
    }

    static func remoteURL(_ value: Any?) -> URL? {
        guard let string = value as? String, let url = URL(string: string), url.scheme == "https",
              url.host != nil, url.user == nil, url.password == nil else { return nil }
        return url
    }
}

private struct KakaVerseScore: Equatable {
    struct Bar: Equatable {
        let section: String
        var text: String
        let rhyme: String
        let cue: String

        init(blankAt index: Int, scheme: String) {
            section = "verse"
            text = ""
            let pair = scheme == "AABB" ? (index % 4) / 2 : index % 2
            rhyme = String(Array("ABCDEFGH")[2 * (index / 4) + pair])
            cue = index.isMultiple(of: 4) ? "pick-up" : (index % 4 == 3 ? "breathe" : "tight")
        }

        init?(_ row: [String: Any], serviceResponse: Bool = false) {
            guard let section = row["section"] as? String, ["verse", "hook"].contains(section),
                  let text = row["text"] as? String, (1...160).contains(text.utf16.count),
                  let rhyme = row["rhyme"] as? String, (1...4).contains(rhyme.utf16.count),
                  let cue = row["cue"] as? String, (1...24).contains(cue.utf16.count) else { return nil }
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if serviceResponse {
                guard !trimmed.isEmpty, rhyme.range(of: "^[a-zA-Z]{1,4}$", options: .regularExpression) != nil,
                      KakaStudioCopy.cues[cue] != nil else { return nil }
            }
            self.section = section
            self.text = serviceResponse ? trimmed : text
            self.rhyme = rhyme
            self.cue = cue
        }
    }

    var id: String
    let topic: String
    let style: String
    let bpm: Int
    let scheme: String
    let roomID: String?
    var bars: [Bar]
    var createdAt: Double
    var updatedAt: Double

    init(topic: String, style: String, bpm: Int, scheme: String, roomID: String?, bars: [Bar]) {
        let now = Date().timeIntervalSince1970 * 1_000
        self.init(id: UUID().uuidString.lowercased(), topic: topic, style: style, bpm: bpm,
                  scheme: scheme, roomID: roomID, bars: bars, createdAt: now, updatedAt: now)
    }

    private init(id: String, topic: String, style: String, bpm: Int, scheme: String, roomID: String?,
                 bars: [Bar], createdAt: Double, updatedAt: Double) {
        self.id = id
        self.topic = topic
        self.style = style
        self.bpm = bpm
        self.scheme = scheme
        self.roomID = roomID
        self.bars = bars
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    init?(_ row: [String: Any]) {
        guard let id = row["id"] as? String, let topic = row["topic"] as? String,
              let style = row["style"] as? String, KakaStudioCopy.styles[style] != nil,
              let bpm = row["bpm"] as? Int, (60...180).contains(bpm),
              let scheme = row["scheme"] as? String, ["AABB", "ABAB"].contains(scheme),
              let raw = row["bars"] as? [[String: Any]], [4, 8, 16].contains(raw.count),
              let createdAt = row["createdAt"] as? Double, let updatedAt = row["updatedAt"] as? Double else { return nil }
        let bars = raw.compactMap { Bar($0) }
        guard bars.count == raw.count else { return nil }
        self.init(id: id, topic: topic, style: style, bpm: bpm, scheme: scheme,
                  roomID: row["roomID"] as? String, bars: bars, createdAt: createdAt, updatedAt: updatedAt)
    }

    var record: [String: Any] {
        let rows: [[String: Any]] = bars.enumerated().map { index, bar in
            ["index": index + 1, "section": bar.section, "text": bar.text, "rhyme": bar.rhyme, "cue": bar.cue]
        }
        let source: Any = roomID.map { $0 as Any } ?? NSNull()
        return ["id": id, "topic": topic, "style": style, "bpm": bpm, "scheme": scheme,
                "roomID": source, "bars": rows, "createdAt": createdAt, "updatedAt": updatedAt]
    }

    var detail: String {
        "\(KakaStudioCopy.styles[style] ?? style) · \(bpm) BPM · \(bars.count) bars"
    }
}

struct KakaStudioButton: View {
    let title: String
    var icon: String? = nil
    var emphasis = false
    var destructive = false
    let action: () -> Void

    var body: some View {
        let tint = destructive ? KakaTheme.liveAccent : KakaTheme.accent
        return Button(role: destructive ? .destructive : nil, action: action) {
            HStack(spacing: 8) {
                if let icon {
                    KakaNativeImage(asset: icon)
                        .scaledToFit()
                        .frame(width: 21, height: 21)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.subheadline.weight(emphasis ? .bold : .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(emphasis ? KakaTheme.surface : (destructive ? tint : KakaTheme.ink))
            .padding(.horizontal, 15)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(emphasis ? tint : (destructive ? tint.opacity(0.08) : KakaTheme.control), in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(KakaPressStyle())
    }
}

private struct KakaStudioIconButton: View {
    let title: String
    let image: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            KakaNativeImage(asset: image)
                .scaledToFit()
                .frame(width: 21, height: 21)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(KakaPressStyle())
        .accessibilityLabel(title)
    }
}

struct KakaStudioSheet<Content: View>: View {
    let title: String
    var art: VavaSheetArt = .studio
    var locked = false
    @ViewBuilder let content: Content

    var body: some View {
        VavaSheetFrame(maxWidth: 556, spacing: 16) {
            VavaSheetHeader(title: title, art: art, locked: locked, maxWidth: 556) { EmptyView() }
        } content: {
            content
        }
    }
}

private struct KakaStudioDecision {
    let title: String
    let detail: String
    let button: String
    var destructive = false
    let confirmed: () -> Void
}

private struct KakaStudioDecisionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let decision: KakaStudioDecision

    var body: some View {
        KakaStudioSheet(title: decision.title, art: decision.destructive ? .account : .studio) {
            Text(decision.detail)
                .font(.body)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            KakaStudioButton(title: decision.button, emphasis: true, destructive: decision.destructive) {
                dismiss()
                decision.confirmed()
            }
            KakaStudioButton(title: "Cancel") { dismiss() }
        }
        .modifier(VavaSheetPresentation(height: 336))
    }
}

// The dock fits its content until a keyboard or a short pane would obscure the lyrics.
private struct KakaComposerHeight: PreferenceKey {
    static var defaultValue: CGFloat { 0 }

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct KakaNativeNotebookView: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var topicFocused: Bool
    @FocusState private var focusedBar: Int?
    @State private var composerHeight: CGFloat = 150
    @State private var topic = ""
    @State private var tempo = "92"
    @State private var length = 8
    @State private var style = "freestyle"
    @State private var scheme = "AABB"
    @State private var sourceRoomID: String?
    @State private var score: KakaVerseScore?
    @State private var saved: KakaVerseScore?
    @State private var generating: String?
    @State private var generation: UUID?
    @State private var saving = false
    @State private var error = ""
    @State private var settings = false
    @State private var choosingRoom = false
    @State private var practiceTool: KakaPracticeTool?
    @State private var writingPrompt: KakaWritingPrompt?
    @State private var decision: KakaStudioDecision?

    private static let starterTopics = ["The last train home", "A win nobody saw", "Back on the mic", "A promise to my crew"]

    private var rooms: [KakaNativeRoom] {
        store.knownRooms.values.filter { !store.isHidden($0.id) }.sorted {
            $0.title.localizedStandardCompare($1.title) == .orderedAscending
        }
    }

    private var prompts: [KakaNativeRoom] {
        rooms.filter {
            !$0.topic.isEmpty && $0.topic.caseInsensitiveCompare($0.title) != .orderedSame
                && $0.topic.caseInsensitiveCompare($0.host?.name ?? "") != .orderedSame
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let gutter: CGFloat = geometry.size.width < 350 ? 16 : 20
            let contentWidth = max(1, min(560, geometry.size.width - gutter * 2))
            let stackActions = textSize > .large || contentWidth < 316
            let hasOutput = generating != nil || score != nil
            ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        if let generating {
                            generationStatus(generating)
                        } else if let score {
                            result(score, stacked: stackActions)
                        } else {
                            opening(stacked: stackActions, width: contentWidth)
                        }
                    }
                    .frame(maxWidth: 560)
                    .padding(.horizontal, gutter)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity)
                    .id("verse-top")
                }
                .onChange(of: score?.id) { _ in
                    focusedBar = nil
                    reader.scrollTo("verse-top", anchor: .top)
                }
                .onChange(of: focusedBar) { index in
                    if let index { reader.scrollTo("lyric-\(index)", anchor: .center) }
                }
                .onChange(of: generating) { _ in reader.scrollTo("verse-top", anchor: .top) }
                .onChange(of: topicFocused) { focused in
                    if focused && !hasOutput { reader.scrollTo("verse-top", anchor: .top) }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let index = focusedBar, let current = score, current.bars.indices.contains(index), generating == nil {
                    barTools(current, index: index)
                        .padding(.horizontal, 14)
                        .frame(maxWidth: 560)
                        .kakaGlass(RoundedRectangle(cornerRadius: 23, style: .continuous))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .frame(maxWidth: .infinity)
                } else if hasOutput {
                    ScrollView {
                        composer(stacked: stackActions, compact: true)
                            .frame(maxWidth: 560)
                            .padding(.horizontal, gutter)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity)
                            .background {
                                GeometryReader { content in
                                    Color.clear.preference(key: KakaComposerHeight.self, value: content.size.height)
                                }
                            }
                    }
                    .frame(height: min(composerHeight, max(0, geometry.size.height * 0.55)))
                    .onPreferenceChange(KakaComposerHeight.self) { height in
                        if height > 0 { composerHeight = height.rounded(.up) }
                    }
                    .background(KakaTheme.base)
                    .overlay(alignment: .top) { trackDivider }
                }
            }
        }
        .foregroundStyle(KakaTheme.ink)
        .onAppear(perform: consumeNavigation)
        .onChange(of: store.studioOpen) { open in
            if !open { topicFocused = false; focusedBar = nil }
        }
        .onChange(of: store.studioChallenge) { _ in consumeNavigation() }
        .onChange(of: store.verseRoom?.id) { _ in consumeNavigation() }
        .onChange(of: store.verseDraftID) { _ in consumeNavigation() }
        .onChange(of: draftsInStorage) { ids in
            guard let saved, score?.id == saved.id, !ids.contains(saved.id), !saving else { return }
            if score == saved {
                score = nil
            } else {
                score?.id = UUID().uuidString.lowercased()
                score?.createdAt = Date().timeIntervalSince1970 * 1_000
            }
            self.saved = nil
        }
        .fullScreenCover(isPresented: $settings) { settingsSheet }
        .fullScreenCover(isPresented: $choosingRoom) { practiceSheet }
        .fullScreenCover(item: $practiceTool) { tool in
            KakaPracticeSheet(tool: tool, bpm: score?.bpm ?? practiceTempo,
                              lines: score?.bars.map(\.text) ?? [], write: startFour) { measured in
                tempo = String(measured)
                error = ""
                practiceTool = nil
            }
        }
        .fullScreenCover(isPresented: Binding(get: { decision != nil }, set: { if !$0 { decision = nil } })) {
            if let decision { KakaStudioDecisionSheet(decision: decision) }
        }
    }

    private var draftsInStorage: Set<String> {
        Set((store.record["scores"] as? [[String: Any]] ?? []).compactMap { $0["id"] as? String })
    }

    private var practiceTempo: Int {
        guard let value = Int(tempo), (60...180).contains(value) else { return 92 }
        return value
    }

    private var savedFours: [String: String] {
        let drafts = store.record["scores"] as? [[String: Any]] ?? []
        var newest: [String: String] = [:]
        for draft in drafts.compactMap({ KakaVerseScore($0) }).sorted(by: { $0.updatedAt < $1.updatedAt })
            where draft.bars.count == 4 {
            newest[draft.topic] = draft.id
        }
        return newest
    }

    private func opening(stacked: Bool, width: CGFloat) -> some View {
        let topics = prompts
        return VStack(alignment: .leading, spacing: 24) {
            composer(stacked: stacked)
            starterTopicsRow
            if !topics.isEmpty {
                roomPrompts(topics, width: width)
            }
            KakaPracticeShelf(saved: savedFours, write: startFour, resume: { id in
                topicFocused = false
                store.openDraft(id)
            }, show: { tool in
                topicFocused = false
                practiceTool = tool
            })
        }
    }

    private var starterTopicsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Self.starterTopics, id: \.self) { suggestion in
                    let selected = topic == suggestion && sourceRoomID == nil
                    Button {
                        topic = suggestion
                        sourceRoomID = nil
                        error = ""
                        topicFocused = true
                    } label: {
                        HStack(spacing: 7) {
                            KakaGlyph(selected ? "check" : "pencil", size: 16)
                            Text(suggestion).font(.subheadline.weight(.semibold))
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .frame(minHeight: 44)
                        .foregroundStyle(selected ? KakaTheme.base : KakaTheme.accent)
                        .background(selected ? KakaTheme.accent : KakaTheme.accent.opacity(0.08), in: Capsule())
                        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: selected)
                    }
                    .buttonStyle(KakaPressStyle())
                    .accessibilityLabel("Use prompt: \(suggestion)")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
        .accessibilityLabel("Writing ideas")
    }

    private func roomPrompts(_ topics: [KakaNativeRoom], width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            KakaSectionHeading("From the rooms")
            if textSize.isAccessibilitySize || topics.count == 1 {
                LazyVStack(spacing: 8) {
                    ForEach(topics) { room in roomPrompt(room) }
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 10) {
                        ForEach(topics) { room in
                            roomPrompt(room).frame(width: min(312, width * 0.84))
                        }
                    }
                }
            }
        }
    }

    private func roomPrompt(_ room: KakaNativeRoom) -> some View {
        let color = room.kind == .live ? KakaTheme.liveAccent : KakaTheme.voiceAccent
        return Button {
            fill(from: room)
            topicFocused = true
        } label: {
            HStack(spacing: 10) {
                KakaPortrait(url: room.host?.portrait ?? room.cover, size: 44)
                VStack(alignment: .leading, spacing: 4) {
                    Text(room.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(color)
                        .lineLimit(1)
                    Text(room.topic)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(textSize.isAccessibilitySize ? nil : 2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                KakaNativeImage(asset: "line-pencil.png")
                    .scaledToFit().frame(width: 18, height: 18)
                    .foregroundStyle(KakaTheme.muted)
                    .accessibilityHidden(true)
            }
            .multilineTextAlignment(.leading)
            .padding(14)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(room.topic), from \(room.title)")
        .accessibilityHint("Uses this room’s topic and verse settings")
    }

    private func generationStatus(_ topic: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                KakaRhythmProgress(title: "Drafting your verse").accessibilityHidden(true)
                Text("Drafting your verse…")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(KakaTheme.accent)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            Text(topic)
                .font(.title2.weight(.bold))
                .accessibilityAddTraits(.isHeader)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(18)
    }

    private var trackDivider: some View {
        KakaTheme.line.frame(height: 0.5)
            .accessibilityHidden(true)
    }

    private func result(_ current: KakaVerseScore, stacked: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text(current.topic)
                    .font(.title2.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(current.detail) · 4/4 time · \(current.scheme)")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(KakaTheme.accent)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(alignment: .firstTextBaseline, spacing: 16) {
                    Button(action: closeEditor) {
                        Text("Back to studio")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(KakaTheme.ink)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(saving)
                    Spacer(minLength: 0)
                    Button {
                        topic = current.topic
                        topicFocused = true
                    } label: {
                        Text("Reuse topic")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(KakaTheme.accent)
                            .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Reuse topic: \(current.topic)")
                }
            }
            .padding(.horizontal, 2)
            if let writingPrompt {
                KakaPromptProgress(prompt: writingPrompt, lines: current.bars.map(\.text))
            }
            if stacked {
                VStack(spacing: 8) { practiceActions }
            } else {
                HStack(spacing: 8) { practiceActions }
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(current.bars.indices, id: \.self) { index in
                    let bar = current.bars[index]
                    if index == 0 || current.bars[index - 1].section != bar.section {
                        Text(bar.section == "hook" ? "Hook" : "Verse")
                            .font(.headline)
                            .foregroundStyle(KakaTheme.accent)
                            .padding(.top, 13)
                            .accessibilityAddTraits(.isHeader)
                    }
                    HStack(alignment: .top, spacing: 10) {
                        Text(String(format: "%02d", index + 1))
                            .font(.system(.caption, design: .monospaced).weight(.semibold))
                            .foregroundStyle(KakaTheme.accent)
                            .frame(minWidth: 24, alignment: .trailing)
                            .padding(.top, 10)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            TextEditor(text: Binding(
                                get: { score?.bars[safeStudio: index]?.text ?? "" },
                                set: { if score?.bars.indices.contains(index) == true {
                                    score?.bars[index].text = $0
                                }}
                            ))
                            .focused($focusedBar, equals: index)
                            .modifier(KakaStudioEditor())
                            .frame(minHeight: textSize.isAccessibilitySize ? 132 : 66)
                            .overlay(alignment: .topLeading) {
                                if bar.text.isEmpty {
                                    Text("Write bar \(index + 1)")
                                        .foregroundStyle(KakaTheme.muted)
                                        .padding(.horizontal, 5).padding(.vertical, 8)
                                        .allowsHitTesting(false).accessibilityHidden(true)
                                }
                            }
                            .accessibilityLabel("Lyrics for bar \(index + 1)")
                            Text("Rhyme · -\(bar.rhyme) · \(KakaStudioCopy.cues[bar.cue] ?? bar.cue)")
                                .font(.caption).foregroundStyle(KakaTheme.muted)
                        }
                    }
                    .padding(.vertical, 7)
                    .id("lyric-\(index)")
                    if index < current.bars.count - 1 {
                        trackDivider
                    }
                }
            }
            .padding(.bottom, 8)
            .overlay(alignment: .top) { trackDivider }
            if stacked {
                VStack(spacing: 8) { resultActions }
            } else {
                HStack(spacing: 8) { resultActions }
            }
        }
    }

    private func barTools(_ current: KakaVerseScore, index: Int) -> some View {
        let bar = current.bars[index]
        let partner = current.bars.indices.first { $0 != index && current.bars[$0].rhyme == bar.rhyme }
        let end: String? = partner.flatMap { pairedIndex in
            let words = current.bars[pairedIndex].text.lowercased().split { !$0.isLetter }
            return words.last.map { String($0) }
        }
        let matches = end.map { KakaRhymes.suggestions(for: $0) } ?? []
        let used = KakaWritingPrompt.words(in: current.bars.map(\.text))
        let missing = writingPrompt?.words.filter { !used.contains($0.lowercased()) } ?? []
        return KakaBarTools(line: bar.text, missing: missing, rhymeWord: end, rhymes: matches,
                            hasNext: index + 1 < current.bars.count, append: { word in
            guard score?.id == current.id, let text = score?.bars[safeStudio: index]?.text else { return }
            let spaced = text.isEmpty || text.last?.isWhitespace == true ? word : " " + word
            guard (text + spaced).utf16.count <= 160 else { return }
            score?.bars[index].text += spaced
        }, next: { focusedBar = index + 1 }, done: { focusedBar = nil })
    }

    @ViewBuilder
    private var practiceActions: some View {
        KakaStudioButton(title: "Solo rehearsal", icon: "line-play.png") {
            focusedBar = nil
            practiceTool = .stage
        }
        KakaStudioButton(title: "Rhyme book", icon: "line-bookmark.png") {
            focusedBar = nil
            practiceTool = .bank
        }
    }

    @ViewBuilder
    private var resultActions: some View {
        KakaStudioButton(title: saving ? "Saving…" : "Save draft", icon: "line-bookmark.png", emphasis: true) {
            Task { await save() }
        }
        .disabled(saving)
        KakaStudioButton(title: "In a room", icon: "line-voice.png") { choosingRoom = true }
            .accessibilityLabel("Rehearse in a voice room")
    }

    private func composer(stacked: Bool, compact: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: compact ? 7 : 10) {
                topicField(compact: compact)
                if !compact {
                    KakaTheme.line.frame(height: 1).accessibilityHidden(true)
                }
                if stacked {
                    VStack(alignment: .trailing, spacing: 6) {
                        verseSettingsButton
                        draftVerseButton(compact: compact)
                    }
                } else {
                    HStack(spacing: 8) {
                        verseSettingsButton
                        draftVerseButton(compact: compact)
                    }
                }
            }
            .foregroundStyle(KakaTheme.ink)
            .padding(compact ? 0 : 17)
            .background(compact ? Color.clear : KakaTheme.surface,
                        in: RoundedRectangle(cornerRadius: 24, style: .continuous))

            if !error.isEmpty {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(KakaStudioCopy.error)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !compact {
                Text("Draft verse shares your topic and settings with Groq.")
                    .font(.caption)
                    .foregroundStyle(KakaTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                KakaStudioButton(title: "Write it myself", icon: "line-pencil.png") {
                    startWriting()
                }
            }
        }
    }

    private func topicField(compact: Bool) -> some View {
        let count = topic.trimmingCharacters(in: .whitespacesAndNewlines).utf16.count
        let secondary = KakaTheme.muted
        let warning = KakaStudioCopy.error
        return VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline) {
                Text(compact ? "Topic" : "What’s your verse about?")
                    .font(compact ? .caption.weight(.semibold) : .subheadline.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 4)
                Text("\(count)/32")
                    .font(.system(.caption, design: .monospaced).weight(.medium))
                    .foregroundStyle(count > 32 ? warning : secondary)
                    .accessibilityLabel("\(count) of 32 topic characters")
            }
            TextField("Verse topic", text: $topic, prompt: Text("A midnight train…").foregroundColor(secondary))
                .textFieldStyle(.plain)
                .font(compact ? .body : .system(.title2, design: .rounded).weight(.semibold))
                .foregroundColor(KakaTheme.ink)
                .tint(KakaTheme.accent)
                .submitLabel(.go)
                .focused($topicFocused)
                .onSubmit(submit)
                .onChange(of: topic) { _ in error = "" }
                .padding(.horizontal, compact ? 12 : 0)
                .padding(.vertical, 8)
                .frame(minHeight: compact ? 46 : 64)
                .background(compact ? KakaTheme.surface : Color.clear,
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    if compact && topicFocused {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(KakaTheme.accent, lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                }

            if let sourceRoomID, let room = store.knownRooms[sourceRoomID] {
                HStack(spacing: 6) {
                    KakaPortrait(url: room.host?.portrait ?? room.cover, size: 22)
                    Text(room.title)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(secondary)
                        .lineLimit(1)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Source room: \(room.title)")
            }
        }
    }

    private var verseSettingsButton: some View {
        Button {
            topicFocused = false
            settings = true
        } label: {
            HStack(spacing: 8) {
                KakaNativeImage(asset: "line-sliders.png")
                    .scaledToFit()
                    .frame(width: 21, height: 21)
                    .accessibilityHidden(true)
                Text("\(tempo) BPM · \(length) bars")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Verse settings")
        .accessibilityValue("\(tempo) BPM, \(length) bars")
    }

    private func draftVerseButton(compact: Bool) -> some View {
        let busy = generating != nil || saving
        return Button(action: submit) {
            HStack(spacing: 7) {
                KakaNativeImage(asset: "line-write.png")
                    .scaledToFit()
                    .frame(width: 20, height: 20)
                    .accessibilityHidden(true)
                Text(generating == nil ? "Draft verse" : "Drafting…")
                    .font(.subheadline.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 8)
            .frame(minHeight: 46)
            .foregroundStyle(KakaTheme.base)
            .background(KakaTheme.accent, in: Capsule())
        }
        .buttonStyle(KakaPressStyle())
        .disabled(busy)
        .accessibilityLabel(generating == nil ? "Draft verse" : "Drafting verse")
    }

    private var settingsSheet: some View {
        KakaStudioSheet(title: "Verse settings") {
            KakaRoomActionGroup {
                HStack(spacing: 10) {
                    KakaGlyph("signal", size: 21).foregroundStyle(KakaTheme.voiceAccent)
                    Text("Tempo").font(.headline)
                }
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    TextField("60–180", text: $tempo)
                        .keyboardType(.numberPad)
                        .font(.system(.title2, design: .rounded).weight(.bold).monospacedDigit())
                        .foregroundStyle(KakaTheme.accent)
                        .multilineTextAlignment(.trailing)
                        .frame(minWidth: 72, minHeight: 44)
                        .accessibilityLabel("Tempo in BPM")
                    Text("BPM").font(.subheadline.bold()).foregroundStyle(KakaTheme.muted)
                }
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 14)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            choices("Style", values: ["freestyle", "story", "punch"], selection: $style) {
                KakaStudioCopy.styles[$0] ?? $0
            }
            choices("Rhyme scheme", values: ["AABB", "ABAB"], selection: $scheme) { $0 }
            choices("Length", values: [4, 8, 16], selection: $length) { "\($0) bars" }
        }
        .modifier(VavaSheetPresentation(height: 568))
    }

    private func choices<T: Hashable>(_ title: String, values: [T], selection: Binding<T>,
                                      label: @escaping (T) -> String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            KakaRoomActionGroup {
                ForEach(values, id: \.self) { value in
                    let selected = value == selection.wrappedValue
                    Button {
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) {
                            selection.wrappedValue = value
                        }
                    } label: {
                        HStack(spacing: 4) {
                            if selected { KakaGlyph("check", size: 14) }
                            Text(label(value))
                                .font(.footnote.weight(.semibold))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .foregroundStyle(selected ? .white : KakaTheme.ink)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(selected ? KakaTheme.accent : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(KakaPressStyle())
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(5)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
        }
    }

    private var practiceSheet: some View {
        KakaStudioSheet(title: "Rehearse in a room", art: .voice) {
            let choices = rooms.filter { $0.kind == .voice }
            if choices.isEmpty {
                Text("No voice rooms are available right now.").foregroundStyle(KakaTheme.muted)
                KakaStudioButton(title: "Browse voice rooms") {
                    choosingRoom = false
                    store.select(.voice)
                }
            }
            ForEach(choices) { room in
                KakaStudioRow(title: room.title, detail: room.format, icon: "line-voice.png", cover: room.cover) {
                    guard let score else { return }
                    choosingRoom = false
                    store.rehearse(score.record, in: room)
                }
            }
        }
        .modifier(VavaSheetPresentation())
    }

    private func fill(from room: KakaNativeRoom) {
        topic = KakaStudioCopy.text(room.topic, limit: 32)
        tempo = room.bpm.map { String($0) } ?? tempo
        style = KakaStudioCopy.styles[room.style] == nil ? "freestyle" : room.style
        scheme = "AABB"
        length = 8
        sourceRoomID = room.id
        error = ""
    }

    private func consumeNavigation() {
        if let challenge = store.studioChallenge {
            store.studioChallenge = nil
            guard generating == nil, !saving else {
                store.notify("Finish the current draft first.")
                return
            }
            let start = {
                resetEditor()
                tempo = String(challenge.bpm)
                startFour(challenge.prompt)
            }
            if score != saved || !topic.isEmpty {
                decision = KakaStudioDecision(title: "Start a new four?",
                    detail: "This replaces your unsaved work. Your saved drafts stay in your library.",
                    button: "Start writing", confirmed: start)
            } else {
                start()
            }
            return
        }
        if let room = store.verseRoom {
            store.verseRoom = nil
            fill(from: room)
        }
        guard let id = store.verseDraftID else { return }
        store.verseDraftID = nil
        let rows = store.record["scores"] as? [[String: Any]] ?? []
        guard let row = rows.first(where: { $0["id"] as? String == id }), let draft = KakaVerseScore(row) else {
            store.notify("This draft is no longer available.")
            return
        }
        if let score, score.id != draft.id, score != saved {
            decision = KakaStudioDecision(title: "Open another draft?",
                                          detail: "Opening another draft will discard your unsaved changes.",
                                          button: "Open draft") { open(draft) }
        } else {
            open(draft)
        }
    }

    private func open(_ draft: KakaVerseScore) {
        generation = nil
        generating = nil
        if score?.id != draft.id {
            writingPrompt = draft.bars.count == 4 ? KakaWritingPrompt.challenge(for: draft.topic) : nil
            score = draft
            saved = draft
        }
        tempo = String(draft.bpm)
        style = draft.style
        scheme = draft.scheme
        length = draft.bars.count
        sourceRoomID = draft.roomID
        topic = ""
        error = ""
    }

    private func closeEditor() {
        guard !saving else { return }
        focusedBar = nil
        topicFocused = false
        if score != saved {
            decision = KakaStudioDecision(title: "Leave this draft?",
                detail: "Your unsaved edits will be lost. Cancel to keep writing or save first.",
                button: "Discard edits", destructive: true, confirmed: resetEditor)
        } else {
            resetEditor()
        }
    }

    private func resetEditor() {
        score = nil
        saved = nil
        writingPrompt = nil
        error = ""
    }

    private func startFour(_ prompt: KakaWritingPrompt) {
        practiceTool = nil
        startWriting(prompt)
    }

    private func startWriting(_ prompt: KakaWritingPrompt? = nil) {
        guard score == nil, generating == nil, !saving else { return }
        let title = prompt?.title ?? topic.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, title.utf16.count <= 32 else {
            error = "Give your verse a title of up to 32 characters."
            topicFocused = true
            return
        }
        if prompt == nil && Int(tempo) != practiceTempo {
            error = "Enter a whole number between 60 and 180 BPM."
            topicFocused = false
            settings = true
            return
        }
        topicFocused = false
        error = ""
        let count = prompt == nil ? length : 4
        let bars = (0..<count).map { KakaVerseScore.Bar(blankAt: $0, scheme: scheme) }
        score = KakaVerseScore(topic: title, style: style, bpm: practiceTempo, scheme: scheme,
                               roomID: prompt == nil ? sourceRoomID : nil, bars: bars)
        writingPrompt = prompt
        saved = nil
    }

    private func submit() {
        guard generating == nil, !saving else { return }
        let title = topic.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, title.utf16.count <= 32 else {
            error = "Enter a topic of up to 32 characters."
            topicFocused = true
            return
        }
        guard let bpm = Int(tempo), (60...180).contains(bpm) else {
            error = "Enter a whole number between 60 and 180 BPM."
            topicFocused = false
            settings = true
            return
        }
        topicFocused = false
        if let score, score != saved {
            decision = KakaStudioDecision(title: "Generate a new verse?",
                                          detail: "A new verse will replace your unsaved changes.",
                                          button: "Generate verse") { Task { await generate(title: title, bpm: bpm) } }
        } else {
            Task { await generate(title: title, bpm: bpm) }
        }
    }

    private func generate(title: String, bpm: Int) async {
        guard generating == nil, let token = store.session?.token else { return }
        let style = style
        let scheme = scheme
        let length = length
        let roomID = sourceRoomID
        let request: [String: Any] = ["topic": title, "style": style, "bpm": bpm, "length": length,
                                      "scheme": scheme]
        let attempt = UUID()
        generation = attempt
        generating = title
        error = ""
        defer {
            if generation == attempt {
                generation = nil
                generating = nil
            }
        }
        do {
            let response = try await store.request("verse.generate", request) as? [String: Any]
            guard store.session?.token == token, generation == attempt else { return }
            guard let rows = response?["bars"] as? [[String: Any]], rows.count == length else {
                throw KakaStudioIssue(text: "The service returned an incomplete verse. Try again.")
            }
            let bars = rows.compactMap { KakaVerseScore.Bar($0, serviceResponse: true) }
            guard bars.count == rows.count else {
                throw KakaStudioIssue(text: "The service returned a verse that could not be opened.")
            }
            writingPrompt = nil
            score = KakaVerseScore(topic: title, style: style, bpm: bpm, scheme: scheme, roomID: roomID, bars: bars)
            saved = nil
            if topic.trimmingCharacters(in: .whitespacesAndNewlines) == title { topic = "" }
        } catch {
            if store.session?.token == token, generation == attempt { self.error = store.message(error) }
        }
    }

    private func save() async {
        guard let current = score, !saving else { return }
        var copy = current
        for index in copy.bars.indices {
            let text = copy.bars[index].text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty, text.utf16.count <= 160 else {
                error = "Use 1–160 characters for bar \(index + 1)."
                return
            }
            copy.bars[index].text = text
        }
        copy.updatedAt = Date().timeIntervalSince1970 * 1_000
        saving = true
        error = ""
        defer { saving = false }
        let toSave = copy
        do {
            try await store.updateRecord { record in
                var drafts = record["scores"] as? [[String: Any]] ?? []
                if let index = drafts.firstIndex(where: { $0["id"] as? String == toSave.id }) {
                    drafts[index] = toSave.record
                } else {
                    guard drafts.count < 40 else { throw KakaStudioIssue(text: "Your drafts are full. Delete one to save another.") }
                    drafts.append(toSave.record)
                }
                record["scores"] = drafts
            }
            if score?.id == toSave.id {
                saved = toSave
                if score == current { score = toSave }
            }
            store.notify("Verse saved to drafts.")
        } catch { self.error = store.message(error) }
    }
}

private extension Collection {
    subscript(safeStudio index: Index) -> Element? { indices.contains(index) ? self[index] : nil }
}

private struct KakaStudioField: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(12)
            .frame(minHeight: 44)
            .background(KakaTheme.surface.opacity(0.75), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct KakaStudioEditor: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.scrollContentBackground(.hidden)
        } else {
            content
        }
    }
}

struct KakaHostStrip: View {
    var showCovers = false
    var suggested: [KakaNativeHost]? = nil
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize

    private var hosts: [KakaNativeHost] {
        if let suggested { return suggested.filter { !store.blockedMemberIDs.contains($0.id) && $0.id != store.session?.userID } }
        if !store.following.isEmpty { return store.following.filter { !store.blockedMemberIDs.contains($0.id) } }
        var seen = Set<Int64>()
        return Array(store.knownRooms.values.filter { !store.isHidden($0.id) }.compactMap(\.host)
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .filter { !store.blockedMemberIDs.contains($0.id) && seen.insert($0.id).inserted }.prefix(6))
    }

    var body: some View {
        let people = hosts
        if !people.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                KakaSectionHeading(suggested != nil ? "People to chat with" : (store.following.isEmpty ? "Meet the hosts" : "Following"))
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: 10) {
                        ForEach(people) { host in
                            Button { store.open(.host(host)) } label: {
                                VStack(spacing: 8) {
                                    if showCovers {
                                        KakaNativeImage(asset: "line-profile.png", remote: host.portrait)
                                            .scaledToFill()
                                            .frame(width: textSize.isAccessibilitySize ? 136 : 102, height: 122)
                                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                                            .accessibilityHidden(true)
                                    } else {
                                        KakaPortrait(url: host.portrait, size: 64)
                                            .padding(3)
                                            .overlay(Circle().strokeBorder(KakaTheme.voiceAccent.opacity(0.5), lineWidth: 1.5))
                                    }
                                    Text(host.name)
                                        .font(.caption.weight(.semibold))
                                        .lineLimit(textSize.isAccessibilitySize ? 3 : 1)
                                        .multilineTextAlignment(.center)
                                }
                                .frame(width: textSize.isAccessibilitySize ? 136 : (showCovers ? 102 : 80))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(KakaPressStyle())
                            .accessibilityLabel("View \(host.name)")
                        }
                    }
                }
            }
        }
    }
}

// Pass only the lines a member can choose to insert. Room IDs, timing and notes stay private.
struct VavaVerseExcerpt: Identifiable {
    let id: String
    let title: String
    let lines: String

    static func choices(in record: [String: Any]) -> [Self] {
        let drafts = (record["scores"] as? [[String: Any]] ?? []).compactMap(KakaVerseScore.init)
        return drafts.sorted { $0.updatedAt > $1.updatedAt }.flatMap { score in
            stride(from: 0, to: score.bars.count, by: 4).compactMap { index -> Self? in
                let bars = score.bars.dropFirst(index).prefix(4)
                let lines = bars.map(\.text).joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
                guard !lines.isEmpty else { return nil }
                let range = "\(index + 1)–\(index + bars.count)"
                return Self(id: "\(score.id)-\(index)", title: "\(score.topic) · \(range)", lines: lines)
            }
        }
    }
}

struct KakaNativeProfileView: View {
    private enum Panel: String, Identifiable {
        case edit, account, wallet, help, community, setList, safety
        var id: String { rawValue }
    }

    private enum CollectionKind { case drafts, rooms }
    @State private var expanded: CollectionKind?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var remoteName: String?
    @State private var remoteBio: String?
    @State private var portrait: URL?
    @State private var error = ""
    @State private var profileLoading = true
    @State private var panel: Panel?
    @State private var decision: KakaStudioDecision?
    @State private var changingRecords = false


    private var localProfile: [String: String] { store.record["profile"] as? [String: String] ?? [:] }
    private var name: String { remoteName ?? store.session?.name ?? "" }
    private var bio: String { remoteBio ?? store.session?.bio ?? "" }
    private var style: String { localProfile["style"] ?? "" }
    private var drafts: [KakaVerseScore] {
        (store.record["scores"] as? [[String: Any]] ?? []).compactMap(KakaVerseScore.init).sorted { $0.updatedAt > $1.updatedAt }
    }
    private var savedRoomIDs: [String] {
        let notes = (store.record["notes"] as? [[String: Any]] ?? []).compactMap { $0["roomID"] as? String }
        var seen = Set<String>()
        return ((store.record["favorites"] as? [String] ?? []) + notes).filter { seen.insert($0).inserted && !store.isHidden($0) }
    }
    private var reports: [String] {
        (store.record["reports"] as? [[String: Any]] ?? []).compactMap { $0["roomID"] as? String }
    }
    var body: some View {
        GeometryReader { geometry in
            let gutter: CGFloat = geometry.size.width < 350 ? 16 : 20
            let contentWidth = max(1, min(600, geometry.size.width - gutter * 2))
            let fullCover = contentWidth < 600 && geometry.size.height > 430
            ScrollView {
                VStack(alignment: .leading, spacing: 17) {
                    KakaProfileIdentity(portrait: portrait, name: name, style: style, bio: bio,
                                        narrow: contentWidth < 280, coverBleed: fullCover ? gutter : 0,
                                        coverTop: fullCover ? geometry.safeAreaInsets.top : 0, personal: true) {
                        HStack(spacing: 8) {
                            VavaStudioButton()
                            KakaStageIconButton(title: "Messages", artwork: "line-chat.png", floating: true) {
                                store.select(.messages)
                            }
                            editProfileLink
                        }
                    }
                    if !error.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(error).font(.subheadline).foregroundStyle(KakaStudioCopy.error)
                            Button { Task { await load() } } label: {
                                Text("Try again")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(KakaTheme.accent)
                                    .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    shortcuts
                    library
                    destinations(stacked: contentWidth < 298 || textSize >= .xxLarge)
                    VavaFreestyleLink()
                    KakaHostStrip(showCovers: true)
                    accountLinks
                }
                .frame(maxWidth: 600)
                .padding(.horizontal, gutter)
                .padding(.top, fullCover ? 0 : 12)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity)
            }
            .ignoresSafeArea(.container, edges: fullCover ? .top : [])
        }
        .foregroundStyle(KakaTheme.ink)
        .task { await load() }
        .fullScreenCover(item: $panel) { destination in
            switch destination {
            case .edit:
                KakaStudioProfileEditor(name: name, style: style, bio: bio, portrait: portrait) { name, bio in
                    remoteName = name
                    remoteBio = bio
                    error = ""
                } photoChanged: { portrait in
                    self.portrait = portrait
                }
            case .account:
                KakaStudioAccountView()
            case .wallet:
                KakaStudioWalletView()
            case .help:
                KakaStudioHelpView()
            case .community:
                KakaMemberCenter()
            case .safety:
                VavaSafetyCenter()
            case .setList:
                KakaSetList(drafts: drafts)
            }
        }
        .fullScreenCover(isPresented: Binding(get: { decision != nil }, set: { if !$0 { decision = nil } })) {
            if let decision { KakaStudioDecisionSheet(decision: decision) }
        }
    }

    private var editProfileLink: some View {
        Button { panel = .edit } label: {
            KakaNativeImage(asset: "line-pencil.png")
                .scaledToFit()
                .frame(width: 20, height: 20)
                .frame(width: 44, height: 44)
                .foregroundStyle(KakaTheme.accent)
                .contentShape(Rectangle())
                .accessibilityHidden(true)
        }
        .buttonStyle(.plain)
        .kakaGlass(Circle(), interactive: true)
        .accessibilityLabel("Edit profile")
        .disabled(profileLoading)
        .opacity(profileLoading ? 0.52 : 1)
    }

    private var shortcuts: some View {
        let totalBars = drafts.reduce(0) { $0 + $1.bars.count }
        return KakaRoomActionGroup {
            if drafts.isEmpty && savedRoomIDs.isEmpty {
                emptyLibraryAction("Write a verse", icon: "write", color: KakaTheme.accent) {
                    store.openStudio()
                }
                emptyLibraryAction("Find rooms", icon: "live", color: KakaTheme.voiceAccent) {
                    store.select(.live)
                }
            } else {
                profileMetric("Drafts", value: drafts.count, active: expanded == .drafts) {
                    if drafts.isEmpty { store.openStudio() } else { toggle(.drafts) }
                }
                profileMetric("Bars", value: totalBars) { store.openStudio() }
                profileMetric("Saved rooms", value: savedRoomIDs.count, active: expanded == .rooms) {
                    if savedRoomIDs.isEmpty { store.select(.live) } else { toggle(.rooms) }
                }
            }
        }
        .padding(6)
        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 21, style: .continuous))
    }

    private func emptyLibraryAction(_ title: String, icon: String, color: Color,
                                    action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                KakaGlyph(icon, size: 19)
                Text(title).font(.subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(color.opacity(0.07), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaPressStyle())
    }

    private func profileMetric(_ title: String, value: Int, active: Bool = false,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(String(value)).font(.system(.title2, design: .rounded).weight(.heavy))
                    .monospacedDigit().foregroundStyle(active ? KakaTheme.accent : KakaTheme.ink)
                Text(title).font(.caption.weight(.medium)).foregroundStyle(KakaTheme.muted)
            }
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(KakaTheme.accent.opacity(active ? 0.12 : 0), in: RoundedRectangle(cornerRadius: 15))
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaPressStyle())
        .accessibilityLabel("\(value) \(title)")
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private func destinations(stacked: Bool) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12),
                                 count: stacked ? 1 : 2), spacing: 12) {
            profileShortcut("Community", artwork: "VavaFriends") { panel = .community }
            profileShortcut("Wallet", artwork: "VavaCrystal") { panel = .wallet }
        }
    }

    private func profileShortcut(_ title: String, artwork: String, action: @escaping () -> Void) -> some View {
        let shape = RoundedRectangle(cornerRadius: 21, style: .continuous)
        return Button(action: action) {
            VStack(spacing: 0) {
                KakaEditorialPhoto(asset: artwork)
                    .aspectRatio(2, contentMode: .fit)
                HStack(spacing: 6) {
                    Text(title)
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    KakaGlyph("next", size: 14)
                }
                .foregroundStyle(KakaTheme.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(minHeight: 44)
                .background(KakaTheme.surface)
            }
            .clipShape(shape)
            .contentShape(shape)
            .accessibilityHidden(true)
        }
        .buttonStyle(KakaPressStyle())
        .accessibilityLabel(title)
        .accessibilityIdentifier("profile." + title.lowercased())
    }

    private func toggle(_ kind: CollectionKind) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.9)) {
            expanded = expanded == kind ? nil : kind
        }
    }

    @ViewBuilder
    private var library: some View {
        if expanded == .drafts && !drafts.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                collectionHeading("Verse drafts", count: drafts.count, tint: KakaTheme.accent)
                profileLink("Rehearse a set", icon: "line-play.png") { panel = .setList }
                draftCollection(drafts)
            }
            .transition(reduceMotion ? .identity : .opacity)
        } else if expanded == .rooms && !savedRoomIDs.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                collectionHeading("Rooms & notes", count: savedRoomIDs.count, tint: KakaTheme.voiceAccent)
                savedRoomCollection(savedRoomIDs)
            }
            .transition(reduceMotion ? .identity : .opacity)
        }
        if !reports.isEmpty { hiddenRooms }
    }

    private var rowDivider: some View {
        KakaTheme.line.frame(height: 0.5).accessibilityHidden(true)
    }

    private func draftCollection(_ scores: [KakaVerseScore]) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(Array(scores.enumerated()), id: \.element.id) { index, draft in
                HStack(spacing: 2) {
                    if !textSize.isAccessibilitySize {
                        Text(String(format: "%02d", index + 1))
                            .font(.system(.footnote, design: .monospaced).weight(.semibold))
                            .foregroundStyle(KakaTheme.accent)
                            .accessibilityHidden(true)
                    }
                    KakaStudioRow(title: draft.topic, detail: draft.detail, icon: nil, grouped: true) {
                        store.openDraft(draft.id)
                    }
                    KakaStudioIconButton(title: "Delete draft \(draft.topic)", image: "line-trash.png") {
                        decision = KakaStudioDecision(title: "Delete this draft?",
                                                      detail: "This will permanently remove “\(draft.topic)” from your drafts.",
                                                      button: "Delete draft", destructive: true) { Task { await removeDraft(draft.id) } }
                    }
                    .padding(.trailing, 6)
                    .disabled(changingRecords)
                }
            }
        }
    }

    private func savedRoomCollection(_ ids: [String]) -> some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(ids, id: \.self) { id in
                let note = (store.record["notes"] as? [[String: Any]])?
                    .first(where: { $0["roomID"] as? String == id })?["text"] as? String
                if let room = store.knownRooms[id] {
                    KakaStudioRow(title: room.title, detail: note, icon: room.kind.actionArt,
                                  cover: room.cover, grouped: true) {
                        store.open(.room(room))
                    }
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Room unavailable").font(.subheadline.weight(.semibold))
                        if let note { Text(note).font(.subheadline).foregroundStyle(KakaTheme.muted) }
                    }
                    .padding(13)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func collectionHeading(_ title: LocalizedStringKey, count: Int, tint: Color) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.system(.title2, design: .rounded).weight(.bold)).tracking(-0.55).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 4)
            Text("\(count)")
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(tint)
                .accessibilityLabel(count == 1 ? "1 item" : "\(count) items")
        }
    }

    private var hiddenRooms: some View {
        VStack(alignment: .leading, spacing: 8) {
            collectionHeading("Hidden rooms", count: reports.count, tint: KakaTheme.muted)
            LazyVStack(spacing: 2) {
                ForEach(reports, id: \.self) { id in
                    KakaStudioRow(title: store.knownRooms[id]?.title ?? "Unavailable room", detail: "Restore room", icon: nil, grouped: true) {
                        Task { await restoreRoom(id) }
                    }
                    .disabled(changingRecords)
                }
            }
        }
    }

    private var accountLinks: some View {
        VStack(alignment: .leading, spacing: 0) {
            KakaSectionHeading("Account & support")
                .padding(.bottom, 8)
            profileLink("Account settings", icon: "line-sliders.png") { panel = .account }
            rowDivider.padding(.leading, 49)
            profileLink("Safety & reports", icon: "line-info.png") { panel = .safety }
            rowDivider.padding(.leading, 49)
            profileLink("Help center", icon: "line-help.png") { panel = .help }
        }
        .padding(16)
        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 21, style: .continuous))
    }

    private func profileLink(_ title: LocalizedStringKey, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 13) {
                KakaNativeImage(asset: icon)
                    .scaledToFit()
                    .frame(width: 20, height: 20)
                    .foregroundStyle(KakaTheme.accent)
                    .frame(width: 36, height: 36)
                    .background(KakaTheme.control, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)
                Text(title)
                    .font(.callout.weight(.medium))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                KakaNativeImage(asset: "line-next.png")
                    .scaledToFit()
                    .frame(width: 13, height: 13)
                    .foregroundStyle(KakaTheme.muted)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 10)
            .frame(minHeight: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(KakaPressStyle())
    }

    private func load() async {
        guard let token = store.session?.token else { return }
        profileLoading = true
        error = ""
        defer { profileLoading = false }
        do {
            let value = try await store.request("profile.read") as? [String: Any]
            guard !Task.isCancelled, store.session?.token == token else { return }
            let name = (value?["nickname"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            remoteName = name?.isEmpty == false ? name : nil
            remoteBio = value?["signature"] as? String ?? ""
            portrait = KakaStudioCopy.remoteURL(value?["icon"])
        } catch {
            if !Task.isCancelled, store.session?.token == token { self.error = store.message(error) }
        }
    }

    private func removeDraft(_ id: String) async {
        guard !changingRecords else { return }
        changingRecords = true
        defer { changingRecords = false }
        do {
            try await store.updateRecord { value in
                let rows = value["scores"] as? [[String: Any]] ?? []
                value["scores"] = rows.filter { $0["id"] as? String != id }
            }
            store.notify("Draft deleted.")
        } catch { store.notify(store.message(error)) }
    }

    private func restoreRoom(_ id: String) async {
        guard !changingRecords else { return }
        changingRecords = true
        defer { changingRecords = false }
        do {
            try await store.updateRecord { value in
                let rows = value["reports"] as? [[String: Any]] ?? []
                value["reports"] = rows.filter { $0["roomID"] as? String != id }
            }
            store.notify("Room restored.")
        } catch { store.notify(store.message(error)) }
    }
}

private struct KakaSetList: View {
    let drafts: [KakaVerseScore]
    @State private var order: [String] = []
    @State private var activeID: String?

    private var queue: [KakaVerseScore] {
        let byID = Dictionary(drafts.map { ($0.id, $0) }, uniquingKeysWith: { newest, _ in newest })
        return order.compactMap { byID[$0] }
    }

    var body: some View {
        let tracks = queue
        return KakaStudioSheet(title: "Rehearse a set") {
            if let activeID, let index = tracks.firstIndex(where: { $0.id == activeID }) {
                let track = tracks[index]
                Text(track.topic).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                KakaSectionPicker(titles: tracks.indices.map { "Track \($0 + 1)" }, selected: index, compact: true) {
                    if tracks.indices.contains($0) { self.activeID = tracks[$0].id }
                }
                KakaSoloRehearsal(lines: track.bars.map(\.text), bpm: track.bpm)
                    .id(track.id)
                KakaStudioButton(title: "Edit set list") { self.activeID = nil }
            } else {
                Text("Pick drafts in the order you want to perform them. Tap again to remove one from this set.")
                    .foregroundStyle(KakaTheme.muted)
                if let first = tracks.first {
                    Text(duration(tracks)).font(.subheadline.monospacedDigit()).foregroundStyle(KakaTheme.accent)
                    KakaStudioButton(title: "Start with \(first.topic)", icon: "line-play.png", emphasis: true) {
                        self.activeID = first.id
                    }
                }
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(drafts, id: \.id) { draft in
                        pick(draft, position: tracks.firstIndex { $0.id == draft.id })
                    }
                }
            }
        }
    }

    private func duration(_ tracks: [KakaVerseScore]) -> String {
        let seconds = tracks.reduce(0.0) { total, track in
            total + Double(track.bars.count + 1) * 240 / Double(track.bpm)
        }
        let total = Int(seconds.rounded())
        let time = String(format: "%d:%02d", total / 60, total % 60)
        return "\(tracks.count) selected · \(time) with count-ins"
    }

    private func pick(_ draft: KakaVerseScore, position: Int?) -> some View {
        Button {
            if position == nil { order.append(draft.id) }
            else { order.removeAll { $0 == draft.id } }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(draft.topic).font(.headline)
                    Text(draft.detail).font(.caption).foregroundStyle(KakaTheme.muted)
                }
                Spacer()
                if let position {
                    Text("Track \(position + 1)").font(.subheadline.bold()).foregroundStyle(KakaTheme.accent)
                } else {
                    KakaNativeImage(asset: "line-create.png")
                        .scaledToFit().frame(width: 22, height: 22).accessibilityHidden(true)
                }
            }
            .multilineTextAlignment(.leading)
            .padding(.vertical, 12)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(position == nil ? [] : .isSelected)
    }
}

struct KakaStudioRow: View {
    let title: String
    var detail: String? = nil
    let icon: String?
    var cover: URL? = nil
    var grouped = false
    var destructive = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                if let icon, let cover {
                    KakaNativeImage(asset: icon, remote: cover)
                        .scaledToFill()
                        .frame(width: 48, height: 48)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .accessibilityHidden(true)
                } else if let icon {
                    KakaNativeImage(asset: icon).scaledToFit().frame(width: 24, height: 24)
                        .foregroundStyle(destructive ? KakaTheme.liveAccent : KakaTheme.accent)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.subheadline.weight(.semibold))
                        .foregroundStyle(destructive ? KakaTheme.liveAccent : KakaTheme.ink)
                    if let detail, !detail.isEmpty {
                        Text(detail).font(.caption).foregroundStyle(KakaTheme.muted).lineLimit(3)
                    }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                KakaNativeImage(asset: "line-next.png")
                    .scaledToFit()
                    .frame(width: 16, height: 16)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, grouped ? 0 : 13)
            .padding(.vertical, 11)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .background(grouped ? Color.clear : KakaTheme.surface.opacity(0.75), in: RoundedRectangle(cornerRadius: 13))
        }
        .buttonStyle(KakaPressStyle())
    }
}

@MainActor
final class KakaStudioPresenter: ObservableObject {
    weak var anchor: UIViewController?

    var controller: UIViewController? {
        guard var owner = anchor, let window = owner.viewIfLoaded?.window else { return nil }
        while let parent = owner.parent, parent.viewIfLoaded?.window === window {
            owner = parent
        }
        return owner
    }
}

struct KakaStudioPresenterAnchor: UIViewControllerRepresentable {
    let presenter: KakaStudioPresenter

    func makeUIViewController(context: Context) -> UIViewController {
        let controller = UIViewController()
        controller.view.backgroundColor = .clear
        presenter.anchor = controller
        return controller
    }

    func updateUIViewController(_ controller: UIViewController, context: Context) {}
}

private struct KakaStudioProfileEditor: View {
    private enum Field { case name, style, bio }
    private struct PhotoPreview {
        let session: UUID
        let jpeg: Data
        let image: UIImage
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var phase
    @EnvironmentObject private var store: KakaNativeStore
    @StateObject private var presenter = KakaStudioPresenter()
    @FocusState private var focus: Field?
    @State private var name: String
    @State private var style: String
    @State private var bio: String
    @State private var portrait: URL?
    let changed: (String, String) -> Void
    let photoChanged: (URL) -> Void
    @State private var saving = false
    @State private var changingPhoto = false
    @State private var preview: PhotoPreview?
    @State private var showCameraSettings = false
    @State private var photoError = ""
    @State private var error = ""
    private var busy: Bool { saving || changingPhoto }

    init(name: String, style: String, bio: String, portrait: URL?, changed: @escaping (String, String) -> Void,
         photoChanged: @escaping (URL) -> Void) {
        _name = State(initialValue: name)
        _style = State(initialValue: style)
        _bio = State(initialValue: bio)
        _portrait = State(initialValue: portrait)
        self.changed = changed
        self.photoChanged = photoChanged
    }

    var body: some View {
        KakaStudioSheet(title: "Edit profile", art: .voice, locked: busy) {
            photoEditor
            Text("Stage name").font(.headline)
            TextField("Stage name", text: $name).focused($focus, equals: .name).modifier(KakaStudioField())
            Text("Style").font(.headline)
            TextField("Style", text: $style).focused($focus, equals: .style).modifier(KakaStudioField())
            Text("Bio").font(.headline)
            TextEditor(text: $bio).focused($focus, equals: .bio).modifier(KakaStudioEditor()).modifier(KakaStudioField())
                .frame(minHeight: 104).accessibilityLabel("Bio")
            if !error.isEmpty { Text(error).foregroundStyle(KakaStudioCopy.error) }
            KakaStudioButton(title: saving ? "Saving…" : "Save changes", icon: "line-check.png", emphasis: true) {
                Task { await save() }
            }
            .disabled(busy || preview != nil)
        }
        .background(KakaStudioPresenterAnchor(presenter: presenter).allowsHitTesting(false).accessibilityHidden(true))
        .interactiveDismissDisabled(busy)
        .onChange(of: phase) { phase in
            if phase == .active, showCameraSettings, !KakaAvatarUpload.cameraAccessDenied {
                clearPhotoError()
            }
        }
        .onChange(of: store.session?.token) { _ in
            preview = nil
            clearPhotoError()
        }
    }

    private var photoEditor: some View {
        VStack(spacing: 12) {
            if let preview {
                Image(uiImage: preview.image).resizable().scaledToFill()
                    .frame(width: 112, height: 112).clipShape(Circle())
                    .accessibilityLabel("New profile photo preview")
                Text("Other members will see this photo on your profile.")
                    .font(.footnote).foregroundStyle(KakaTheme.muted)
            } else {
                KakaPortrait(url: portrait, size: 88)
                    .accessibilityElement(children: .ignore).accessibilityLabel("Profile photo")
            }
            if typeSize >= .xxLarge {
                VStack(spacing: 8) { photoActions }
            } else {
                HStack(spacing: 10) { photoActions }
            }
            if !photoError.isEmpty {
                Text(photoError).font(.subheadline).foregroundStyle(KakaStudioCopy.error)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if showCameraSettings {
                Button {
                    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                    UIApplication.shared.open(url) { opened in
                        if !opened { photoError = "Open Settings on your iPhone and allow camera access for Vava." }
                    }
                } label: {
                    Text("Open Settings").font(.subheadline.bold()).foregroundStyle(KakaTheme.accent)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(KakaPressStyle())
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .disabled(busy)
    }

    @ViewBuilder private var photoActions: some View {
        if let preview {
            KakaStudioButton(title: "Cancel") {
                self.preview = nil
                clearPhotoError()
            }
            KakaStudioButton(title: changingPhoto ? "Uploading…" : "Use photo", emphasis: true) {
                Task { await upload(preview) }
            }
        } else {
            KakaStudioButton(title: "Take photo") {
                Task { await choosePhoto(.camera) }
            }
            KakaStudioButton(title: "Photo library") {
                Task { await choosePhoto(.library) }
            }
        }
    }

    private func save() async {
        guard let token = store.session?.token, !busy, preview == nil else { return }
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let bio = bio.trimmingCharacters(in: .whitespacesAndNewlines)
        let style = style.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (1...24).contains(name.utf16.count) else { error = "Use 1–24 characters for your stage name."; return }
        guard bio.utf16.count <= 120 else { error = "Use up to 120 characters for your bio."; return }
        guard style.utf16.count <= 20 else { error = "Use up to 20 characters for your style."; return }
        saving = true
        error = ""
        defer { saving = false }
        do {
            _ = try await store.request("profile.update", ["nickname": name, "signature": bio])
            guard store.session?.token == token else { return }
            changed(name, bio)
            try await store.updateRecord { $0["profile"] = ["style": style] }
            guard store.session?.token == token else { return }
            store.notify("Profile saved.")
            dismiss()
        } catch {
            if store.session?.token == token { self.error = store.message(error) }
        }
    }

    private func clearPhotoError() {
        photoError = ""
        showCameraSettings = false
    }

    private func choosePhoto(_ source: KakaAvatarUpload.Source) async {
        guard let token = store.session?.token, !busy, preview == nil else { return }
        focus = nil
        clearPhotoError()
        changingPhoto = true
        defer { changingPhoto = false }
        do {
            guard let controller = presenter.controller else { throw KakaAvatarUpload.Failure.presentation }
            guard let jpeg = try await KakaAvatarUpload.shared.pickAvatar(source, from: controller),
                  store.session?.token == token else { return }
            guard let image = UIImage(data: jpeg) else { throw KakaAvatarUpload.Failure.image }
            preview = PhotoPreview(session: token, jpeg: jpeg, image: image)
        } catch is CancellationError {
            return
        } catch {
            guard store.session?.token == token else { return }
            showCameraSettings = (error as? KakaAvatarUpload.Failure) == .cameraDenied
            photoError = store.message(error)
        }
    }

    private func upload(_ pending: PhotoPreview) async {
        guard !busy, preview != nil, store.session?.token == pending.session else { return }
        changingPhoto = true
        clearPhotoError()
        defer { changingPhoto = false }
        do {
            let photo = try await KakaAvatarUpload.shared.updateAvatar(pending.jpeg, session: pending.session)
            guard store.session?.token == pending.session else { return }
            preview = nil
            portrait = photo
            photoChanged(photo)
            store.notify("Profile photo updated.")
        } catch is CancellationError {
            return
        } catch {
            guard store.session?.token == pending.session else { return }
            store.expireIfNeeded(error)
            photoError = store.message(error)
        }
    }
}

private struct KakaStudioAccountView: View {
    @EnvironmentObject private var store: KakaNativeStore
    @ObservedObject private var notifications = KakaPushNotifications.shared
    @State private var selectedPage: KakaWebPage?
    @State private var decision: KakaStudioDecision?
    @State private var showingBinding = false
    @State private var busy = false
    @State private var error = ""

    var body: some View {
        KakaStudioSheet(title: "Account settings", art: .account, locked: busy) {
            VStack(spacing: 0) {
                KakaStudioRow(title: "Link email or phone", detail: store.session.map { $0.email ?? "ID \($0.userID)" },
                              icon: "line-mail.png", grouped: true) { showingBinding = true }
                KakaStudioRow(title: notifications.settingsTitle, icon: "line-chat.png", grouped: true) {
                    if let token = store.session?.token { Task { await notifications.openSettings(session: token) } }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 5)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
            VStack(spacing: 0) {
                KakaStudioRow(title: KakaWebPage.terms.title, icon: "line-write.png", grouped: true) { selectedPage = .terms }
                KakaStudioRow(title: KakaWebPage.privacy.title, icon: "line-info.png", grouped: true) { selectedPage = .privacy }
                KakaStudioRow(title: KakaWebPage.home.title, icon: "line-signal.png", grouped: true) { selectedPage = .home }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 5)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
            if notifications.registrationIssue {
                Text("This device couldn’t register for push notifications.")
                    .font(.footnote).foregroundStyle(KakaTheme.muted)
            }
            if !error.isEmpty { Text(error).foregroundStyle(KakaStudioCopy.error) }
            KakaStudioButton(title: "Sign out") {
                decision = KakaStudioDecision(title: "Sign out?", detail: "Use the same sign-in method to return to this account.",
                                              button: "Sign out") { Task { await leave(deleting: false) } }
            }
            .disabled(busy)
            KakaStudioButton(title: "Delete account", icon: "line-trash.png", destructive: true) {
                decision = KakaStudioDecision(title: "Delete your account?",
                                              detail: "You will permanently lose access to this account. The service retains your account data.",
                                              button: "Delete account", destructive: true) { Task { await leave(deleting: true) } }
            }
            .disabled(busy)
            if busy { Text("Please wait…").foregroundStyle(KakaTheme.muted) }
        }
        .interactiveDismissDisabled(busy)
        .fullScreenCover(item: $selectedPage) { KakaWebReader(initial: $0) }
        .fullScreenCover(isPresented: Binding(get: { decision != nil }, set: { if !$0 { decision = nil } })) {
            if let decision { KakaStudioDecisionSheet(decision: decision) }
        }
        .fullScreenCover(isPresented: $showingBinding) { KakaAccountLinkView() }
    }

    private func leave(deleting: Bool) async {
        guard !busy else { return }
        busy = true
        error = ""
        defer { busy = false }
        do {
            try await store.signOut(deleting: deleting)
        } catch let failure as KakaAccountStore.Failure where deleting && failure == .unavailable {
            error = "Account deletion is currently unavailable."
        } catch {
            store.expireIfNeeded(error)
            self.error = store.message(error)
        }
    }
}

@MainActor
struct KakaStudioHelpView: View {
    private struct FAQ: Identifiable {
        let id: Int
        let title: String
        let answer: String
        let action: Action?

        enum Action {
            case copy(String)
            case open(KakaDirectoryCampaign.Destination)
        }
    }

    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var questions: [FAQ] = []
    @State private var expanded = Set<Int>()
    @State private var status = "Loading help topics…"
    @State private var retry = false
    @State private var destination: KakaDirectoryCampaign.Destination?
    @State private var copiedFAQ: Int?
    @State private var showingWebsite = false
    @State private var sendingFeedback = false

    private func helpTopic(_ faq: FAQ) -> some View {
        let open = expanded.contains(faq.id)
        return VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                    if !expanded.insert(faq.id).inserted { expanded.remove(faq.id) }
                }
            } label: {
                HStack(spacing: 10) {
                    Text(verbatim: faq.title)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    KakaGlyph("next", size: 16)
                        .foregroundStyle(KakaTheme.accent)
                        .rotationEffect(.degrees(open ? 90 : 0))
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(KakaPressStyle())
            .accessibilityValue(open ? "Expanded" : "Collapsed")
            if open {
                if !faq.answer.isEmpty {
                    Text(verbatim: faq.answer)
                        .font(.subheadline)
                        .foregroundStyle(KakaTheme.muted)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                switch faq.action {
                case .copy(let value):
                    KakaStudioButton(title: copiedFAQ == faq.id ? "Copied" : "Copy answer") {
                        UIPasteboard.general.string = value
                        copiedFAQ = faq.id
                    }
                case .open(let target):
                    KakaStudioButton(title: target.accessibilityLabel) { destination = target }
                case nil:
                    EmptyView()
                }
            }
        }
        .padding(.horizontal, 15)
        .padding(.top, 6)
        .padding(.bottom, open ? 16 : 6)
        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
    }

    var body: some View {
        KakaStudioSheet(title: "Help center", art: .voice) {
            KakaStudioButton(title: "Contact support", icon: "line-chat.png", emphasis: true) { destination = .support }
            KakaStudioRow(title: "Send feedback", icon: "line-mail.png") { sendingFeedback = true }
                .fullScreenCover(isPresented: $sendingFeedback) {
                    VavaMemberSafety(userID: nil, name: "Vava", account: nil, context: nil,
                                     allowsBlock: false, generalFeedback: true) {}
                }
            KakaStudioRow(title: KakaWebPage.home.title, icon: "line-signal.png") { showingWebsite = true }
                .fullScreenCover(isPresented: $showingWebsite) { KakaWebReader(initial: .home) }
            if !status.isEmpty { Text(status).foregroundStyle(KakaTheme.muted) }
            if retry { KakaStudioButton(title: "Try again") { Task { await load() } } }
            ForEach(questions) { faq in
                helpTopic(faq)
            }
        }
        .task(id: store.session?.token) {
            questions = []
            expanded = []
            copiedFAQ = nil
            destination = nil
            await load()
        }
        .fullScreenCover(item: $destination) { target in
            switch target {
            case .support:
                KakaStudioSheet(title: "Contact support", art: .voice) { KakaNativeChatView() }
            case .wallet:
                KakaStudioWalletView()
            case .backpack:
                KakaStudioGiftBackpackView()
            case .website(let page):
                KakaWebReader(initial: page)
            case .page(let url):
                KakaCampaignPage(target: url)
            case .external, .voiceRoom:
                EmptyView()
            }
        }
    }

    private func load() async {
        guard let session = store.session?.token else { return }
        status = "Loading help topics…"
        retry = false
        do {
            let result = try await store.request("support.faq")
            guard store.session?.token == session, !Task.isCancelled else { return }
            let value = result as? [String: Any]
            let rows = result as? [[String: Any]] ?? ["rows", "records", "roster", "data"]
                .compactMap { value?[$0] as? [[String: Any]] }.first ?? []
            questions = rows.enumerated().compactMap { index, row in
                let title = KakaRoomFields.text(row, "problemTitle", "problemName").trimmingCharacters(in: .whitespacesAndNewlines)
                guard !title.isEmpty else { return nil }
                let answer = KakaRoomFields.text(row, "problemReply")
                let value = KakaRoomFields.text(row, "operationContent")
                let action: FAQ.Action?
                switch row["operation"] as? String {
                case "copy" where !value.isEmpty:
                    action = .copy(value)
                case "page":
                    action = KakaDirectoryCampaign.internalDestination(value).map(FAQ.Action.open)
                default:
                    action = nil
                }
                guard !answer.isEmpty || action != nil else { return nil }
                return FAQ(id: index, title: title, answer: answer, action: action)
            }
            status = questions.isEmpty ? "No help topics are available right now." : ""
        } catch {
            guard store.session?.token == session, !Task.isCancelled else { return }
            status = store.message(error)
            retry = true
        }
    }
}

@MainActor
struct KakaStudioGiftBackpackView: View {
    private struct Gift: Identifiable {
        let id: Int64
        let name: String
        let count: Int64
        let expires: String
        let image: URL?

        init?(_ row: [String: Any], owner: Int64) {
            guard let id = KakaRoomFields.id(row, keys: ["backpackId"]),
                  let count = KakaRemoteClient.userID(row["quantity"]), count > 0 else { return nil }
            if let marker = row["userId"], !(marker is NSNull), KakaRemoteClient.userID(marker) != owner { return nil }
            let name = KakaRoomFields.text(row, "giftName").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return nil }
            self.id = id
            self.count = count
            self.name = String(name.prefix(120))
            let validity = KakaRemoteClient.userID(row["remainSeconds"])
            let description = KakaRoomFields.text(row, "remainingTimeDesc")
            expires = validity == -1 && description.isEmpty ? "No expiry" : String(description.prefix(120))
            image = KakaRoomFields.url(KakaRoomFields.text(row, "giftIcon"))
        }
    }

    @EnvironmentObject private var store: KakaNativeStore
    @State private var gifts: [Gift] = []
    @State private var page: Int? = 1
    @State private var requestID: UUID?
    @State private var status = ""
    private let pageSize = 20

    var body: some View {
        KakaStudioSheet(title: "Gift backpack", art: .gift) {
            ForEach(gifts) { gift in
                HStack(alignment: .top, spacing: 14) {
                    KakaNativeImage(asset: "line-gift.png", remote: gift.image)
                        .scaledToFit().frame(width: 42, height: 42).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: gift.name).font(.subheadline.weight(.semibold))
                        Text("\(gift.count) in backpack").font(.subheadline).foregroundStyle(KakaTheme.muted)
                        if !gift.expires.isEmpty { Text(verbatim: gift.expires).font(.caption).foregroundStyle(KakaTheme.muted) }
                    }
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
                .padding(.vertical, 4)
            }
            if requestID != nil { KakaRhythmProgress(title: "Loading backpack") }
            if !status.isEmpty { Text(status).foregroundStyle(KakaTheme.muted) }
            if requestID == nil, page != nil {
                KakaStudioButton(title: status.isEmpty ? "Load more gifts" : "Try again") { Task { await load() } }
            }
        }
        .task(id: store.session?.token) {
            requestID = nil
            page = 1
            gifts = []
            status = ""
            await load()
        }
    }

    private func load() async {
        guard requestID == nil, let page, let session = store.session?.token else { return }
        let request = UUID()
        requestID = request
        status = ""
        defer { if requestID == request { requestID = nil } }
        do {
            let owner = try await KakaAccountStore.shared.remoteUserID(session: session)
            guard requestID == request, store.session?.token == session, !Task.isCancelled else { return }
            let response = try await store.request("gift.backpack", ["scene": "", "page": page, "pageSize": pageSize])
            guard requestID == request, store.session?.token == session, !Task.isCancelled else { return }
            guard let result = response as? [String: Any] else { throw KakaAccountStore.Failure.rejected }
            let rows = KakaRoomFields.rows(result, keys: ["rows"])
            var seen = Set(gifts.map(\.id))
            let next = rows.compactMap { Gift($0, owner: owner) }.filter { seen.insert($0.id).inserted }
            gifts.append(contentsOf: next)
            self.page = rows.count == pageSize ? page + 1 : nil
            if gifts.isEmpty, self.page == nil { status = "Your gift backpack is empty." }
        } catch {
            guard requestID == request, store.session?.token == session, !Task.isCancelled else { return }
            status = store.message(error)
        }
    }
}

struct VavaProfileMetrics: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let following: Int64?
    let followers: Int64?

    var body: some View {
        if following != nil || followers != nil {
            if textSize.isAccessibilitySize {
                VStack(spacing: 8) { counts }
            } else {
                HStack(spacing: 8) { counts }
            }
        }
    }

    @ViewBuilder private var counts: some View {
        if let following, following >= 0 { metric("Following", count: following) }
        if let followers, followers >= 0 { metric("Followers", count: followers) }
    }

    private func metric(_ title: String, count: Int64) -> some View {
        VStack(spacing: 2) {
            Text(count >= 10_000 ? count.formatted(.number.notation(.compactName)) : count.formatted())
                .font(.system(.title3, design: .rounded).weight(.heavy))
                .monospacedDigit()
            Text(title).font(.caption.weight(.medium)).foregroundStyle(KakaTheme.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count.formatted()) \(title)")
    }
}

struct VavaProfileContacts: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let following: Bool
    var canFollow = true
    var narrow = false
    let toggleFollow: () -> Void
    let message: () -> Void

    var body: some View {
        if narrow || textSize >= .xxLarge {
            VStack(spacing: 10) { buttons }
        } else {
            HStack(spacing: 12) { buttons }
        }
    }

    @ViewBuilder private var buttons: some View {
        KakaStudioButton(title: following ? "Following" : "Follow",
                         icon: following ? "line-check.png" : "line-follow.png",
                         emphasis: !following, action: toggleFollow)
            .accessibilityHint(following ? "Unfollow this person" : "")
            .accessibilityAddTraits(following ? .isSelected : [])
            .disabled(!canFollow)
        KakaStudioButton(title: "Message", icon: "line-chat.png", emphasis: following, action: message)
    }
}

private struct VavaProfileRoomLink: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    let kind: KakaNativeRoom.Kind
    let audience: Int64?
    let checking: Bool
    let action: () -> Void

    var body: some View {
        let live = kind == .live
        let title = live ? "Watch live" : "Join voice room"
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(checking ? "Checking room…" : title)
                        .font(.system(.title3, design: .rounded).weight(.bold))
                    if let audience, live {
                        Text("\(audience.formatted()) watching").font(.subheadline.weight(.medium))
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                KakaGlyph(live ? "play" : "mic", size: 21)
                    .foregroundStyle(live ? KakaTheme.liveAccent : KakaTheme.voiceAccent)
                    .frame(width: 46, height: 46)
                    .background(KakaTheme.surface, in: Circle())
            }
            .multilineTextAlignment(.leading)
            .padding(.leading, 20).padding(.trailing, 16).padding(.vertical, 16)
            .frame(minHeight: 96)
            .background {
                KakaEditorialPhoto(asset: live ? "VavaVinyl" : "VavaFreestyleMic", alignment: .trailing)
                    .mask(LinearGradient(colors: [.black.opacity(0.42), .black], startPoint: .leading, endPoint: .trailing))
                    .opacity(contrast == .increased || reduceTransparency || textSize.isAccessibilitySize ? 0.20 : 1)
                    .background(KakaTheme.surface)
            }
            .clipShape(shape)
            .contentShape(shape)
        }
        .buttonStyle(KakaPressStyle())
    }
}

@MainActor
struct KakaNativeHostView: View {
    private struct ActiveRoom: Identifiable {
        let kind: KakaNativeRoom.Kind
        let roomID: Int64
        var audience: Int64? = nil
        var id: String { kind.rawValue }
    }

    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    let host: KakaNativeHost
    @State private var refreshed: KakaNativeHost?
    @State private var birthday: String?
    @State private var blocked: Bool?
    @State private var profileError = ""
    @State private var blockError = ""
    @State private var busy = false
    @State private var chatHost: KakaNativeHost?
    @State private var activeRooms: [ActiveRoom] = []
    @State private var joiningRoom: KakaNativeRoom.Kind?
    @State private var showingSafety = false
    @StateObject private var hostTimeline = MomentTimeline()
    @State private var followingCount: Int64?
    @State private var followerCount: Int64?
    @State private var cardFollowing: Bool?
    @State private var level = ""
    @State private var hasGiftWall = false
    @State private var showingGifts = false

    private var current: KakaNativeHost { refreshed ?? host }
    private var canBlock: Bool { blocked != true && !store.blockedMemberIDs.contains(host.id) }
    private var following: Bool {
        if !store.followingLoaded, let cardFollowing { return cardFollowing }
        return store.followedIDs.contains(host.id)
    }
    private var metadata: String {
        [level, birthday.map { "Birthday · \($0)" } ?? ""].filter { !$0.isEmpty }.joined(separator: "  ·  ")
    }
    private var availableRooms: [KakaNativeRoom] {
        store.knownRooms.values.filter { room in
            room.host?.id == host.id && !store.isHidden(room.id) && !store.isLiveEnded(room)
        }
        .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    var body: some View {
        GeometryReader { geometry in
            let gutter: CGFloat = geometry.size.width < 350 ? 16 : 20
            let width = max(1, min(600, geometry.size.width - gutter * 2))
            let edgeToEdge = width < 600 && geometry.size.height > 430
            let compact = width < 282 || textSize >= .xxLarge
            let rooms = availableRooms
            let otherRooms = rooms.filter { room in
                !activeRooms.contains { $0.kind == room.kind && $0.roomID == room.serverID }
            }
            let cover = rooms.compactMap(\.cover).first { $0 != current.portrait && $0 != host.portrait }
            ZStack(alignment: .top) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        KakaProfileIdentity(portrait: current.portrait, name: current.name, style: current.style,
                                            bio: current.bio, narrow: compact, cover: blocked == false ? cover : nil,
                                            coverBleed: edgeToEdge ? gutter : 0,
                                            coverTop: edgeToEdge ? geometry.safeAreaInsets.top : 0,
                                            expandedPortrait: true, metadata: blocked == false ? metadata : nil, profileID: host.id) {
                            profileAccessory(compact: compact)
                        }
                        if blocked == false {
                            VavaProfileContacts(following: following, narrow: compact) {
                                Task { await toggleFollow() }
                            } message: {
                                guard chatHost == nil, !store.blockedMemberIDs.contains(host.id) else { return }
                                chatHost = current
                            }
                            .disabled(busy || joiningRoom != nil)
                            ForEach(activeRooms) { room in
                                VavaProfileRoomLink(kind: room.kind, audience: room.audience,
                                                    checking: joiningRoom == room.kind) {
                                    Task { await enterActiveRoom(room) }
                                }
                                .disabled(joiningRoom != nil || busy)
                            }
                        }
                        profileStatus
                        if blocked == false {
                            VavaHostMoments(timeline: hostTimeline)
                                .disabled(joiningRoom != nil)
                            if hasGiftWall {
                                KakaStudioRow(title: "Gift wall", icon: "line-gift.png") { showingGifts = true }
                                    .disabled(joiningRoom != nil)
                            }
                            if !otherRooms.isEmpty {
                                hostedRooms(otherRooms)
                            }
                        }
                    }
                    .frame(maxWidth: 600)
                    .padding(.horizontal, gutter)
                    .padding(.top, edgeToEdge ? 0 : 10)
                    .padding(.bottom, 28)
                    .frame(maxWidth: .infinity)
                }
                .ignoresSafeArea(.container, edges: edgeToEdge ? .top : [])
                profileBar
                    .padding(.horizontal, edgeToEdge ? 0 : 10)
                    .frame(maxWidth: 600)
                    .padding(.horizontal, gutter)
                    .padding(.top, edgeToEdge ? 6 : 20)
            }
        }
        .foregroundStyle(KakaTheme.ink)
        .fullScreenCover(isPresented: $showingGifts) { KakaHostGiftWallSheet(host: current) }
        .fullScreenCover(isPresented: $showingSafety) {
            VavaMemberSafety(userID: host.id, name: current.name, account: nil, context: "Host profile",
                             allowsBlock: canBlock, hostProfile: true, portrait: current.portrait) {
                blocked = true
                blockError = ""
            }
        }
        .fullScreenCover(item: $chatHost) { person in
            KakaProfileConversation(host: person)
        }
        .onChange(of: store.blockedMemberIDs) { ids in
            hostTimeline.applyBlocks(ids)
            if ids.contains(host.id) {
                blocked = true
                showingGifts = false
            }
        }
        .task(id: host.id) {
            async let presence: Void = loadActiveRooms()
            await loadProfile()
            await loadBlockStatus()
            await presence
        }
    }

    private var profileBar: some View {
        HStack(spacing: 8) {
            KakaBackButton { store.back() }
            Spacer(minLength: 8)
            if let viewer = store.session?.userID, host.id > 0, host.id != viewer {
                let label = canBlock ? "Safety, report or block \(current.name)" : "Safety, report \(current.name)"
                VavaSafetyTrigger(label: label, placement: textSize.isAccessibilitySize ? .toolbar : .profile) {
                    showingSafety = true
                }
                    .disabled(joiningRoom != nil || (busy && blocked != nil))
            }
        }
    }

    @ViewBuilder private func profileAccessory(compact: Bool) -> some View {
        if blocked == true, host.id != store.session?.userID {
            KakaStudioButton(title: "Unblock") { Task { await unblock() } }
                .fixedSize(horizontal: !compact, vertical: true)
                .accessibilityLabel("Unblock \(current.name)")
                .disabled(busy)
        } else if blocked == false {
            VavaProfileMetrics(following: followingCount, followers: followerCount)
        }
    }

    @ViewBuilder private var profileStatus: some View {
        if !profileError.isEmpty {
            Text(profileError).foregroundStyle(KakaStudioCopy.error)
            KakaStudioButton(title: "Retry profile") { Task { await loadProfile() } }
        }
        if !blockError.isEmpty {
            Text(blockError).foregroundStyle(KakaStudioCopy.error)
            if blocked == nil {
                KakaStudioButton(title: "Retry block settings") { Task { await loadBlockStatus() } }
                    .disabled(busy)
            }
        } else if blocked == nil, host.id != store.session?.userID {
            KakaRhythmProgress(title: "Loading profile")
        }
    }

    private func hostedRooms(_ rooms: [KakaNativeRoom]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            KakaSectionHeading("Hosted rooms")
            ForEach(rooms) { room in
                KakaStudioRow(title: room.title, detail: room.format, icon: room.kind.actionArt, cover: room.cover) {
                    store.open(.room(room))
                }
                .disabled(joiningRoom != nil)
            }
        }
    }

    private func loadActiveRooms() async {
        guard let session = store.session?.token, let result = try? await fetchActiveRooms(),
              isViewingHost(session: session), canBlock else { return }
        activeRooms = result.rooms
        hostTimeline.showHostPosts(result.profile, author: host.id, excluding: store.blockedMemberIDs)
    }

    private func fetchActiveRooms() async throws -> (rooms: [ActiveRoom], profile: KakaV2API.AnchorDetailResult) {
        async let presence: Any? = try? await store.request("getHostPresence", ["userIds": [host.id]])
        let profile = try await store.request("getHostPortrait", ["userId": host.id])
        let status = await presence
        guard let profile = profile as? [String: Any], KakaNativeHost.parse(profile, expectedID: host.id) != nil else {
            throw KakaStudioIssue(text: "This host could not be verified.")
        }
        let fields = KakaNativeHost.fields(in: profile)
        let summary = (fields["agoraLiveSimpleVO"] ?? fields["liveRoom"]) as? [String: Any]
        let liveID = KakaRoomFields.id(fields, keys: ["liveRoomId"])
            ?? summary.flatMap { KakaRoomFields.id($0, keys: ["roomId", "id"]) }
            ?? (KakaRoomFields.flag(fields["liveFlag"]) ? KakaRoomFields.id(fields, keys: ["roomId"]) : nil)
        let root: Any? = (status as? [String: Any])?["data"] ?? status
        let byID = (root as? [String: Any])?[String(host.id)] as? [String: Any]
        let statusRow = byID ?? root.flatMap {
            KakaRoomFields.rows($0, keys: ["rows", "records", "result"])
                .first { KakaRoomFields.id($0, keys: ["userId"]) == host.id }
        }
        let voiceID = KakaRemoteClient.userID(fields["partyRoomId"] ?? statusRow?["partyRoomId"])
        var result: [ActiveRoom] = []
        if let liveID, !store.isHidden(String(liveID)) {
            let summaryID = summary.flatMap { KakaRoomFields.id($0, keys: ["roomId", "id"]) }
            let audience = KakaRemoteClient.userID(summary?["joinNum"]).flatMap { count in
                summaryID == liveID && count >= 0 ? count : nil
            }
            result.append(ActiveRoom(kind: .live, roomID: liveID, audience: audience))
        }
        if let voiceID, voiceID > 0, !store.isHidden("party-\(voiceID)") {
            result.append(ActiveRoom(kind: .voice, roomID: voiceID))
        }
        return (result, KakaV2API.AnchorDetailResult(raw: profile))
    }

    private func enterActiveRoom(_ selected: ActiveRoom) async {
        guard joiningRoom == nil, blocked == false, let session = store.session?.token else { return }
        joiningRoom = selected.kind
        defer { joiningRoom = nil }
        do {
            let fresh = try await fetchActiveRooms().rooms
            guard isViewingHost(session: session), blocked == false else { return }
            activeRooms = fresh
            guard fresh.contains(where: { $0.kind == selected.kind && $0.roomID == selected.roomID }) else {
                store.notify("This room is no longer available.")
                return
            }
            switch selected.kind {
            case .live:
                let response = try await store.request("getLiveRoom", ["roomId": selected.roomID])
                guard isViewingHost(session: session), blocked == false else { return }
                guard let payload = response as? [String: Any],
                      let room = [payload, payload["detail"] as? [String: Any]].compactMap({ $0 })
                        .compactMap({ KakaNativeRoom.parse($0, kind: .live) })
                        .first(where: { $0.serverID == selected.roomID && $0.host?.id == host.id }),
                      !store.isHidden(room.id), !store.isLiveEnded(room) else {
                    activeRooms.removeAll { $0.kind == .live }
                    store.notify("This live is no longer available.")
                    return
                }
                store.remember([room])
                store.openLive(room, lineup: [room])
            case .voice:
                if let room = KakaNativeRoom.voiceInvitation(roomID: selected.roomID) { store.open(.room(room)) }
            }
        } catch {
            if isViewingHost(session: session) { store.notify(store.message(error)) }
        }
    }

    private func isViewingHost(session: UUID) -> Bool {
        guard !Task.isCancelled, store.session?.token == session,
              case .host(let displayed) = store.route else { return false }
        return displayed.id == host.id
    }

    private func loadProfile() async {
        guard let token = store.session?.token else { return }
        profileError = ""
        do {
            let result = try await store.request("getHost", ["userId": host.id])
            guard !Task.isCancelled, store.session?.token == token else { return }
            guard let response = result as? [String: Any],
                  let verified = KakaNativeHost.parse(response, expectedID: host.id) else {
                throw KakaStudioIssue(text: "This host could not be verified.")
            }
            refreshed = KakaNativeHost(id: host.id, name: verified.name == "Host" ? host.name : verified.name,
                                       bio: verified.bio.isEmpty ? host.bio : verified.bio,
                                       portrait: verified.portrait ?? host.portrait,
                                       style: verified.style.isEmpty ? host.style : verified.style)
            let card = KakaNativeHost.fields(in: response)
            let details = KakaV2API.UserPersonalCardResult(raw: card)
            guard details.userId == host.id else {
                followingCount = nil
                followerCount = nil
                cardFollowing = nil
                birthday = nil
                level = ""
                hasGiftWall = false
                return
            }
            followingCount = details.follow
            followerCount = details.fans
            cardFollowing = details.isFollow
            level = card.string("levelName")
            hasGiftWall = ["giftWalls", "receiveGiftWalls"].contains { key in
                let gifts = (response[key] ?? card[key]) as? [KakaMemberFields] ?? []
                return gifts.contains { !$0.string("giftName").isEmpty || $0.picture("giftImg") != nil }
            }
            // Only display month and day from the verified public card.
            birthday = nil
            if let date = details.birthday,
               date.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil {
                let formatter = DateFormatter()
                formatter.locale = Locale(identifier: "en_US_POSIX")
                formatter.dateFormat = "yyyy-MM-dd"
                if let value = formatter.date(from: date), formatter.string(from: value) == date {
                    formatter.dateFormat = "MMM d"
                    birthday = formatter.string(from: value)
                }
            }
        } catch {
            if !Task.isCancelled, store.session?.token == token { profileError = store.message(error) }
        }
    }

    private func loadBlockStatus() async {
        guard let token = store.session?.token, host.id != store.session?.userID, !busy else { return }
        blockError = ""
        busy = true
        defer { busy = false }
        do {
            let result = try await store.request("creator.blocked", ["userID": host.id])
            guard !Task.isCancelled, store.session?.token == token else { return }
            guard let value = result as? Bool else { throw KakaStudioIssue(text: "Couldn’t load block settings.") }
            blocked = value || store.blockedMemberIDs.contains(host.id)
        } catch {
            if !Task.isCancelled, store.session?.token == token { blockError = store.message(error) }
        }
    }

    private func unblock() async {
        guard blocked == true, !busy, let token = store.session?.token else { return }
        busy = true
        defer { busy = false }
        blockError = ""
        do {
            _ = try await store.request("creator.block", ["userID": host.id, "blocked": false])
            guard store.session?.token == token else { return }
            blocked = false
            store.notify("User unblocked.")
            await loadActiveRooms()
        } catch {
            if store.session?.token == token { blockError = store.message(error) }
        }
    }

    private func toggleFollow() async {
        guard !busy, blocked == false, joiningRoom == nil, let token = store.session?.token else { return }
        busy = true
        defer { busy = false }
        do {
            let requested = !following
            // The relationship list can finish loading after the public card.
            try await store.loadFollowing()
            guard isViewingHost(session: token), blocked == false else { return }
            if store.followedIDs.contains(host.id) != requested {
                try await store.toggleFollow(current)
            }
            guard isViewingHost(session: token), blocked == false, following == requested else { return }
            store.notify(following ? "Added to Following." : "Removed from Following.")
            await loadProfile()
        } catch {
            if store.session?.token == token { store.notify(store.message(error)) }
        }
    }
}

@MainActor
private struct KakaAccountLinkView: View {
    @EnvironmentObject private var store: KakaNativeStore
    @State private var phone = false
    @State private var area = ""
    @State private var account = ""
    @State private var code = ""
    @State private var sent = false
    @State private var working = false
    @State private var linked = false
    @State private var status = ""
    @State private var resendAfter = Date.distantPast

    private var destination: String {
        let value = account.trimmingCharacters(in: .whitespacesAndNewlines)
        return phone ? value : value.lowercased()
    }

    private func digits(_ value: String) -> Bool {
        !value.isEmpty && value.utf8.allSatisfy { (48...57).contains($0) }
    }

    private var valid: Bool {
        if !phone { return KakaAccountStore.validEmail(destination) }
        return digits(area) && area.count <= 3 && !area.hasPrefix("0") &&
            digits(destination) && destination.count + area.count <= 15
    }

    var body: some View {
        KakaRoomSheet(title: "Link email or phone", locked: working, art: .account) {
            if linked {
                Text("Linked successfully").font(.headline)
                Text(verbatim: phone ? "+\(area) \(destination)" : destination)
            } else {
                fields.disabled(working)
                if !status.isEmpty {
                    Text(status).font(.footnote).foregroundStyle(KakaTheme.muted)
                        .accessibilityAddTraits(.updatesFrequently)
                }
            }
        }
        .modifier(VavaSheetPresentation())
        .interactiveDismissDisabled(working)
    }

    @ViewBuilder private var fields: some View {
        if sent {
            Text(verbatim: "Enter the six-digit code sent to " + (phone ? "+\(area) \(destination)" : destination))
                .font(.subheadline)
            TextField("Verification code", text: $code)
                .textContentType(.oneTimeCode).keyboardType(.numberPad)
                .padding(14).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            KakaStudioButton(title: phone ? "Link phone" : "Link email", emphasis: true) {
                Task { await submit(bind: true) }
            }.disabled(!digits(code) || code.count != 6)
            KakaStudioButton(title: "Change contact") { sent = false; code = ""; status = "" }
        } else {
            HStack {
                KakaStudioButton(title: "Email", emphasis: !phone) { select(false) }
                KakaStudioButton(title: "Phone", emphasis: phone) { select(true) }
            }
            HStack {
                if phone {
                    Text("+")
                    TextField("44", text: $area).keyboardType(.numberPad)
                        .accessibilityLabel("Country calling code").frame(width: 62)
                }
                TextField(phone ? "Phone number" : "Email address", text: $account)
                    .textInputAutocapitalization(.never).disableAutocorrection(true)
                    .keyboardType(phone ? .numberPad : .emailAddress)
                    .textContentType(phone ? .telephoneNumber : .emailAddress)
            }.padding(14).background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
        }
        TimelineView(.periodic(from: .now, by: 1)) { moment in
            let remaining = max(0, Int(ceil(resendAfter.timeIntervalSince(moment.date))))
            KakaStudioButton(title: remaining > 0 ? "Resend in \(remaining)s" : (sent ? "Resend code" : "Send code"),
                             emphasis: !sent) { Task { await submit(bind: false) } }
                .disabled(!valid || remaining > 0)
        }
    }

    private func select(_ usePhone: Bool) {
        guard phone != usePhone else { return }
        phone = usePhone
        account = ""
        status = ""
    }

    private func submit(bind: Bool) async {
        guard !linked, !working, valid,
              bind ? (sent && digits(code) && code.count == 6) : Date() >= resendAfter else { return }
        working = true
        status = ""
        defer { working = false }
        do {
            let request: KakaV2Request
            if bind {
                request = try .userAccountInfoBind(accountName: destination, accountType: phone ? 2 : 1,
                                                    areaCode: phone ? area : nil, code: code)
            } else {
                request = try .userAccountInfoSend(accountName: destination, accountType: phone ? 2 : 1,
                                                    areaCode: phone ? area : nil)
            }
            let result = try await store.request(request)
            guard (result as? Bool) != false else { throw KakaAccountStore.Failure.rejected }
            code = ""
            if bind { linked = true }
            else {
                sent = true
                resendAfter = Date().addingTimeInterval(60)
            }
        } catch { status = store.message(error) }
    }
}
