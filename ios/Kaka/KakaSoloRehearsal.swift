import AVFoundation
import Combine
import SwiftUI

/// A performance reads a snapshot. Changing speed or looping never rewrites the draft.
@MainActor
struct KakaSoloRehearsal: View {
    @Environment(\.scenePhase) private var scene
    let lines: [String]
    let bpm: Int
    @State private var adjustment = 0
    @State private var click = true
    @State private var memory = false
    @State private var revealed = false
    @State private var loop = 0
    @State private var bar = 0
    @State private var beat = 0
    @State private var preparing = false
    @State private var finished = false
    @State private var message = ""
    @State private var clock: KakaRoomMetronome?
    @State private var silentClock: Task<Void, Never>?

    private var playing: Bool { clock != nil || silentClock != nil }
    private var speed: Int { min(180, max(60, bpm + adjustment)) }
    private var first: Int { loop == 2 ? (bar / 4) * 4 : 0 }
    private var last: Int { loop == 2 ? min(first + 3, lines.count - 1) : lines.count - 1 }
    private var next: Int? { bar < last ? bar + 1 : (loop == 0 ? nil : first) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !lines.isEmpty {
                prompter
                controls
                if !playing { settings }
            }
        }
        .onChange(of: scene) { if $0 != .active { stop() } }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .receive(on: RunLoop.main)) { notification in
            guard let kind = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  kind == AVAudioSession.InterruptionType.began.rawValue, clock != nil else { return }
            stop()
        }
        .onDisappear { stop() }
    }

    private var prompter: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(finished ? "Take complete" : (preparing ? "Count in" : "Bar \(bar + 1) of \(lines.count)"))
                    .foregroundStyle(KakaTheme.accent)
                Spacer()
                Text("\(speed) BPM").foregroundStyle(KakaTheme.muted)
            }
            .font(.subheadline.bold().monospacedDigit())
            KakaBeatCount(active: playing ? beat : nil)
            Text(displayLine(bar, hide: memory && !revealed))
                .font(.title.weight(.bold))
                .frame(maxWidth: .infinity, minHeight: 94, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            if memory {
                Button {
                    revealed.toggle()
                } label: {
                    Text(revealed ? "Hide line" : "Reveal line").font(.subheadline.bold())
                        .foregroundStyle(KakaTheme.accent)
                        .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Text(next.map { "Next · " + displayLine($0, hide: memory) } ?? "Last bar")
                .font(.body).foregroundStyle(KakaTheme.muted)
                .frame(minHeight: 46, alignment: .topLeading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func displayLine(_ index: Int, hide: Bool) -> String {
        let line = lines[index].trimmingCharacters(in: .whitespacesAndNewlines)
        if line.isEmpty { return "Freestyle this bar" }
        guard hide, let firstWord = line.split(whereSeparator: { $0.isWhitespace }).first else { return line }
        return String(firstWord) + "…"
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !message.isEmpty { Text(message).font(.subheadline).foregroundStyle(KakaTheme.liveAccent) }
            KakaStudioButton(title: playing ? "Pause" : (finished ? "Another take" : "Start with four beats"),
                             icon: playing ? "line-stop.png" : "line-play.png", emphasis: true) {
                if playing { stop() } else { start() }
            }
            if !playing {
                Text("Choose a starting bar. Each line gets four beats.")
                    .font(.footnote).foregroundStyle(KakaTheme.muted)
                KakaSectionPicker(titles: lines.indices.map { String($0 + 1) }, selected: bar, compact: true) {
                    bar = $0
                    revealed = false
                    finished = false
                }
            }
        }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Repeat").font(.headline)
            KakaSectionPicker(titles: ["Once", "Whole verse", "Four bars"], selected: loop, compact: true) {
                loop = $0
                finished = false
            }
            if loop == 2 {
                Text("Loop bars \(first + 1)–\(last + 1)").font(.subheadline).foregroundStyle(KakaTheme.accent)
            }
            Text("Rehearsal tempo").font(.headline)
            HStack(spacing: 8) {
                KakaStudioButton(title: "−5") { adjustment = max(60, speed - 5) - bpm }
                    .accessibilityLabel("Slower").disabled(speed == 60)
                KakaStudioButton(title: "\(speed) BPM") { adjustment = 0 }
                    .accessibilityLabel("Reset to \(bpm) BPM")
                KakaStudioButton(title: "+5") { adjustment = min(180, speed + 5) - bpm }
                    .accessibilityLabel("Faster").disabled(speed == 180)
            }
            KakaSectionPicker(titles: ["Click track", "Silent"], selected: click ? 0 : 1, compact: true) {
                click = $0 == 0
                message = ""
            }
            KakaSectionPicker(titles: ["Full lines", "First words"], selected: memory ? 1 : 0, compact: true) {
                memory = $0 == 1
                revealed = false
            }
        }
    }

    private func start() {
        guard !playing, !lines.isEmpty, scene == .active else { return }
        if finished { bar = 0 }
        finished = false
        revealed = false
        message = ""
        preparing = true
        beat = 0
        if click && !KakaRealtimeMedia.localAudioAvailable {
            click = false
            message = "Audio is in use. Follow the silent count instead."
        }
        if click {
            let player = KakaRoomMetronome()
            do {
                try player.start(bpm: speed, interrupted: {
                    clock = nil
                    preparing = false
                    message = "Audio is in use. Switch to Silent to keep practicing."
                }) { advance(to: $0) }
                clock = player
                return
            } catch {
                player.stop()
                click = false
                message = "Click track unavailable. Following the beat in silent mode."
            }
        }
        let interval = UInt64(60_000_000_000 / speed)
        silentClock = Task { @MainActor in
            let start = DispatchTime.now().uptimeNanoseconds
            var count: UInt64 = 0
            while !Task.isCancelled {
                advance(to: Int(count % 4))
                count += 1
                let next = start + count * interval
                let now = DispatchTime.now().uptimeNanoseconds
                guard next > now else { stop(); return }
                do { try await Task.sleep(nanoseconds: next - now) } catch { return }
            }
        }
    }

    private func advance(to pulse: Int) {
        if pulse == 0 && beat == 3 {
            if preparing {
                preparing = false
            } else if let next {
                bar = next
                revealed = false
            } else {
                finished = true
                stop()
                return
            }
        }
        beat = pulse
    }

    private func stop() {
        silentClock?.cancel()
        silentClock = nil
        clock?.stop()
        clock = nil
        preparing = false
    }
}

struct KakaBeatCount: View {
    let active: Int?

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<4, id: \.self) { pulse in
                let current = active == pulse
                Text("\(pulse + 1)").font(.title2.weight(current ? .black : .medium))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(current ? KakaTheme.base : KakaTheme.muted)
                    .modifier(KakaControlSurface(fill: current ? KakaTheme.accent : KakaTheme.surface))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(active.map { "Beat \($0 + 1) of 4" } ?? "Four beats per bar")
        .accessibilityAddTraits(.updatesFrequently)
    }
}
