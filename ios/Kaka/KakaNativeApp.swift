import AuthenticationServices
import CryptoKit
import SwiftUI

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
        // System safe areas handle edge hardware. Account for wider obstructions only when they still overlap the pane.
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
        var itemHeight: CGFloat { compact ? 44 : 48 }
        var inset: CGFloat { compact ? 3 : 5 }
        var bottom: CGFloat { compact ? 3 : 6 }
        var height: CGFloat { itemHeight + inset * 2 + bottom }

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
                ZStack {
                    ForEach(tabs, id: \.self) { tab in
                        if visited.contains(tab) || tab == store.tab {
                            tabContent(tab)
                                .opacity(tab == store.tab ? 1 : 0)
                                .allowsHitTesting(tab == store.tab)
                                .accessibilityHidden(tab != store.tab)
                        }
                    }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    dock(DockLayout(availableHeight: viewport.size.height))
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
                    // Keep the editor mounted so minimizing never drops an unsaved bar.
                    VStack(spacing: 0) {
                        HStack(spacing: 12) {
                            KakaGlyph("write", size: 24).foregroundStyle(KakaTheme.accent)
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
                        AsyncImage(url: artwork) { phase in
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
        .sheet(item: $pushedChat) { recipient in KakaDirectChatSheet(recipient: recipient) }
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
              tap.appID == nil || tap.appID == KakaServiceBridge.configuration["appId"] else { return }
        do {
            let user = try await KakaAccountStore.shared.remoteUserID(session: session)
            guard tap.recipient == nil || tap.recipient == user, pushRouteIsCurrent(tap, session: session) else { return }
            switch tap.destination {
            case .message(let account):
                let recipient = try await KakaRoomChat.inboxRecipient(for: account, session: session)
                guard pushRouteIsCurrent(tap, session: session) else { return }
                // Keep an open room or profile in place underneath the conversation.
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
                .safeAreaInset(edge: .top, spacing: 4) { backBar }
        }
    }

    private var backBar: some View {
        HStack {
            KakaBackButton { store.back() }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    private func dock(_ layout: DockLayout) -> some View {
        HStack(spacing: 0) {
            ForEach(tabs, id: \.self) { tab in
                let (title, image) = dockLabel(for: tab)
                let selected = tab == store.tab
                let tint = dockTint(for: tab)
                Button { store.select(tab) } label: {
                    KakaNativeImage(asset: image)
                        .scaledToFit()
                        .frame(width: 26, height: 26)
                        .foregroundStyle(selected ? tint : KakaTheme.muted)
                        .scaleEffect(selected && !reduceMotion ? 1.09 : 1)
                        .frame(minWidth: 44, maxWidth: .infinity, minHeight: layout.itemHeight)
                        .background {
                            if selected {
                                Capsule()
                                    .fill(tint.opacity(0.13))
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
        .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.85), value: store.tab)
        .padding(layout.inset)
        .frame(maxWidth: 356)
        .kakaGlass(Capsule(), interactive: true)
        .padding(.horizontal, 16)
        .padding(.bottom, layout.bottom)
        .frame(maxWidth: .infinity)
    }

    private func dockTint(for tab: KakaNativeTab) -> Color {
        switch tab {
        case .live: return KakaTheme.liveAccent
        case .voice, .messages: return KakaTheme.voiceAccent
        case .moments, .profile: return KakaTheme.accent
        }
    }

    private func dockLabel(for tab: KakaNativeTab) -> (String, String) {
        switch tab {
        case .live: return ("Live", "line-live.png")
        case .voice: return ("Voice", "line-voice.png")
        case .moments: return ("Moments", "line-photo.png")
        case .messages: return ("Messages", "line-chat.png")
        case .profile: return ("Profile", "line-profile.png")
        }
    }
}

private struct KakaBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            KakaNativeImage(asset: "line-next.png")
                .rotationEffect(.degrees(180))
                .frame(width: 21, height: 21)
                .foregroundStyle(KakaTheme.ink)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .kakaGlass(Circle(), interactive: true)
        .accessibilityLabel("Go back")
    }
}

struct VavaBackdrop: View {
    var body: some View {
        KakaTheme.base
            .overlay { KakaEditorialPhoto(asset: "VavaSky.jpg").opacity(0.24) }
            .ignoresSafeArea(.container)
            .accessibilityHidden(true)
    }
}

private struct KakaStartupView: View {
    let error: String?
    let retry: () -> Void

    var body: some View {
        Group {
            if let error {
                VStack(spacing: 18) {
                    Text(error)
                        .font(.callout)
                        .foregroundColor(KakaTheme.muted)
                        .multilineTextAlignment(.center)
                    Button("Try again", action: retry)
                        .buttonStyle(KakaStartupRetryStyle())
                }
                .frame(maxWidth: 320)
                .padding(20)
            } else {
                GeometryReader { geometry in
                    // Match the safe-area constraints in VavaLaunch.storyboard.
                    let width = min(204, geometry.size.width * 0.62, geometry.size.height * 1.2)
                    let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
                    KakaRhythmProgress(title: "Opening Vava", size: width, wordmark: true)
                        .position(center)
                    Text("It starts with a beat.")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(KakaTheme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: geometry.size.width * 0.9, height: 24)
                        .position(x: center.x, y: center.y + width / 6 + 28)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { KakaEditorialPhoto(asset: "VavaMicSky").ignoresSafeArea(.container) }
    }
}

struct KakaRhythmProgress: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var startedAt = Date()
    let title: String
    var size: CGFloat = 34
    var paused = false
    var wordmark = false

    var body: some View {
        let still = reduceMotion || paused || scenePhase != .active
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: still)) { tick in
            let time = max(0, tick.date.timeIntervalSince(startedAt))
            let phase = still ? 0.0 : time.truncatingRemainder(dividingBy: 1.65) / 1.65
            let pulse = CGFloat((1 - cos(phase * 2 * .pi)) / 2)
            if wordmark {
                let sweep = min(phase / 0.78, 1) * 2 - 0.5
                Image("VavaWordmark")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(LinearGradient(
                        colors: [KakaTheme.accent, Color(red: 0.15, green: 0.48, blue: 0.98), KakaTheme.accent],
                        startPoint: UnitPoint(x: sweep - 0.45, y: 0.4),
                        endPoint: UnitPoint(x: sweep + 0.45, y: 0.6)))
                    .offset(y: -size * 0.017 * pulse)
            } else {
                VavaBrandIcon(size: size)
                    .scaleEffect(1 - 0.055 * pulse)
                    .offset(y: -size * 0.035 * pulse)
            }
        }
        .frame(width: size, height: wordmark ? size / 3 : size)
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
    private enum Step { case welcome, methods, email }
    @State private var step: Step = .welcome
    @State private var loginPage: KakaWebPage?
    @State private var email = ""
    @State private var password = ""
    @State private var appleNonce: String?
    @FocusState private var field: Field?

    private enum Field { case email, password }
    private var showingOptions: Bool { step != .welcome }
    private var editingCredentials: Bool { step == .email }
    @ScaledMetric(relativeTo: .headline) private var actionHeight: CGFloat = 56
    private var submitting: Bool { store.busy || appleNonce != nil }
    private var address: String { email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
    private var movement: Animation? { reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.88) }

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        GeometryReader { viewport in
            let wide = viewport.size.width >= 740 && !textSize.isAccessibilitySize
            let inset: CGFloat = viewport.size.width < 360 ? 10 : 16
            ScrollViewReader { reader in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        entryHeader
                            .padding(.top, 8)
                            .padding(.horizontal, inset + 4)
                        Spacer(minLength: 22)
                        entryPanel
                            .frame(maxWidth: 438)
                            .padding(.horizontal, wide ? 32 : inset)
                            .padding(.bottom, 12)
                            .frame(maxWidth: .infinity, alignment: wide ? .trailing : .center)
                    }
                    .frame(minHeight: viewport.size.height)
                    .id("entry")
                }
                .onChange(of: step) { target in
                    reader.scrollTo("entry", anchor: target == .email ? .bottom : .top)
                }
            }
        }
        .background {
            // Only the photograph extends under the hardware and keyboard.
            GeometryReader { bounds in
                let asset = showingOptions ? "LoginTogether" : "WelcomeFriends"
                // Both portraits are 1:2. Trim sky first on short phones, then keep eyes in view.
                let overflow = max(0, bounds.size.width * 2 - bounds.size.height)
                let focalY: CGFloat = showingOptions ? 0.36 : 0.42
                let crop = min(overflow, overflow * focalY + bounds.size.height * 0.05)
                Image(asset)
                    .resizable()
                    .scaledToFill()
                    .frame(width: bounds.size.width, height: bounds.size.height, alignment: .top)
                    .offset(y: -crop)
                    .clipped()
                    .id(asset)
                    .transition(reduceMotion ? .identity : .opacity)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .foregroundStyle(KakaTheme.ink)
        .onAppear { if store.error != nil { step = .methods } }
        .sheet(item: $loginPage) { KakaWebReader(initial: $0) }
    }

    private var entryPanel: some View {
        let solid = reduceTransparency || contrast == .increased
        let shape = RoundedRectangle(cornerRadius: 32, style: .continuous)
        return VStack(alignment: .leading, spacing: 14) {
            if showingOptions { choices } else { welcome }
        }
        .padding(.horizontal, 18)
        .padding(.top, 21)
        .padding(.bottom, showingOptions ? 12 : 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KakaTheme.surface.opacity(solid ? 1 : 0.50), in: shape)
        .background(.regularMaterial, in: shape)
        .overlay { shape.strokeBorder(.white.opacity(0.72), lineWidth: 1).allowsHitTesting(false) }
    }

    private var entryHeader: some View {
        HStack {
            if showingOptions {
                Button {
                    field = nil
                    store.error = nil
                    password = ""
                    withAnimation(movement) { step = editingCredentials ? .methods : .welcome }
                } label: {
                    KakaGlyph("next", size: 21)
                        .rotationEffect(.degrees(180))
                        .frame(width: 46, height: 46)
                        .kakaGlass(Circle(), interactive: true)
                }
                .buttonStyle(KakaPressStyle())
                .accessibilityLabel(editingCredentials ? "Other sign-in methods" : "Back to welcome")
                .disabled(submitting)
            }
            Image("VavaWordmark")
                .resizable()
                .scaledToFit()
                .frame(width: 90, height: 34)
                .foregroundStyle(.black)
                .accessibilityLabel("Vava")
            Spacer()
            Button { field = nil; loginPage = .home } label: {
                KakaGlyph("info", size: 23)
                    .frame(width: 46, height: 46)
                    .kakaGlass(Circle(), interactive: true)
            }
            .buttonStyle(KakaPressStyle())
            .accessibilityLabel(KakaWebPage.home.title)
            .disabled(submitting)
        }
    }

    @ViewBuilder
    private var welcome: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("You drop a line.")
            Text("I’ll rhyme it.").foregroundStyle(KakaTheme.accent)
        }
        .font(.system(.largeTitle, design: .rounded).weight(.heavy))
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        Text("Some friendships start with four bars.")
            .font(.body)
            .foregroundStyle(KakaTheme.muted)
            .fixedSize(horizontal: false, vertical: true)
        Button {
            withAnimation(movement) { step = .methods }
        } label: {
            HStack {
                Text("Step inside")
                Spacer()
                KakaGlyph("next", size: 21)
            }
        }
        .buttonStyle(KakaSignInButtonStyle())
        .accessibilityHint("Choose how to sign in.")
        .padding(.top, 8)
    }

    @ViewBuilder
    private var choices: some View {
        Text(editingCredentials ? "Sign in with email" : "Join the cypher")
            .font(.system(.title, design: .rounded).weight(.bold))
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
        if let error = store.error {
            Text(error).font(.callout).foregroundStyle(KakaTheme.liveAccent)
                .accessibilityAddTraits(.updatesFrequently)
        }
        VStack(spacing: 12) {
            if editingCredentials {
                emailFields.disabled(submitting)
                Button("Sign in", action: submitEmail)
                    .buttonStyle(KakaSignInButtonStyle())
                    .disabled(!accepted || submitting || address.isEmpty || password.isEmpty)
            } else {
                SignInWithAppleButton(.continue, onRequest: prepareApple, onCompletion: finishApple)
                    .signInWithAppleButtonStyle(.black)
                    .frame(height: min(actionHeight, 68))
                    .clipShape(Capsule())
                    .disabled(!accepted || submitting)
                    .accessibilityHint(accepted ? "" : "Accept the terms below to sign in.")

                Button {
                    store.error = nil
                    withAnimation(movement) { step = .email }
                } label: {
                    HStack(spacing: 9) {
                        KakaGlyph("mail", size: 23)
                        Text("Continue with email")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(minHeight: min(actionHeight, 68) - 28)
                }
                .buttonStyle(KakaSignInButtonStyle())
                .disabled(submitting)
            }
            ZStack {
                policyControls
                    .opacity(submitting ? 0 : 1)
                    .allowsHitTesting(!submitting)
                    .accessibilityHidden(submitting)
                if submitting {
                    HStack(spacing: 10) {
                        KakaRhythmProgress(title: "Signing in").accessibilityHidden(true)
                        Text("Signing in…").font(.subheadline.weight(.medium))
                    }
                    .foregroundStyle(KakaTheme.accent)
                    .accessibilityAddTraits(.updatesFrequently)
                }
            }
        }
        .multilineTextAlignment(.center)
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
                .submitLabel(.go)
                .onSubmit { submitEmail() }
                .padding(16)
                .background { fieldSurface(.password) }
            Text("Use 6–64 characters for your password. New to Vava? Signing in creates your account.")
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
        guard accepted, showingOptions else { return }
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
            .accessibilityLabel("Accept the Terms of Use and Privacy Policy")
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
        var text = AttributedString("I accept the ")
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
            .background(enabled ? KakaTheme.accent : KakaTheme.control, in: Capsule())
            .shadow(color: KakaTheme.accent.opacity(enabled && !configuration.isPressed ? 0.15 : 0),
                    radius: 7, y: 4)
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
