import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

@MainActor
struct KakaVoiceRoomMusic {
    let context: KakaVoiceManagementContext
    enum Library: Int, CaseIterable {
        case system = 1, favorites, local

        var title: String {
            switch self {
            case .system: return "Library"
            case .favorites: return "Liked"
            case .local: return "Imports"
            }
        }
    }

    struct Track: Identifiable {
        let id: Int64
        let name: String
        let duration: Int64?
        let type: Int64
        var key: String { "\(type)-\(id)" }
        let liked: Bool

        init?(_ row: [String: Any]) {
            guard let id = KakaRoomFields.id(row, keys: ["id"]),
                  let type = KakaRemoteClient.userID(row["musicType"]), type == 1 || type == 3 else { return nil }
            self.type = type
            let name = KakaRoomFields.text(row, "songName").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return nil }
            self.id = id
            self.name = String(name.prefix(120))
            duration = KakaRemoteClient.userID(row["durationSeconds"]).flatMap { (1...86_400).contains($0) ? $0 : nil }
            liked = KakaVoiceManagementContext.flag(row, "like") == true
        }
    }

    struct Settings {
        let enabled: Bool
        let current: Int64?
        let title: String
        let playing: Bool
        let volume: Int64?
        let mode: Int64
        let type: Int64?
    }

    enum Change {
        case enabled(Bool)
        case play(Track)
        case pause
        case adjust(volume: Int64, mode: Int64)
        case liked(Track, Bool)
        case upload(URL)
        case remove(Track)
    }

    enum Failure: LocalizedError {
        case unavailable, disabled, fileType, fileSize, upload

        var errorDescription: String? {
            switch self {
            case .unavailable: return "Room music is unavailable."
            case .disabled: return "Enable room music before playing a track."
            case .fileType: return "Choose an MP3, M4A, AAC or WAV audio file."
            case .fileSize: return "Choose a nonempty audio file of 10 MB or less."
            case .upload: return "The track couldn’t be uploaded. Check the playlist before trying again."
            }
        }
    }

    func catalog(_ library: Library, offset: Int, in store: KakaNativeStore) async throws -> (tracks: [Track], next: Int?) {
        var fields = ["musicType": library.rawValue]
        if library == .system {
            fields["pageSize"] = 20
            fields["offset"] = offset
        }
        let payload = try await request("list", fields: fields, in: store)
        guard let rows = (payload as? [String: Any])?["rows"] as? [[String: Any]] else { throw Failure.unavailable }
        var seen = Set<String>()
        let tracks = rows.compactMap(Track.init).filter { seen.insert($0.key).inserted }
        return (tracks, library == .system && rows.count == 20 ? offset + rows.count : nil)
    }

    func settings(in store: KakaNativeStore) async throws -> Settings {
        let payload = try await request("settings", in: store)
        guard let fields = payload as? [String: Any],
              let enabled = KakaVoiceManagementContext.flag(fields, "isEnabled") else { throw Failure.unavailable }
        if let reported = KakaRoomFields.id(fields, keys: ["roomId"]), reported != context.roomID { throw Failure.unavailable }
        return Settings(enabled: enabled, current: KakaRoomFields.id(fields, keys: ["currentSongId"]),
                        title: String(KakaRoomFields.text(fields, "songName").prefix(120)),
                        playing: KakaRemoteClient.userID(fields["playStatus"]) == 1,
                        volume: KakaRemoteClient.userID(fields["volume"]).flatMap { (0...100).contains($0) ? $0 : nil },
                        mode: KakaRemoteClient.userID(fields["playMode"]).flatMap { (1...3).contains($0) ? $0 : nil } ?? 1,
                        type: KakaRemoteClient.userID(fields["musicType"]))
    }

    func apply(_ change: Change, in store: KakaNativeStore) async throws {
        switch change {
        case .enabled(let enable):
            try await context.requirePermission(in: store)
            guard let state = context.state(in: store), !state.messagingRoom.isEmpty else { throw Failure.unavailable }
            try await mutate("enableMusic", fields: ["isEnable": enable ? 1 : 0, "yxRoomId": state.messagingRoom], in: store)
        case .liked(let track, let liked):
            try await mutate("like", fields: ["songId": track.id, "musicType": track.type, "type": liked ? 1 : 0], in: store)
        case .play(let track):
            try await context.requirePermission(in: store)
            let current = try await settings(in: store)
            guard current.enabled else { throw Failure.disabled }
            // Party starts an Agora cloud player. Publishing the same song locally would duplicate it.
            try await mutate("play", fields: ["songId": track.id, "musicType": track.type, "actionType": 1,
                                              "playMode": current.mode, "volume": current.volume ?? 50], in: store)
        case .pause:
            try await context.requirePermission(in: store)
            try await mutate("play", fields: ["actionType": 2], in: store)
        case .adjust(let volume, let mode):
            try await context.requirePermission(in: store)
            let current = try await settings(in: store)
            guard current.enabled, (0...100).contains(volume), (1...3).contains(mode) else { throw Failure.unavailable }
            var fields: [String: Any] = ["volume": volume, "playMode": mode, "playStatus": current.playing ? 1 : 0]
            fields["songId"] = current.current
            try await mutate("update", fields: fields, in: store)
        case .remove(let track):
            guard track.type == 3, context.state(in: store) != nil else { throw Failure.unavailable }
            _ = try await store.request(.partyMusicRemoveLocalMusic(musicIdList: [track.id]))
        case .upload(let file):
            let owner = try await context.requirePermission(in: store).userID
            try await upload(file, owner: owner, in: store)
        }
    }

    private func upload(_ file: URL, owner: Int64, in store: KakaNativeStore) async throws {
        let suffix = file.pathExtension.lowercased()
        let types = ["m4a": "audio/mp4", "aac": "audio/aac", "wav": "audio/wav", "mp3": "audio/mpeg"]
        guard file.isFileURL, owner > 0, let contentType = types[suffix] else { throw Failure.fileType }
        let name = String(file.deletingPathExtension().lastPathComponent
            .trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
        guard !name.isEmpty, name.rangeOfCharacter(from: .controlCharacters) == nil else { throw Failure.fileType }
        let (audio, duration) = try await Task.detached(priority: .utility) {
            let count = 10 * 1024 * 1024
            let access = file.startAccessingSecurityScopedResource()
            defer { if access { file.stopAccessingSecurityScopedResource() } }
            let values = try file.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
            guard values.isRegularFile == true, let size = values.fileSize, (1...count).contains(size) else {
                throw Failure.fileSize
            }
            let handle = try FileHandle(forReadingFrom: file)
            defer { try? handle.close() }
            guard let data = try handle.read(upToCount: count + 1), (1...count).contains(data.count) else { throw Failure.fileSize }
            let duration = try await AVURLAsset(url: file).load(.duration)
            guard duration.seconds.isFinite, duration.seconds > 0, duration.seconds <= 86_400 else { throw Failure.fileType }
            return (data, Int64(duration.seconds.rounded(.up)))
        }.value
        let url: URL
        do {
            url = try await KakaAvatarUpload.shared.storeMedia(audio, suffix: suffix, contentType: contentType,
                limit: 10 * 1024 * 1024, account: owner, session: context.session) { context.state(in: store) != nil }
        } catch is KakaAvatarUpload.Failure {
            throw Failure.upload
        }
        try await context.requirePermission(in: store)
        let track: [String: Any] = ["songName": name, "musicUrl": url.absoluteString,
                                    "durationSeconds": duration, "fileFormat": suffix]
        try await mutate("uploadLocalMusic", fields: ["musicList": [track]], in: store)
    }

    private func mutate(_ command: String, fields: [String: Any], in store: KakaNativeStore) async throws {
        let result = try await request(command, fields: fields, in: store)
        if let fields = result as? [String: Any] {
            if KakaVoiceManagementContext.flag(fields, "success") == false { throw Failure.unavailable }
        } else if let accepted = result as? Bool, !accepted {
            throw Failure.unavailable
        }
    }

    private func request(_ command: String, fields: [String: Any] = [:], in store: KakaNativeStore) async throws -> Any {
        guard context.state(in: store) != nil else { throw CancellationError() }
        var body = fields
        if command != "list" && command != "like" { body["roomId"] = context.roomID }
        let data = try await KakaAccountStore.shared.call(path: "/_v2/party/music/" + command,
                                                         body: try KakaRemoteClient.json(body), session: context.session)
        guard context.state(in: store) != nil else { throw CancellationError() }
        return try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
    }

}

@MainActor
struct KakaVoiceRoomMusicSheet: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    let music: KakaVoiceRoomMusic
    @State private var library = KakaVoiceRoomMusic.Library.system
    @State private var nextOffset: Int?
    @State private var tracks: [KakaVoiceRoomMusic.Track] = []
    @State private var settings: KakaVoiceRoomMusic.Settings?
    @State private var canManage = false
    @State private var busy = false
    @State private var importing = false
    @State private var removing: Int64?
    @State private var feedback = ""

    var body: some View {
        KakaRoomSheet(title: "Room music", locked: busy) {
            if settings != nil { nowPlaying }
            if let settings, canManage { musicActions(settings) }
            if busy { KakaRhythmProgress(title: settings == nil ? "Loading room music" : "Updating room music") }
            if !feedback.isEmpty {
                feedbackRow(feedback)
            }
            playlist
        }
        .interactiveDismissDisabled(busy)
        .task { await update() }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.audio]) { result in
            switch result {
            case .success(let url): Task { await update(.upload(url)) }
            case .failure: feedback = "The audio file couldn’t be opened."
            }
        }
    }

    private var nowPlaying: some View {
        let playing = settings?.enabled == true && settings?.playing == true
        let title = settings?.title ?? ""
        return HStack(spacing: 14) {
            if textSize < .xxLarge {
                KakaGlyph("signal", size: 24)
                    .foregroundStyle(playing ? KakaTheme.voiceAccent : KakaTheme.muted)
                    .frame(width: 44, height: 44)
                    .background(KakaTheme.voiceAccent.opacity(0.08), in: Circle())
            }
            VStack(alignment: .leading, spacing: 5) {
                if let settings {
                    Text(playing ? "Now playing" : settings.enabled ? "On standby" : "Music off")
                        .font(.subheadline.bold())
                        .foregroundStyle(KakaTheme.voiceAccent)
                    if playing, !title.isEmpty {
                        Text(title).font(.system(.title3, design: .rounded).bold())
                            .lineLimit(textSize.isAccessibilitySize ? nil : 2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if settings.enabled, let volume = settings.volume {
                        Text("Room volume · \(volume)%").font(.caption.monospacedDigit()).foregroundStyle(KakaTheme.muted)
                    }
                }
            }
        }
        .padding(14)
        .modifier(KakaVoiceControlSurface())
        .accessibilityElement(children: .combine)
    }

    private func musicActions(_ settings: KakaVoiceRoomMusic.Settings) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            KakaRoomActionGroup {
                KakaRoomButton(title: settings.enabled ? "Turn music off" : "Enable music",
                               asset: settings.enabled ? "line-stop.png" : "line-play.png",
                               selected: !settings.enabled) {
                    Task { await update(.enabled(!settings.enabled)) }
                }
                KakaRoomButton(title: "Import track", asset: "line-create.png") { importing = true }
            }
            .disabled(busy)
            if settings.enabled {
                let volume = settings.volume ?? 50
                let modes = ["In order", "Shuffle", "Repeat one"]
                KakaRoomActionGroup {
                    KakaRoomButton(title: modes[Int(settings.mode - 1)]) {
                        Task { await update(.adjust(volume: volume, mode: settings.mode % 3 + 1)) }
                    }
                    .accessibilityHint("Changes playback mode")
                    KakaRoomButton(title: "−10%") {
                        Task { await update(.adjust(volume: max(0, volume - 10), mode: settings.mode)) }
                    }
                    .disabled(volume == 0)
                    KakaRoomButton(title: "+10%") {
                        Task { await update(.adjust(volume: min(100, volume + 10), mode: settings.mode)) }
                    }
                    .disabled(volume == 100)
                    if settings.playing {
                        KakaRoomButton(title: "Pause", asset: "line-stop.png") { Task { await update(.pause) } }
                    }
                }
                .disabled(busy)
            }
        }
    }

    private var playlist: some View {
        VStack(alignment: .leading, spacing: 10) {
            KakaRoomActionGroup {
                KakaSectionHeading("Playlist")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button {
                    Task { await update() }
                } label: {
                    Text("Refresh").font(.subheadline.weight(.semibold))
                        .foregroundStyle(KakaTheme.voiceAccent)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Refresh playlist")
                .disabled(busy)
            }
            let sources = KakaVoiceRoomMusic.Library.allCases
            KakaSectionPicker(titles: sources.map(\.title), selected: sources.firstIndex(of: library) ?? 0, compact: true) { index in
                guard sources.indices.contains(index), !busy else { return }
                removing = nil
                Task { await update(selecting: sources[index]) }
            }
            .disabled(busy)
            if settings != nil, tracks.isEmpty, !busy {
                Text("No tracks in this room yet.")
                    .font(.subheadline).foregroundStyle(KakaTheme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 14))
            }
            ForEach(tracks, id: \.key) { track in trackRow(track) }
            if let nextOffset {
                KakaRoomButton(title: "Show more") { Task { await update(offset: nextOffset) } }.disabled(busy)
            }
        }
    }

    private func trackRow(_ track: KakaVoiceRoomMusic.Track) -> some View {
        let active = settings?.current == track.id && settings?.type == track.type && settings?.enabled == true && settings?.playing == true
        return KakaRoomActionGroup {
            HStack(spacing: 10) {
                KakaNativeImage(asset: active ? "line-signal.png" : "line-voice.png")
                    .scaledToFit()
                    .frame(width: 22, height: 22)
                    .foregroundStyle(active ? KakaTheme.accent : KakaTheme.muted)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(track.name).font(.subheadline.weight(.semibold))
                    if active {
                        Text("Now playing").font(.caption).foregroundStyle(KakaTheme.voiceAccent)
                    } else if let duration = track.duration {
                        Text(String(format: "%lld:%02lld", duration / 60, duration % 60))
                            .font(.caption.monospacedDigit()).foregroundStyle(KakaTheme.muted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(textSize.isAccessibilitySize ? nil : 3)
                .accessibilityElement(children: .combine)
            }
            HStack(spacing: 4) {
                if canManage, settings?.enabled == true, !active {
                    KakaStageIconButton(title: "Play \(track.name)", artwork: "line-play.png", accent: KakaTheme.voiceAccent) {
                        Task { await update(.play(track)) }
                    }
                    .disabled(busy)
                }
                KakaStageIconButton(title: track.liked ? "Remove like from \(track.name)" : "Like \(track.name)",
                                    artwork: track.liked ? "line-check.png" : "line-follow.png",
                                    accent: track.liked ? KakaTheme.accent : nil) {
                    Task { await update(.liked(track, !track.liked)) }
                }
                .accessibilityAddTraits(track.liked ? .isSelected : [])
                .disabled(busy)
            }
            if library == .local, track.type == 3, !active {
                if removing == track.id {
                    KakaStudioButton(title: "Remove \(track.name) from imports") {
                        removing = nil
                        Task { await update(.remove(track)) }
                    }.disabled(busy)
                    KakaStudioButton(title: "Cancel") { removing = nil }
                } else {
                    KakaStageIconButton(title: "Remove import", artwork: "line-close.png") {
                        removing = track.id
                    }.disabled(busy)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .modifier(KakaVoiceControlSurface())
    }

    private func feedbackRow(_ message: String) -> some View {
        Text(message)
            .font(.footnote).foregroundStyle(KakaTheme.liveAccent)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            .accessibilityAddTraits(.updatesFrequently)
    }

    private func update(_ change: KakaVoiceRoomMusic.Change? = nil,
                        selecting: KakaVoiceRoomMusic.Library? = nil, offset: Int = 0) async {
        guard !busy, music.context.state(in: store) != nil else { return }
        busy = true
        feedback = ""
        defer { busy = false }
        do {
            if let change { try await music.apply(change, in: store) }
            let current = try await music.settings(in: store)
            var source = selecting ?? library
            if case .some(.upload(_)) = change { source = .local }
            let catalog = try await music.catalog(source, offset: offset, in: store)
            let role = try? await music.context.requirePermission(in: store)
            guard music.context.state(in: store) != nil else { return }
            canManage = role?.canManage == true
            settings = current
            library = source
            var seen = Set<String>()
            let previous: [KakaVoiceRoomMusic.Track] = offset == 0 ? [] : tracks
            tracks = (previous + catalog.tracks).filter { seen.insert($0.key).inserted }
            nextOffset = tracks.count > previous.count ? catalog.next : nil
        } catch {
            guard music.context.state(in: store) != nil else { return }
            store.expireIfNeeded(error)
            feedback = store.message(error)
        }
    }
}
