import SwiftUI
import UIKit

enum KakaVoiceRoomText {
    private static let restricted = [
        "casino", "cashapp", "whatsapp", "telegram", "underage", "nudity", "nude", "sexual", "escort",
        "minor", "hookup", "crypto", "betting", "gambling", "lottery", "withdraw", "porn", "onlyfans", "adult only",
    ]

    static func valid(_ text: String, limit: Int) -> Bool {
        guard (1...limit).contains(text.count), text == text.trimmingCharacters(in: .whitespacesAndNewlines) else { return false }
        let plain = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        let scalars = plain.unicodeScalars.filter { ![0x200B, 0x200C, 0x200D, 0xFEFF].contains($0.value) }
        let normalized = String(String.UnicodeScalarView(scalars))
        return !restricted.contains(where: normalized.contains)
    }
}

@MainActor
struct KakaVoiceCreation: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.verticalSizeClass) private var verticalSize
    @StateObject private var presenter = KakaStudioPresenter()

    let onOpen: (KakaNativeRoom) -> Void

    @State private var eligibility: Eligibility?
    @State private var layouts: [Layout] = []
    @State private var languages: [Language] = []
    @State private var roomTypes: [String] = []
    @State private var selectedType: String?
    @State private var backgrounds: [Background] = []
    @State private var ownedRoom: KakaNativeRoom?
    @State private var editingRoom = false
    @State private var selectedLayout: Int64?
    @State private var recharge: KakaRoomLevelTarget?
    @State private var selectedLanguage = ""
    @State private var selectedBackground: Int64?
    @State private var name = ""
    @State private var greeting = ""
    @State private var profileName = ""
    @State private var profileCover: URL?
    @State private var coverData: Data?
    @State private var uploadedCover: String?
    @State private var loading = false
    @State private var pickingCover = false
    @State private var creating = false
    @State private var verifying = false
    @State private var unconfirmedCreation: PendingCreation?
    @State private var error = ""

    private struct Eligibility {
        let allowed: Bool
        let exempt: Bool
        let level: Int64
        let minimumLevel: Int64

        func unlocks(_ layout: Layout) -> Bool { exempt || level >= layout.minimumLevel }
    }

    struct Layout: Identifiable {
        let id: Int64
        let name: String
        let seats: Int64
        let minimumLevel: Int64
        let image: URL?
    }

    private struct Language: Identifiable {
        let id: String
        let name: String
    }

    struct Background: Identifiable {
        let id: Int64
        let name: String
        let image: URL
    }

    private struct PendingCreation {
        let title: String
        let previousRoomID: String?
    }

    private enum CreationFailure: Error {
        case options, unconfirmed
    }

    private static let listKeys = ["rows", "records", "list", "data", "result", "items"]

    init(onOpen: @escaping (KakaNativeRoom) -> Void) {
        self.onOpen = onOpen
    }

    var body: some View {
        KakaRoomSheet(title: ownedRoom == nil ? "Create a voice room" : "My voice room", locked: creating || verifying) {
            if let ownedRoom {
                Button { onOpen(ownedRoom) } label: {
                    HStack(spacing: 12) {
                        KakaNativeImage(asset: "line-voice.png")
                            .scaledToFit()
                            .frame(width: 26, height: 26)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Open my room").font(.subheadline.weight(.semibold))
                            Text(ownedRoom.title).font(.caption).foregroundStyle(KakaTheme.muted)
                        }
                        Spacer(minLength: 4)
                        KakaNativeImage(asset: "line-next.png")
                            .scaledToFit()
                            .frame(width: 16, height: 16)
                            .accessibilityHidden(true)
                    }
                    .padding(12)
                    .frame(minHeight: 44)
                    .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .disabled(creating || verifying)
                if unconfirmedCreation == nil {
                    KakaRoomButton(title: editingRoom ? "Cancel editing" : "Edit room", asset: "line-sliders.png") {
                        editingRoom.toggle()
                        error = ""
                        name = ownedRoom.title
                        greeting = ownedRoom.description
                        selectedLanguage = ownedRoom.voiceLanguage
                        selectedType = roomTypes.first { $0 == ownedRoom.format }
                        profileCover = ownedRoom.cover
                        uploadedCover = nil
                        coverData = nil
                    }
                    .disabled(creating || verifying || pickingCover)
                }
            }

            if let eligibility {
                if editingRoom {
                    form(eligibility)
                } else if ownedRoom != nil {
                    EmptyView()
                } else if !eligibility.allowed {
                    Text(eligibility.minimumLevel > 0 ? "Hosting unlocks at level \(eligibility.minimumLevel)." : "Room hosting is unavailable for this account.")
                        .font(.subheadline)
                        .foregroundStyle(KakaTheme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                    if eligibility.minimumLevel > eligibility.level {
                        KakaRoomButton(title: "View diamond pack") {
                            recharge = KakaRoomLevelTarget(level: eligibility.minimumLevel)
                        }
                    }
                } else {
                    form(eligibility)
                }
            } else if error.isEmpty {
                KakaRhythmProgress(title: "Loading room options")
            } else {
                KakaRoomButton(title: "Reload room options") { Task { await load() } }
                    .disabled(loading)
            }

            if !error.isEmpty {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(KakaTheme.liveAccent)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            if !pinsAction, showsSubmit {
                submitAction
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if pinsAction, showsSubmit {
                submitAction
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .frame(maxWidth: 640)
                    .frame(maxWidth: .infinity)
                    .background(KakaTheme.base)
                    .foregroundStyle(KakaTheme.ink)
            }
        }
        .background(KakaStudioPresenterAnchor(presenter: presenter).allowsHitTesting(false).accessibilityHidden(true))
        .interactiveDismissDisabled(creating || verifying)
        .fullScreenCover(item: $recharge) { target in
            KakaRoomLevelCheckout(target: target) { await load() }
        }
        .task { await load() }
        .onChange(of: name) { if $0.count > 20 { name = String($0.prefix(20)) } }
        .onChange(of: greeting) { if $0.count > 60 { greeting = String($0.prefix(60)) } }
    }

    private var showsSubmit: Bool {
        unconfirmedCreation != nil || editingRoom || (ownedRoom == nil && eligibility?.allowed == true)
    }

    private var pinsAction: Bool { !textSize.isAccessibilitySize && verticalSize != .compact }

    private func form(_ eligibility: Eligibility) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            coverField
            roomField("Room name", prompt: "Name your room", text: $name, limit: 20)
            roomField("Welcome message", prompt: "Say hello to guests", text: $greeting, limit: 60)
            if !languages.isEmpty { languageChoices }
            if !roomTypes.isEmpty {
                heading("Room type")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(roomTypes, id: \.self) { type in
                            KakaRoomButton(title: type, selected: selectedType == type) {
                                selectedType = selectedType == type ? nil : type
                            }
                            .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                }
            }
            if !editingRoom {
                layoutChoices(eligibility)
                if !backgrounds.isEmpty { backgroundChoices }
            }
        }
        .disabled(creating || verifying)
    }

    private func roomField(_ title: String, prompt: String, text: Binding<String>, limit: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            fieldHeading(title, count: text.wrappedValue.count, limit: limit)
            TextField(prompt, text: text)
                .accessibilityLabel(title)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(minHeight: 46)
                .background(KakaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(KakaTheme.line).allowsHitTesting(false))
        }
    }

    private var submitAction: some View {
        let checking = unconfirmedCreation != nil
        let enabled = checking ? !creating && !verifying : canSubmit
        let actionTitle = editingRoom ? (creating ? "Saving…" : "Save changes") : (creating ? "Creating…" : "Create room")
        return Button {
            Task {
                if checking { await verifyCreation() }
                else { await submit() }
            }
        } label: {
            HStack(spacing: 9) {
                KakaNativeImage(asset: checking ? "line-search.png" : "line-voice.png")
                    .scaledToFit()
                    .frame(width: 22, height: 22)
                    .opacity(creating || verifying ? 0.6 : 1)
                    .accessibilityHidden(true)
                Text(checking ? (verifying ? "Checking…" : "Check my room") : actionTitle)
                    .font(.headline)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(enabled ? KakaTheme.base : KakaTheme.muted)
            .modifier(KakaControlSurface(fill: enabled ? KakaTheme.accent : KakaTheme.control))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private var coverField: some View {
        VStack(alignment: .leading, spacing: 8) {
            heading("Room cover")
            HStack(spacing: 12) {
                Group {
                    if let coverData, let image = UIImage(data: coverData) {
                        Image(uiImage: image).resizable()
                    } else if let profileCover {
                        KakaNativeImage(asset: "line-profile.png", remote: profileCover)
                    } else {
                        KakaTheme.surface.overlay {
                            KakaNativeImage(asset: "line-voice.png").scaledToFit()
                                .frame(width: 28, height: 28)
                                .foregroundStyle(KakaTheme.muted)
                        }
                    }
                }
                .scaledToFill()
                .frame(width: textSize.isAccessibilitySize ? 54 : 78, height: textSize.isAccessibilitySize ? 54 : 78)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    KakaRoomButton(title: pickingCover ? "Opening photos…" : "Choose cover", asset: "line-photo.png") {
                        Task { await chooseCover() }
                    }
                    .disabled(pickingCover)
                    if coverData != nil {
                        KakaRoomButton(title: "Remove cover", asset: "line-trash.png") {
                            coverData = nil
                            uploadedCover = nil
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var languageChoices: some View {
        VStack(alignment: .leading, spacing: 8) {
            heading("Language")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(languages) { language in
                        KakaRoomButton(title: language.name, selected: selectedLanguage == language.id) {
                            selectedLanguage = language.id
                        }
                        .fixedSize(horizontal: true, vertical: false)
                    }
                }
            }
        }
    }

    private func layoutChoices(_ eligibility: Eligibility) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            heading("Seat layout")
            if layouts.isEmpty {
                Text("No voice layouts are available.").font(.subheadline).foregroundStyle(KakaTheme.muted)
            } else {
                let showsPreview = layouts.contains { $0.image != nil }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 8) {
                        ForEach(layouts) { layout in
                            let available = eligibility.unlocks(layout)
                            let detail: String? = available
                                ? (layout.seats > 0 ? "\(layout.seats) seats" : nil)
                                : "Unlocks at level \(layout.minimumLevel)"
                            option(name: layout.name, detail: detail, image: layout.image,
                                   showsPreview: showsPreview, selected: selectedLayout == layout.id) {
                                if available { selectedLayout = layout.id }
                                else { recharge = KakaRoomLevelTarget(level: layout.minimumLevel) }
                            }
                            .accessibilityHint(available ? "Select layout" : "View the recommended diamond pack")
                        }
                    }
                }
            }
        }
    }

    private var backgroundChoices: some View {
        VStack(alignment: .leading, spacing: 8) {
            heading("Background")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 8) {
                    option(name: "Default", detail: nil, image: nil, selected: selectedBackground == nil) {
                        selectedBackground = nil
                    }
                    ForEach(backgrounds) { background in
                        option(name: background.name, detail: nil, image: background.image, selected: selectedBackground == background.id) {
                            selectedBackground = background.id
                        }
                    }
                }
            }
        }
    }

    private func option(name: String, detail: String?, image: URL?, showsPreview: Bool = true,
                        selected: Bool, choose: @escaping () -> Void) -> some View {
        let width: CGFloat = textSize.isAccessibilitySize ? 178 : 128
        let shape = RoundedRectangle(cornerRadius: 14)
        return Button(action: choose) {
            VStack(alignment: .leading, spacing: 7) {
                if showsPreview {
                    Group {
                        if let image {
                            KakaNativeImage(asset: "line-voice.png", remote: image).scaledToFill()
                        } else {
                            KakaTheme.base
                        }
                    }
                    .frame(width: width, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .accessibilityHidden(true)
                }
                HStack(spacing: 6) {
                    Text(name).font(.subheadline.weight(.semibold))
                    if selected {
                        KakaNativeImage(asset: "line-check.png")
                            .scaledToFit()
                            .frame(width: 16, height: 16)
                            .foregroundStyle(KakaTheme.accent)
                            .accessibilityHidden(true)
                    }
                }
                if let detail { Text(detail).font(.caption).foregroundStyle(KakaTheme.muted) }
            }
            .multilineTextAlignment(.leading)
            .frame(width: width, alignment: .leading)
            .frame(minHeight: 44)
            .padding(8)
            .background(KakaTheme.surface, in: shape)
            .overlay(shape.strokeBorder(selected ? KakaTheme.voiceAccent : .clear).allowsHitTesting(false))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func heading(_ title: String) -> some View {
        Text(title).font(.subheadline.weight(.semibold)).accessibilityAddTraits(.isHeader)
    }

    private func fieldHeading(_ title: String, count: Int, limit: Int) -> some View {
        HStack {
            heading(title)
            Spacer(minLength: 6)
            Text("\(count)/\(limit)").font(.caption.monospacedDigit()).foregroundStyle(KakaTheme.muted)
        }
    }

    private var canSubmit: Bool {
        guard !pickingCover, !creating, !verifying, unconfirmedCreation == nil,
              languages.contains(where: { $0.id == selectedLanguage }),
              !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !greeting.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        if editingRoom { return ownedRoom != nil }
        guard ownedRoom == nil, let eligibility, eligibility.allowed, let selectedLayout else { return false }
        return layouts.contains { $0.id == selectedLayout && eligibility.unlocks($0) }
    }

    private func load() async {
        guard !loading, let token = store.session?.token else { return }
        loading = true
        error = ""
        defer { loading = false }
        do {
            async let base = try? KakaAccountStore.shared.call(.partyRoomGetPartyBaseConfig(), session: token)
            async let conditions = KakaServiceBridge.perform(operation: "voice.creation.eligibility", input: [:], session: token)
            async let templates = KakaServiceBridge.perform(operation: "voice.creation.layouts", input: ["type": 1], session: token)
            async let typeOptions = try? KakaServiceBridge.perform(operation: "voice.creation.types", input: [:], session: token)
            async let languageOptions = KakaServiceBridge.perform(operation: "voice.creation.languages", input: [:], session: token)
            async let scenery = KakaServiceBridge.perform(operation: "voice.creation.backgrounds", input: [:], session: token)
            async let profile = KakaServiceBridge.perform(operation: "profile.read", input: [:], session: token)
            async let currentRoom = try? fetchOwnedRoom(session: token)
            let options = try await (conditions, templates, languageOptions, scenery, profile)
            let previous = await currentRoom
            let types = await typeOptions
            let account = try await KakaAccountStore.shared.remoteUserID(session: token)
            guard !Task.isCancelled, store.session?.token == token else { return }
            let baseFields = (await base).flatMap { try? KakaRemoteClient.object($0) } ?? [:]
            let condition = try KakaRemoteClient.object(options.0)
            let person = try KakaRemoteClient.object(options.4)
            if let reportedAccount = KakaRoomFields.id(person, keys: ["userId"]), reportedAccount != account {
                throw CreationFailure.options
            }
            let exempt = KakaRoomFields.flag(condition["isWithlist"])
            guard condition["canCreateRoom"] != nil || condition["isWithlist"] != nil else { throw CreationFailure.options }
            let entry = Eligibility(allowed: exempt || KakaRoomFields.flag(condition["canCreateRoom"]), exempt: exempt,
                                    level: Self.number(person, "userLevel", "level", "realUserLevel"),
                                    minimumLevel: KakaRemoteClient.userID(condition["createRoomLevel"]) ?? Self.number(baseFields, "createRoomLevel"))
            let allowedLayouts = Self.layouts(try Self.rows(options.1))
            let languageRows = try Self.rows(options.2)
            let backgroundRows = try Self.rows(options.3)
            let availableLanguages = Self.languages(languageRows)
            guard !availableLanguages.isEmpty else { throw CreationFailure.options }
            eligibility = entry
            layouts = allowedLayouts
            languages = availableLanguages
            if !languages.contains(where: { $0.id == selectedLanguage }) {
                selectedLanguage = languages.first?.id ?? ""
            }
            var seen = Set<String>()
            let rawTypes = types.flatMap { try? Self.rows($0) } ?? []
            roomTypes = rawTypes.filter { KakaRemoteClient.userID($0["status"]) != 0 }
                .map { KakaRoomFields.text($0, "code") }
                .filter { !$0.isEmpty && seen.insert($0).inserted }
            if let selectedType, !roomTypes.contains(selectedType) { self.selectedType = nil }
            backgrounds = Self.backgrounds(backgroundRows)
            ownedRoom = previous
            if !allowedLayouts.contains(where: { $0.id == selectedLayout && entry.unlocks($0) }) {
                selectedLayout = allowedLayouts.first(where: entry.unlocks)?.id
            }
            profileCover = KakaRoomFields.url(KakaRoomFields.text(person, "icon", "avatar"))
            profileName = KakaRoomFields.text(person, "nickname", "nickName")
            if name.isEmpty, !profileName.isEmpty { name = String("\(profileName)’s Room".prefix(20)) }
        } catch {
            guard !Task.isCancelled, store.session?.token == token else { return }
            store.expireIfNeeded(error)
            self.error = error is CreationFailure ? "The service did not return room creation options." : store.message(error)
        }
    }

    private func chooseCover() async {
        guard let controller = presenter.controller, let token = store.session?.token, !pickingCover else { return }
        pickingCover = true
        error = ""
        defer { pickingCover = false }
        do {
            if let data = try await KakaAvatarUpload.shared.pickRoomCover(from: controller), store.session?.token == token {
                uploadedCover = nil
                coverData = data
            }
        } catch {
            if store.session?.token == token { self.error = store.message(error) }
        }
    }

    private func submit() async {
        guard canSubmit, let token = store.session?.token else { return }
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let welcome = greeting.trimmingCharacters(in: .whitespacesAndNewlines)
        guard KakaVoiceRoomText.valid(title, limit: 20), KakaVoiceRoomText.valid(welcome, limit: 60) else {
            error = "Choose a room name and welcome message suitable for a public room."
            return
        }
        creating = true
        error = ""
        let previousRoomID = ownedRoom?.id
        var sentCreationRequest = false
        defer { creating = false }
        do {
            let account = try await KakaAccountStore.shared.remoteUserID(session: token)
            if let coverData, uploadedCover == nil {
                uploadedCover = try await KakaAvatarUpload.shared.uploadRoomCover(coverData, session: token)
            }
            let cover = uploadedCover ?? profileCover?.absoluteString ?? ""
            guard !Task.isCancelled, store.session?.token == token else { return }
            if editingRoom, let ownedRoom {
                guard let latest = try await fetchOwnedRoom(session: token), latest.id == ownedRoom.id,
                      latest.host?.id == account, store.session?.token == token else { throw CreationFailure.options }
                var update: [String: Any] = ["roomId": latest.serverID, "roomName": title,
                                             "greetingMessage": welcome, "roomLanguage": selectedLanguage]
                if let uploadedCover { update["roomAvatar"] = uploadedCover }
                if let selectedType { update["roomType"] = selectedType }
                guard try await store.request("voice.creation.update", update) as? Bool == true else {
                    throw KakaAccountStore.Failure.rejected
                }
                guard let refreshed = try await fetchOwnedRoom(session: token), refreshed.id == ownedRoom.id,
                      store.session?.token == token else { throw CreationFailure.options }
                self.ownedRoom = refreshed
                store.remember([refreshed])
                editingRoom = false
                store.notify(uploadedCover == nil ? "Room updated." : "Room updated. Cover submitted for review.")
                return
            }
            guard !editingRoom, let selectedLayout else { return }
            var fields: [String: Any] = ["roomName": title, "greetingMessage": welcome, "roomAvatar": cover,
                                         "roomLanguage": selectedLanguage, "roomTempId": selectedLayout]
            if let selectedType { fields["roomType"] = selectedType }
            if let selectedBackground { fields["bgImgId"] = selectedBackground }
            sentCreationRequest = true
            let result = try await store.request("voice.creation.submit", fields) as? [String: Any] ?? [:]
            guard store.session?.token == token else { return }
            guard let id = KakaRoomFields.id(result, keys: ["id"]) else { throw CreationFailure.unconfirmed }
            var details = fields.merging(result.filter { !($0.value is NSNull) }) { _, remote in remote }
            details["id"] = id
            details["ownerId"] = account
            if !profileName.isEmpty { details["ownerName"] = profileName }
            guard let room = KakaNativeRoom.parse(details, kind: .voice) else { throw CreationFailure.unconfirmed }
            onOpen(room)
        } catch {
            guard store.session?.token == token else { return }
            let accountFailure = error as? KakaAccountStore.Failure
            if sentCreationRequest && (accountFailure == .network || accountFailure == .unavailable || error is CreationFailure) {
                unconfirmedCreation = PendingCreation(title: title, previousRoomID: previousRoomID)
                errorForUnconfirmedCreation()
                await verifyCreation()
            } else {
                self.error = store.message(error)
            }
        }
    }

    private func verifyCreation() async {
        guard !verifying, let unconfirmedCreation, let token = store.session?.token else { return }
        verifying = true
        defer { verifying = false }
        do {
            let candidate = try await fetchOwnedRoom(session: token)
            guard store.session?.token == token else { return }
            if let candidate, candidate.id != unconfirmedCreation.previousRoomID, candidate.title == unconfirmedCreation.title {
                onOpen(candidate)
            } else {
                ownedRoom = candidate
                errorForUnconfirmedCreation()
            }
        } catch {
            if store.session?.token == token { errorForUnconfirmedCreation() }
        }
    }

    private func errorForUnconfirmedCreation() {
        error = "The service has not confirmed creation. Check My Room before trying again."
    }

    private func fetchOwnedRoom(session: UUID) async throws -> KakaNativeRoom? {
        guard store.session?.token == session else { throw KakaAccountStore.Failure.sessionChanged }
        return try await KakaVoiceDirectoryData.ownedRoom(using: store)
    }

    private static func rows(_ data: Data) throws -> [[String: Any]] {
        KakaRoomFields.rows(try JSONSerialization.jsonObject(with: data), keys: listKeys)
    }

    private static func number(_ fields: [String: Any], _ keys: String...) -> Int64 {
        keys.lazy.compactMap { KakaRemoteClient.userID(fields[$0]) }.first ?? 0
    }

    static func layouts(_ rows: [[String: Any]]) -> [Layout] {
        var seen = Set<Int64>()
        return rows.compactMap(layout).filter { seen.insert($0.id).inserted }
    }

    private static func layout(_ fields: [String: Any]) -> Layout? {
        guard let id = KakaRoomFields.id(fields, keys: ["roomTempId"]), number(fields, "videoMicNum") <= 0,
              number(fields, "videoNum") <= 0, number(fields, "roomTempType") != 2 else { return nil }
        let seats = max(number(fields, "audioMicNum"), number(fields, "voiceNum"), number(fields, "totalSeatNum"))
        let name = KakaRoomFields.text(fields, "tempName")
        return Layout(id: id, name: name.isEmpty ? (seats > 0 ? "\(seats) seats" : "Voice layout") : name,
                      seats: seats, minimumLevel: number(fields, "createRoomLevel"),
                      image: KakaRoomFields.url(KakaRoomFields.text(fields, "imgUrl")))
    }

    private static func languages(_ rows: [[String: Any]]) -> [Language] {
        var seen = Set<String>()
        return rows.compactMap { fields in
            let code = KakaRoomFields.text(fields, "languageCode")
            guard !code.isEmpty, code.utf8.count <= 64, seen.insert(code).inserted else { return nil }
            return Language(id: code, name: KakaRoomFields.text(fields, "languageName", "languageCode"))
        }
    }

    static func backgrounds(_ rows: [[String: Any]]) -> [Background] {
        var seen = Set<Int64>()
        return rows.compactMap { fields in
            guard let id = KakaRoomFields.id(fields, keys: ["id"]), seen.insert(id).inserted,
                  let image = KakaRoomFields.url(KakaRoomFields.text(fields, "bigImgUrl", "imgUrl")) else { return nil }
            let name = KakaRoomFields.text(fields, "bgImgName")
            return Background(id: id, name: name.isEmpty ? "Background \(id)" : name, image: image)
        }
    }
}

struct KakaRoomLevelTarget: Identifiable {
    let level: Int64
    var id: Int64 { level }
}

@MainActor
struct KakaRoomLevelCheckout: View {
    @EnvironmentObject private var store: KakaNativeStore
    let target: KakaRoomLevelTarget
    let refresh: () async -> Void
    @State private var offer: KakaCommerce.RoomOffer?
    @State private var working = false
    @State private var order: String?
    @State private var message = ""
    @State private var credited = false

    var body: some View {
        KakaRoomSheet(title: "Level \(target.level)", locked: working, art: .gift) {
            if let offer {
                Text("\(offer.diamonds) diamonds").font(.title2.bold())
                Text("Your room options depend on your level after the purchase.")
                    .font(.subheadline).foregroundStyle(KakaTheme.muted)
                KakaStudioButton(title: "Buy for \(offer.price)", emphasis: true) {
                    Task { await buy(offer) }
                }
                .disabled(working || order != nil)
            } else if !working && order == nil && !credited {
                KakaStudioButton(title: "Refresh offer") { Task { await load() } }
            }
            if working { KakaRhythmProgress(title: "Checking offer…") }
            if !message.isEmpty {
                Text(message).font(.subheadline).accessibilityAddTraits(.updatesFrequently)
            }
        }
        .modifier(VavaSheetPresentation(height: 352))
        .interactiveDismissDisabled(working)
        .task(id: store.session?.token) { await load() }
        .task(id: order) { await track() }
    }

    private func load() async {
        guard !working, order == nil, let session = store.session?.token else { return }
        working = true
        defer { working = false }
        offer = nil
        message = ""
        do {
            let result = try await KakaCommerce.shared.roomOffer(level: target.level, session: session)
            guard !Task.isCancelled, store.session?.token == session else { return }
            offer = result
        } catch {
            store.expireIfNeeded(error)
            message = "No App Store offer is available right now."
        }
    }

    private func buy(_ selected: KakaCommerce.RoomOffer) async {
        guard !working, order == nil, !credited, let session = store.session?.token else { return }
        working = true
        defer { working = false }
        do {
            let number = try await KakaCommerce.shared.purchase(selected, session: session)
            guard store.session?.token == session else { return }
            offer = nil
            message = "Waiting for the App Store…"
            order = number
        } catch {
            store.expireIfNeeded(error)
            offer = nil
            message = store.message(error)
        }
    }

    private func track() async {
        guard let number = order, let session = store.session?.token else { return }
        do {
            while !Task.isCancelled, order == number, store.session?.token == session {
                try await Task.sleep(nanoseconds: 1_500_000_000)
                guard store.session?.token == session else { return }
                switch try KakaCommerce.shared.checkout(number, session: session) {
                case .waiting: continue
                case .pending:
                    message = "Waiting for approval or verification. You can close this screen."
                    continue
                case .cancelled: message = "Purchase cancelled."
                case .failed: message = "Purchase failed."
                case .approved:
                    credited = true
                    message = "Diamonds credited. Checking your room options…"
                    await refresh()
                    message = "Diamonds credited. Return to your room options to check your level."
                }
                order = nil
                return
            }
        } catch is CancellationError { return }
        catch { message = "Check your wallet for the latest purchase status." }
    }
}
