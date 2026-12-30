import AuthenticationServices
import CryptoKit
import SwiftUI

enum VavaEnglish {
    static let locale = Locale(identifier: "en_US")

    static func containsHan(_ text: String) -> Bool {
        text.utf8.contains(where: { $0 >= 128 }) && text.range(of: #"\p{Han}"#, options: .regularExpression) != nil
    }

    static func language(code: String, name: String) -> String {
        if !name.isEmpty && name.utf8.count <= 128 && !containsHan(name) { return name }
        let base = code.split { $0 == "-" || $0 == "_" }.first.map(String.init) ?? code
        guard !base.isEmpty, !containsHan(code) else { return "Other" }
        return locale.localizedString(forLanguageCode: base.lowercased()) ?? code
    }

    static func label(_ value: String, otherwise: String) -> String {
        value.isEmpty || containsHan(value) ? otherwise : value
    }

    static func gift(_ name: String, id: Int64) -> String {
        containsHan(name) ? "Gift #\(id)" : name
    }
}

struct KakaNativeApp: View {
    @ObservedObject var store: KakaNativeStore

    var body: some View {
        ZStack {
            VavaBackdrop()
            KakaNativePane {
                if store.restoring || store.startupError != nil {
                    KakaStartupView(error: store.restoring ? nil : store.startupError) {
                        Task { await store.restore() }
                    }
                } else if store.pendingAdultConfirmation != nil {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Vava is for adults").font(.title.bold())
                            Text("You must be 18 or older to use Vava. If you’re younger, sign out.")
                            if let error = store.error { Text(error).foregroundStyle(KakaTheme.liveAccent) }
                            KakaStudioButton(title: "I’m 18 or older", emphasis: true) {
                                Task { await store.resolveAdultConfirmation(accepted: true) }
                            }
                            KakaStudioButton(title: "Sign out") {
                                Task { await store.resolveAdultConfirmation(accepted: false) }
                            }
                            if store.busy { KakaRhythmProgress(title: "Please wait…") }
                        }
                        .disabled(store.busy)
                        .foregroundStyle(KakaTheme.ink)
                        .frame(maxWidth: 480, alignment: .leading)
                        .padding(24)
                    }
                } else if let session = store.session {
                    KakaWorkspaceView()
                        .id(session.token)
                } else {
                    KakaEntryView()
                }
            }
        }
        .environmentObject(store)
        .tint(KakaTheme.accent)
        .preferredColorScheme(.light)
        .task {
            if store.restoring { await store.restore() }
        }
    }
}

struct KakaNativePane<Content: View>: View {
    @Environment(\.layoutDirection) private var layoutDirection
    @ViewBuilder let content: () -> Content

    var body: some View {
        if #available(iOS 27.1, *) {
            GeometryReader { geometry in
                content()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(paneInsets(for: geometry))
            }
        } else {
            content()
        }
    }

    @available(iOS 27.1, *)
    private func paneInsets(for geometry: GeometryProxy) -> EdgeInsets {
        let container = CGRect(origin: .zero, size: geometry.size)
        var pane = container
        for region in geometry.reservedRegions(kind: .division, layoutDirectionBehavior: .fixed) where region.isActive {
            let cut = pane.intersection(region.frame)
            guard !cut.isNull, !cut.isEmpty else { continue }
            if cut.width >= pane.width * 0.6 && cut.width >= cut.height {
                let above = cut.minY - pane.minY
                let below = pane.maxY - cut.maxY
                if above >= below {
                    pane.size.height = above
                } else {
                    pane.origin.y = cut.maxY
                    pane.size.height = below
                }
            } else if cut.height >= pane.height * 0.6 {
                let left = cut.minX - pane.minX
                let right = pane.maxX - cut.maxX
                if left >= right {
                    pane.size.width = left
                } else {
                    pane.origin.x = cut.maxX
                    pane.size.width = right
                }
            }
        }
        for region in geometry.reservedRegions(kind: .occlusion, layoutDirectionBehavior: .fixed) where region.isActive {
            let cut = pane.intersection(region.frame)
            guard !cut.isNull, !cut.isEmpty, cut.width >= pane.width * 0.6 else { continue }
            if cut.minY <= pane.minY {
                pane.size.height = pane.maxY - cut.maxY
                pane.origin.y = cut.maxY
            } else if cut.maxY >= pane.maxY {
                pane.size.height = cut.minY - pane.minY
            }
        }
        guard pane.width > 0, pane.height > 0 else { return .init() }
        let left = pane.minX
        let right = container.maxX - pane.maxX
        return EdgeInsets(
            top: pane.minY, leading: layoutDirection == .rightToLeft ? right : left,
            bottom: container.maxY - pane.maxY, trailing: layoutDirection == .rightToLeft ? left : right
        )
    }
}

private struct KakaWorkspaceView: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var notifications = KakaPushNotifications.shared
    @Environment(\.dynamicTypeSize) private var textSize
    @Namespace private var dockSelection
    @State private var visited: Set<KakaNativeTab> = [.live, .voice]
    @State private var minimizedLiveRoom: KakaNativeRoom?
    @State private var publicGiftChat = KakaRoomChat { _, _ in nil }
    @State private var publicGift: KakaRoomChat.PublicGift?
    @State private var pushedChat: KakaRoomChat.InboxRecipient?

    private struct NotificationRouteTask: Equatable {
        let tap: String?
        let canNavigate: Bool
    }

    private let tabs = KakaNativeTab.allCases
    private struct DockLayout {
        let compact: Bool
        var height: CGFloat { compact ? 46 : 56 }

        init(availableHeight: CGFloat) {
            compact = availableHeight < 440
        }
    }

    private var routedLiveRoom: KakaNativeRoom? {
        guard case .room(let room)? = store.route, room.kind == .live else { return nil }
        return room
    }

    private var presentedLiveRoom: KakaNativeRoom? {
        if case .room? = store.route { return routedLiveRoom }
        return minimizedLiveRoom
    }

    var body: some View {
        GeometryReader { viewport in
            ZStack(alignment: .bottomTrailing) {
                VStack(spacing: 0) {
                    ZStack {
                        ForEach(tabs, id: \.self) { tab in
                            if visited.contains(tab) || tab == store.tab {
                                tabContent(tab)
                                    .opacity(tab == store.tab ? 1 : 0)
                                    .zIndex(tab == store.tab ? 1 : 0)
                                    .allowsHitTesting(tab == store.tab)
                                    .accessibilityElement(children: tab == store.tab ? .contain : .ignore)
                                    .accessibilityHidden(tab != store.tab || store.route != nil || store.studioOpen)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    dock(DockLayout(availableHeight: viewport.size.height), width: viewport.size.width)
                }
                .allowsHitTesting(store.route == nil)
                .accessibilityHidden(store.route != nil)

                if let route = store.route, routedLiveRoom == nil {
                    ZStack {
                        KakaTheme.base.ignoresSafeArea()
                        detailContent(route)
                    }
                    .accessibilityAction(.escape) { store.back() }
                }

                if let room = presentedLiveRoom {
                    livePlayer(room, viewport: viewport.size)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityHidden(store.studioOpen)
            .allowsHitTesting(!store.studioOpen)
            .overlay {
                if store.studioVisited {
                    VStack(spacing: 0) {
                        HStack(spacing: 12) {
                            if viewport.size.width >= 324 && !textSize.isAccessibilitySize {
                                KakaGlyph("write", size: 23)
                                    .foregroundStyle(KakaTheme.accent)
                            }
                            Text("Verse studio")
                                .font(.system(.title2, design: .rounded).bold())
                                .foregroundStyle(KakaTheme.ink)
                                .accessibilityAddTraits(.isHeader)
                            Spacer(minLength: 0)
                            KakaStageIconButton(title: "Minimize studio", artwork: "line-minimize.png", floating: true) {
                                store.studioOpen = false
                            }
                        }
                        .frame(maxWidth: 560)
                        .padding(.horizontal, 18)
                        .padding(.top, 4)
                        KakaNativeNotebookView()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(VavaBackdrop())
                    .accessibilityAction(.escape) { store.studioOpen = false }
                    .offset(y: store.studioOpen || reduceMotion ? 0 : viewport.size.height + 180)
                    .opacity(store.studioOpen ? 1 : 0)
                    .allowsHitTesting(store.studioOpen)
                    .accessibilityHidden(!store.studioOpen)
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom))
                }
            }
            .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.9), value: store.studioOpen)
        }
        .onAppear {
            visited.insert(store.tab)
        }
        .onChange(of: store.tab) { tab in
            visited.insert(tab)
            publicGift = nil
        }
        .onChange(of: store.route) { route in
            publicGift = nil
            if case .room? = route { minimizedLiveRoom = nil }
        }
        .overlay(alignment: .top) {
            if let notice = store.notice {
                Text(notice)
                    .font(.callout)
                    .foregroundColor(KakaTheme.ink)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .kakaGlass(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .allowsHitTesting(false)
                    .accessibilityAddTraits(.updatesFrequently)
            } else if let gift = publicGift, !store.studioOpen, showsPublicGifts {
                HStack(spacing: 8) {
                    if let artwork = gift.artwork {
                        KakaRelayImage(url: artwork) { phase in
                            if let image = phase.image { image.resizable().scaledToFit() }
                        }
                        .frame(width: 28, height: 28)
                        .accessibilityHidden(true)
                    }
                    Text(verbatim: gift.label).font(.callout.weight(.semibold))
                }
                .foregroundStyle(KakaTheme.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .kakaGlass(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .allowsHitTesting(false)
                .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .task(id: scenePhase == .active) {
            if scenePhase == .active, let token = store.session?.token { await notifications.activate(token) }
        }
        .task(id: NotificationRouteTask(tap: notifications.pendingTap?.id, canNavigate: canOpenPushDestination)) {
            if canOpenPushDestination, let tap = notifications.pendingTap { await openNotification(tap) }
        }
        .fullScreenCover(item: $pushedChat) { recipient in KakaDirectChatSheet(recipient: recipient) }
        .task(id: scenePhase == .background) {
            guard scenePhase != .background, let token = store.session?.token else { return }
            await publicGiftChat.watchPublicGifts(session: token) { gift in
                guard store.session?.token == token, showsPublicGifts else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { publicGift = gift }
            }
        }
        .task(id: publicGift?.id) {
            guard let id = publicGift?.id else { return }
            do { try await Task.sleep(nanoseconds: 3_600_000_000) } catch { return }
            if publicGift?.id == id {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { publicGift = nil }
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background { publicGift = nil }
        }
    }

    private var showsPublicGifts: Bool {
        guard scenePhase == .active, !store.hasOpenSheet else { return false }
        if case .room? = store.route { return false }
        return store.route == nil && (store.tab == .live || store.tab == .voice)
    }

    private var canOpenPushDestination: Bool {
        scenePhase == .active && !store.hasOpenSheet && pushedChat == nil
    }

    private func openNotification(_ tap: KakaPushNotifications.Tap) async {
        guard let session = store.session?.token else { return }
        defer { if !Task.isCancelled { notifications.consume(tap) } }
        guard Date().timeIntervalSince(tap.receivedAt) <= 300,
              tap.appID == nil || tap.appID == store.session?.service.appId else { return }
        do {
            let user = try await KakaAccountStore.shared.remoteUserID(session: session)
            guard tap.recipient == nil || tap.recipient == user, pushRouteIsCurrent(tap, session: session) else { return }
            switch tap.destination {
            case .message(let account):
                let recipient = try await KakaRoomChat.inboxRecipient(for: account, session: session)
                guard pushRouteIsCurrent(tap, session: session) else { return }
                if store.route == nil { store.select(.messages) }
                pushedChat = recipient
            case .room(let id, let voice):
                let room = try await store.resolveRoom(id: id, voice: voice)
                guard pushRouteIsCurrent(tap, session: session) else { return }
                guard let room, !store.isHidden(room.id) else {
                    store.notify("This room is unavailable.")
                    return
                }
                if !room.awaitingVoiceDetails { store.remember([room]) }
                store.select(voice ? .voice : .live)
                store.open(.room(room))
            case .host(let id):
                let data = try await store.request("getHost", ["userId": id])
                guard pushRouteIsCurrent(tap, session: session) else { return }
                guard let fields = data as? [String: Any], let host = KakaNativeHost.parse(fields), host.id == id else {
                    store.notify("This profile is unavailable.")
                    return
                }
                store.open(.host(host))
            }
        } catch {
            guard pushRouteIsCurrent(tap, session: session) else { return }
            store.expireIfNeeded(error)
            if store.session?.token == session { store.notify(store.message(error)) }
        }
    }

    private func pushRouteIsCurrent(_ tap: KakaPushNotifications.Tap, session: UUID) -> Bool {
        !Task.isCancelled && store.session?.token == session && notifications.owns(tap, session: session) && canOpenPushDestination
    }

    private func livePlayer(_ room: KakaNativeRoom, viewport: CGSize) -> some View {
        let minimized = routedLiveRoom == nil
        let horizontalInset: CGFloat = 12
        let dockSpace = DockLayout(availableHeight: viewport.height).height
        let bottomInset = (store.route == nil ? dockSpace : 0) + 8
        let miniWidth = min(210, max(164, viewport.width * 0.38), max(0, viewport.width - 2 * horizontalInset))
        let miniHeight = min(136, max(104, miniWidth * 0.66), max(0, viewport.height - bottomInset - 8))
        return KakaNativeRoomView(room: room, isMinimized: minimized, onMinimize: {
            guard routedLiveRoom?.id == room.id else { return }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.24)) {
                minimizedLiveRoom = room
                store.back()
            }
        }, onRestore: {
            guard minimizedLiveRoom?.id == room.id else { return }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.24)) {
                store.open(.room(room))
                minimizedLiveRoom = nil
            }
        }, onClose: {
            closeLivePlayer(room)
        })
        .id(room.id)
        .environment(\.colorScheme, .dark)
        .frame(width: minimized ? miniWidth : viewport.width, height: minimized ? miniHeight : viewport.height)
        .padding(.trailing, minimized ? horizontalInset : 0)
        .padding(.bottom, minimized ? bottomInset : 0)
    }

    private func closeLivePlayer(_ room: KakaNativeRoom) {
        if minimizedLiveRoom?.id == room.id { minimizedLiveRoom = nil }
        if routedLiveRoom?.id == room.id { store.back() }
    }

    @ViewBuilder
    private func tabContent(_ tab: KakaNativeTab) -> some View {
        switch tab {
        case .live: KakaNativeDirectoryView(kind: .live)
        case .voice: KakaNativeDirectoryView(kind: .voice)
        case .moments: VavaMoments()
        case .messages: KakaInbox()
        case .profile: KakaNativeProfileView()
        }
    }

    @ViewBuilder
    private func detailContent(_ route: KakaNativeRoute) -> some View {
        switch route {
        case .room(let room): KakaNativeRoomView(room: room).id(room.id)
        case .host(let host):
            KakaNativeHostView(host: host).id(host.id)
        }
    }

    private func dock(_ layout: DockLayout, width: CGFloat) -> some View {
        let showNames = !layout.compact && width >= 340 && textSize <= .xLarge
        return HStack(spacing: 0) {
            ForEach(tabs, id: \.self) { tab in
                let (title, image) = dockLabel(for: tab)
                let selected = tab == store.tab
                Button { store.select(tab) } label: {
                    VStack(spacing: 3) {
                        KakaNativeImage(asset: image)
                            .scaledToFit()
                            .frame(width: 23, height: 23)
                        if showNames {
                            Text(title)
                                .font(.caption2.weight(selected ? .bold : .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                        }
                    }
                    .foregroundStyle(selected ? KakaTheme.accent : KakaTheme.muted)
                    .frame(minWidth: 44, maxWidth: .infinity)
                    .frame(height: layout.height)
                    .overlay(alignment: .top) {
                        if selected {
                            Capsule().fill(KakaTheme.accent)
                                .frame(width: 24, height: 3)
                                .matchedGeometryEffect(id: "selected-tab", in: dockSelection)
                                .allowsHitTesting(false)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(KakaPressStyle())
                .accessibilityLabel(title)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: store.tab)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .background {
            KakaTheme.surface.ignoresSafeArea(.container, edges: .bottom)
                .overlay(alignment: .top) { KakaTheme.line.frame(height: 0.5) }
        }
    }

    private func dockLabel(for tab: KakaNativeTab) -> (String, String) {
        switch tab {
        case .live: return ("Live", "line-live.png")
        case .voice: return ("Party", "line-voice.png")
        case .moments: return ("Moments", "line-photo.png")
        case .messages: return ("Messages", "line-chat.png")
        case .profile: return ("Me", "line-profile.png")
        }
    }
}

struct KakaBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            KakaNativeImage(asset: "line-next.png")
                .rotationEffect(.degrees(180))
                .frame(width: 21, height: 21)
                .foregroundStyle(KakaTheme.ink)
                .frame(width: 44, height: 44)
                .kakaGlass(Circle(), interactive: true)
                .contentShape(Rectangle())
                .accessibilityHidden(true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Go back")
    }
}

struct VavaBackdrop: View {
    var body: some View {
        KakaTheme.base
            .ignoresSafeArea(.container)
            .accessibilityHidden(true)
    }
}

private struct KakaStartupView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var introPlayed = false
    let error: String?
    let retry: () -> Void

    var body: some View {
        Group {
            if let error {
                GeometryReader { area in
                    ScrollView {
                        VStack(spacing: 16) {
                            Text("Couldn’t open Vava")
                                .font(.title2.bold())
                                .foregroundStyle(KakaTheme.ink)
                                .accessibilityAddTraits(.isHeader)
                            Text(error)
                                .font(.callout)
                                .foregroundStyle(KakaTheme.muted)
                            Button("Try again", action: retry)
                                .buttonStyle(KakaStartupRetryStyle())
                        }
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 320)
                        .padding(20)
                        .frame(maxWidth: .infinity, minHeight: area.size.height)
                    }
                }
            } else {
                GeometryReader { geometry in
                    let width = min(180, geometry.size.width * 0.54, geometry.size.height * 0.6)
                    Group {
                        if !introPlayed && !reduceMotion && scenePhase == .active {
                            VavaLaunchBeat(width: width)
                                .onDisappear { introPlayed = true }
                        } else {
                            VavaLaunchRest(width: width)
                        }
                    }
                    .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KakaTheme.paper.ignoresSafeArea(.container))
    }
}

private struct VavaLaunchRest: View {
    let width: CGFloat

    var body: some View {
        VStack(spacing: width / 12) {
            VavaBubbles(width: width)
            KakaRhythmProgress(title: "Opening Vava", launchWidth: width * 0.75)
        }
    }
}

private struct VavaLaunchBeat: View {
    private static let duration: TimeInterval = 0.8
    let width: CGFloat
    @State private var start = Date()

    var body: some View {
        let steps = Int(Self.duration * 60)
        let frames = (0...steps).map { start.addingTimeInterval(Self.duration * (Double($0) / Double(steps))) }
        TimelineView(.explicit(frames)) { tick in
            if tick.date < start.addingTimeInterval(Self.duration) {
                let ms = max(0, tick.date.timeIntervalSince(start) * 1000)
                VStack(spacing: width / 12) {
                    bubbles(at: ms)
                    signature(at: ms)
                }
                .environment(\.layoutDirection, .leftToRight)
            } else {
                VavaLaunchRest(width: width)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Opening Vava")
        .allowsHitTesting(false)
    }

    private func bubbles(at ms: Double) -> some View {
        let pose = Self.pose(at: ms, frames: Self.bounce)
        let anchor = UnitPoint(x: 0.48, y: 0.87)
        let shine = Self.progress(ms, from: 32, to: 488) * 2.15 - 0.575
        return VavaBubbles(width: width)
            .overlay {
                LinearGradient(colors: [.clear, .white.opacity(0.45), .clear],
                               startPoint: UnitPoint(x: shine - 0.24, y: 0.37),
                               endPoint: UnitPoint(x: shine + 0.24, y: 0.63))
                    .mask { VavaBubbles(width: width) }
            }
            .scaleEffect(pose.scale, anchor: anchor)
            .rotationEffect(.degrees(pose.angle), anchor: anchor)
            .offset(y: pose.lift * width / 1.5)
    }

    private func signature(at ms: Double) -> some View {
        let pose = Self.pose(at: ms, frames: Self.script)
        let anchor = UnitPoint(x: 0.47, y: 0.71)
        let sweep = Self.progress(ms, from: 72, to: 744) * 3.6 - 1.3
        let ink = LinearGradient(stops: [
            .init(color: .black, location: 0.26), .init(color: KakaTheme.cobalt, location: 0.42),
            .init(color: KakaTheme.sky, location: 0.49), .init(color: KakaTheme.accent, location: 0.54),
            .init(color: .black, location: 0.72)
        ], startPoint: UnitPoint(x: sweep - 2.11, y: -1.68), endPoint: UnitPoint(x: sweep + 2.11, y: 2.68))
        let star = Self.pose(at: ms, frames: Self.spark, sparkle: true)
        let pivot = UnitPoint(x: 0.926, y: 0.213)
        let mark = VavaWordmark().frame(width: width * 0.75, height: width / 4)
        return ZStack {
            mark.foregroundStyle(ink)
                .overlay { starCrop.blendMode(.destinationOut) }
                .compositingGroup()
            mark.foregroundStyle(starColor(at: ms))
                .mask { starCrop }
                .scaleEffect(star.scale, anchor: pivot)
                .rotationEffect(.degrees(star.angle), anchor: pivot)
        }
        .scaleEffect(pose.scale, anchor: anchor)
        .rotationEffect(.degrees(pose.angle), anchor: anchor)
        .offset(y: pose.lift * width / 4)
    }

    private func starColor(at ms: Double) -> Color {
        func fade(_ from: Double, _ to: Double) -> Double {
            Self.ease(Self.progress(ms, from: from, to: to), sparkle: true)
        }
        let gold = fade(452, 568) - fade(568, 688)
        let blue = fade(345, 452) - fade(688, 800) - gold
        return Color(red: (31 * blue + 255 * gold) / 255,
                     green: (77 * blue + 181 * gold) / 255,
                     blue: (219 * blue + 26 * gold) / 255)
    }

    private var starCrop: some View {
        Color.white
            .frame(width: width * 0.22, height: width * 0.22)
            .rotationEffect(.degrees(45))
            .position(x: width * 0.75, y: 0)
    }

    private typealias Pose = (ms: Double, lift: CGFloat, scale: CGFloat, angle: Double)
    private static let bounce: [Pose] = [
        (0, 0, 1, 0), (85, 0.02, 0.968, 1.2), (246, -0.083, 1.055, -4.2),
        (404, 0.014, 0.992, 1.8), (526, -0.016, 1.01, -0.6), (690, 0, 1, 0)
    ]
    private static let script: [Pose] = [
        (136, 0, 1, 0), (310, -0.036, 1.038, -1.4), (500, 0.008, 0.995, 0.4), (650, 0, 1, 0)
    ]
    private static let spark: [Pose] = [
        (345, 0, 1, 0), (452, 0, 0.78, -12), (568, 0, 1.39, 20), (688, 0, 0.94, -4), (800, 0, 1, 0)
    ]

    private static func progress(_ ms: Double, from: Double, to: Double) -> Double {
        min(1, max(0, (ms - from) / (to - from)))
    }

    private static func ease(_ t: Double, sparkle: Bool) -> Double {
        guard t > 0, t < 1 else { return t }
        let x1 = sparkle ? 0.32 : 0.36
        let x2 = sparkle ? 0.24 : 0.18
        var low = 0.0, high = 1.0
        for _ in 0..<12 {
            let u = (low + high) / 2
            let x = 3 * u * (1 - u) * ((1 - u) * x1 + u * x2) + u * u * u
            if x < t { low = u } else { high = u }
        }
        let u = (low + high) / 2
        return u * u * (3 - 2 * u)
    }

    private static func pose(at ms: Double, frames: [Pose], sparkle: Bool = false) -> Pose {
        for (a, b) in zip(frames, frames.dropFirst()) where ms >= a.ms && ms < b.ms {
            let t = ease(progress(ms, from: a.ms, to: b.ms), sparkle: sparkle)
            return (ms, a.lift + (b.lift - a.lift) * CGFloat(t), a.scale + (b.scale - a.scale) * CGFloat(t),
                    a.angle + (b.angle - a.angle) * t)
        }
        return (ms, 0, 1, 0)
    }
}

struct KakaRhythmProgress: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var startedAt = Date()
    let title: String
    var launchWidth: CGFloat? = nil
    var paused = false

    var body: some View {
        let still = reduceMotion || paused || scenePhase != .active
        let width = launchWidth ?? 60
        let ink = launchWidth == nil ? KakaTheme.ink : Color.black
        let highlight = launchWidth == nil ? KakaTheme.sky : KakaTheme.cobalt
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: still)) { tick in
            let time = max(0, tick.date.timeIntervalSince(startedAt))
            let phase = still ? 0.0 : time.truncatingRemainder(dividingBy: 1.65) / 1.65
            let pulse = CGFloat((1 - cos(phase * 2 * .pi)) / 2)
            let sweep = min(phase / 0.78, 1) * 2 - 0.5
            VavaWordmark()
                .foregroundStyle(LinearGradient(
                    colors: [ink, highlight, ink],
                    startPoint: UnitPoint(x: sweep - 0.45, y: 0.4),
                    endPoint: UnitPoint(x: sweep + 0.45, y: 0.6)))
                .offset(y: launchWidth == nil ? -width * 0.017 * pulse : 0)
        }
        .frame(width: width, height: launchWidth == nil ? 34 : width / 3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .allowsHitTesting(false)
    }
}

private struct KakaEntryView: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var accepted = false
    @State private var editingCredentials = false
    @State private var loginPage: KakaWebPage?
    @State private var email = ""
    @State private var password = ""
    @State private var appleNonce: String?
    @FocusState private var field: Field?

    private enum Field { case email, password }
    @ScaledMetric(relativeTo: .headline) private var actionHeight: CGFloat = 56
    private var submitting: Bool { store.busy || appleNonce != nil }
    private var address: String { email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        GeometryReader { viewport in
            let width = viewport.size.width
            let height = viewport.size.height
            let inset: CGFloat = width < 360 ? 16 : 22
            let split = width >= 720 && !textSize.isAccessibilitySize && !editingCredentials
            let photoHeader = !split && !editingCredentials && height > 475 && !textSize.isAccessibilitySize
            ScrollViewReader { reader in
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        if !photoHeader { entryHeader.id("header") }
                        HStack(spacing: split ? 36 : 0) {
                            if split {
                                streetPhoto
                                    .frame(height: min(540, max(260, height - 112)))
                            }
                            VStack(alignment: .leading, spacing: 18) {
                                if photoHeader {
                                    streetPhoto
                                        .frame(height: min(width * 1.14, max(144, height - 348), 500))
                                        .overlay(alignment: .topTrailing) {
                                            siteButton.padding(12)
                                        }
                                        .overlay(alignment: .bottomLeading) {
                                            VavaWordmark()
                                                .foregroundStyle(.white)
                                                .frame(width: 116, height: 40)
                                                .padding(20)
                                                .accessibilityLabel("Vava")
                                        }
                                        .id("header")
                                }
                                choices
                            }
                            .frame(maxWidth: split ? 380 : 456, alignment: .leading)
                        }
                        .frame(maxWidth: .infinity)
                        Spacer(minLength: 0)
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                    .frame(maxWidth: split ? 964 : 456, minHeight: height, alignment: .top)
                    .padding(.horizontal, inset)
                    .frame(maxWidth: .infinity)
                }
                .onChange(of: editingCredentials) { editing in
                    reader.scrollTo("header", anchor: .top)
                    if editing { field = address.isEmpty ? .email : .password }
                }
                .onChange(of: store.error) { error in
                    if error != nil { reader.scrollTo("notice", anchor: .top) }
                }
            }
        }
        .background(KakaTheme.paper.ignoresSafeArea(.container))
        .foregroundStyle(KakaTheme.ink)
        .fullScreenCover(item: $loginPage) { KakaWebReader(initial: $0) }
    }

    private enum StreetFocus: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context.height * 0.33 }
    }

    private var streetPhoto: some View {
        KakaEditorialPhoto(asset: "WelcomeFriends",
                           alignment: Alignment(horizontal: .center, vertical: VerticalAlignment(StreetFocus.self)))
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [.clear, .black.opacity(0.53)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 106)
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var siteButton: some View {
        Button { field = nil; loginPage = .home } label: {
            KakaGlyph("info", size: 21)
                .foregroundStyle(KakaTheme.ink)
                .frame(width: 44, height: 44)
                .background(KakaTheme.surface.opacity(0.94), in: Circle())
        }
        .buttonStyle(KakaPressStyle())
        .accessibilityLabel(KakaWebPage.home.title)
        .disabled(submitting)
    }

    private var entryHeader: some View {
        HStack {
            if editingCredentials {
                KakaBackButton {
                    field = nil
                    store.error = nil
                    password = ""
                    editingCredentials = false
                }
                .accessibilityLabel("Other sign-in methods")
                .disabled(submitting)
            }
            VavaWordmark.header
            Spacer()
            siteButton
        }
    }

    @ViewBuilder
    private var choices: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(editingCredentials ? "Sign in with email" : "Find your people.")
                .font(.title.bold())
                .tracking(-0.65)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if !editingCredentials {
                Text("Watch live shows, join a room or write a verse.")
                    .font(.callout)
                    .foregroundStyle(KakaTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        if let error = store.error {
            Text(error).font(.callout).foregroundStyle(KakaTheme.liveAccent)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.updatesFrequently)
                .id("notice")
        }
        VStack(spacing: 10) {
            if editingCredentials { emailFields.disabled(submitting) }
            consentOrProgress
            if editingCredentials {
                Button("Sign in", action: submitEmail)
                    .buttonStyle(KakaSignInButtonStyle())
                    .disabled(!accepted || submitting || address.isEmpty || password.isEmpty)
            } else {
                SignInWithAppleButton(.continue, onRequest: prepareApple, onCompletion: finishApple)
                    .signInWithAppleButtonStyle(.black)
                    .frame(height: min(actionHeight, 68))
                    .clipShape(Capsule())
                    .disabled(!accepted || submitting)
                    .accessibilityHint(accepted ? "" : "Confirm you’re 18 or older and accept the terms above.")

                Button {
                    store.error = nil
                    editingCredentials = true
                } label: {
                    HStack(spacing: 9) {
                        KakaGlyph("mail", size: 23)
                        Text("Continue with email")
                            .font(.headline)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(minHeight: min(actionHeight, 68) - 28)
                }
                .buttonStyle(KakaSignInButtonStyle())
                .disabled(submitting)
            }
        }
        .multilineTextAlignment(.center)
    }

    @ViewBuilder
    private var consentOrProgress: some View {
        if submitting {
            HStack(spacing: 10) {
                KakaRhythmProgress(title: "Signing in").accessibilityHidden(true)
                Text("Signing in…").font(.subheadline.weight(.medium))
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(KakaTheme.accent)
            .accessibilityAddTraits(.updatesFrequently)
        } else {
            policyControls
        }
    }

    private var emailFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Email address", text: $email, prompt: Text("Email address").foregroundColor(KakaTheme.muted))
                .keyboardType(.emailAddress)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .focused($field, equals: .email)
                .submitLabel(.next)
                .onSubmit { field = .password }
                .padding(16)
                .background { fieldSurface(.email) }
            SecureField("Password", text: $password, prompt: Text("Password").foregroundColor(KakaTheme.muted))
                .textContentType(.password)
                .focused($field, equals: .password)
                .submitLabel(accepted ? .go : .done)
                .onSubmit {
                    if accepted {
                        submitEmail()
                    } else {
                        field = nil
                        store.error = "Confirm you’re 18 or older and accept the terms to sign in."
                    }
                }
                .padding(16)
                .background { fieldSurface(.password) }
            Text("Passwords are 6–64 characters. Signing in with a new email creates an account.")
                .font(.footnote).foregroundStyle(KakaTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .multilineTextAlignment(.leading)
    }

    private func fieldSurface(_ target: Field) -> some View {
        let focused = field == target
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return KakaTheme.surface
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(focused ? KakaTheme.accent : KakaTheme.muted.opacity(0.45),
                                   lineWidth: focused || contrast == .increased ? 2 : 1)
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: focused)
    }

    private func submitEmail() {
        guard accepted, !submitting else {
            if !accepted { field = nil }
            return
        }
        guard KakaAccountStore.validEmail(address) else {
            store.error = "Enter a valid email address."
            field = .email
            return
        }
        guard (6...64).contains(password.count) else {
            store.error = "Your password must be 6–64 characters long."
            field = .password
            return
        }
        field = nil
        signIn(.email(address, password))
    }

    private func signIn(_ method: KakaAccountStore.Login) {
        guard accepted, !submitting else { return }
        field = nil
        Task { await store.signIn(method, accepted: accepted) }
    }

    private func prepareApple(_ request: ASAuthorizationAppleIDRequest) {
        guard accepted, !submitting else { return }
        field = nil
        store.error = nil
        let nonce = (0..<32).map { _ in String(format: "%02x", UInt8.random(in: 0...255)) }.joined()
        appleNonce = nonce
        request.nonce = SHA256.hash(data: Data(nonce.utf8)).map { String(format: "%02x", $0) }.joined()
        request.requestedScopes = [.fullName]
    }

    private func finishApple(_ result: Result<ASAuthorization, Error>) {
        guard let nonce = appleNonce else { return }
        appleNonce = nil
        guard accepted, !editingCredentials else { return }
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let data = credential.identityToken, let token = String(data: data, encoding: .utf8),
                  !token.isEmpty else {
                store.error = "Apple didn’t return a sign-in token. Please try again."
                return
            }
            let name = credential.fullName.map { PersonNameComponentsFormatter().string(from: $0) }
            signIn(.apple(identityToken: token, rawNonce: nonce, userID: credential.user,
                          nickname: name?.isEmpty == false ? name : nil))
        case .failure(let error):
            if (error as? ASAuthorizationError)?.code != .canceled {
                store.error = "Apple sign-in didn’t finish. Please try again."
            }
        }
    }

    @ViewBuilder
    private var policyControls: some View {
        if let terms = KakaWebPage.terms.published, let privacy = KakaWebPage.privacy.published {
            consent(terms: terms, privacy: privacy)
        } else {
            Text("We can’t load the Terms of Use and Privacy Policy. Please try again later.")
                .font(.footnote).foregroundStyle(KakaTheme.muted)
        }
    }

    private func consent(terms: URL, privacy: URL) -> some View {
        HStack(spacing: 0) {
            Button {
                field = nil
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { accepted.toggle() }
                store.error = nil
            } label: {
                KakaNativeImage(asset: "line-check.png")
                    .frame(width: 15, height: 15)
                    .foregroundStyle(KakaTheme.base)
                    .opacity(accepted ? 1 : 0)
                    .frame(width: 21, height: 21)
                    .background(accepted ? KakaTheme.accent : KakaTheme.control,
                                in: RoundedRectangle(cornerRadius: 5))
                    .overlay {
                        RoundedRectangle(cornerRadius: 5)
                            .strokeBorder(accepted ? KakaTheme.accent : KakaTheme.muted)
                    }
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(KakaPressStyle())
            .disabled(submitting)
            .accessibilityLabel("Confirm you’re 18 or older and accept the Terms of Use and Privacy Policy")
            .accessibilityValue(accepted ? "Checked" : "Unchecked")
            .accessibilityAddTraits(accepted ? .isSelected : [])
            Text(agreement(terms: terms, privacy: privacy))
                .font(.footnote)
                .foregroundStyle(KakaTheme.muted)
                .tint(KakaTheme.accent)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .environment(\.openURL, OpenURLAction { url in
                    guard let page = KakaWebPage.match(url) else { return .discarded }
                    field = nil
                    loginPage = page
                    return .handled
                })
        }
    }

    private func agreement(terms: URL, privacy: URL) -> AttributedString {
        var termsLink = AttributedString(KakaWebPage.terms.title)
        termsLink.link = terms
        termsLink.swiftUI.underlineStyle = .single
        var privacyLink = AttributedString(KakaWebPage.privacy.title)
        privacyLink.link = privacy
        privacyLink.swiftUI.underlineStyle = .single
        var text = AttributedString("I’m 18 or older and accept the ")
        text.append(termsLink)
        text.append(AttributedString(" and "))
        text.append(privacyLink)
        return text
    }
}

private struct KakaSignInButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(enabled ? Color.white : KakaTheme.accent)
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background {
                if enabled { VavaPrimarySurface(shape: Capsule()) }
                else { Capsule().fill(KakaTheme.control) }
            }
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.82 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

private struct KakaStartupRetryStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(KakaTheme.ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 15)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .modifier(KakaControlSurface())
            .opacity(!enabled ? 0.58 : (configuration.isPressed ? 0.82 : 1))
    }
}
