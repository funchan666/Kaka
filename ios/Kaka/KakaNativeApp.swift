import AuthenticationServices
import CryptoKit
import SwiftUI

struct KakaNativeApp: View {
    @ObservedObject var store: KakaNativeStore

    var body: some View {
        ZStack {
            KakaTheme.base.ignoresSafeArea()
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
            } else if let gift = publicGift, showsPublicGifts {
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
                let room = try await resolveNotificationRoom(id: id, voice: voice)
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

    private func resolveNotificationRoom(id: Int64, voice: Bool) async throws -> KakaNativeRoom? {
        if voice {
            return store.knownRooms["party-\(id)"] ?? KakaNativeRoom.voiceInvitation(roomID: id)
        }
        let data = try await store.request("getLiveRoom", ["roomId": id])
        guard let fields = data as? [String: Any] else { return nil }
        return [fields, fields["detail"] as? [String: Any]].compactMap { $0 }
            .compactMap { KakaNativeRoom.parse($0, kind: .live) }.first { $0.serverID == id }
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
        case .write: KakaNativeNotebookView()
        case .messages: KakaInbox()
        case .profile: KakaNativeProfileView()
        }
    }

    @ViewBuilder
    private func detailContent(_ route: KakaNativeRoute) -> some View {
        switch route {
        case .room(let room): KakaNativeRoomView(room: room).id(room.id).environment(\.colorScheme, .dark)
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
        .frame(maxWidth: 344)
        .kakaGlass(Capsule(), interactive: true)
        .padding(.horizontal, 16)
        .padding(.bottom, layout.bottom)
        .frame(maxWidth: .infinity)
    }

    private func dockTint(for tab: KakaNativeTab) -> Color {
        switch tab {
        case .live: return KakaTheme.liveAccent
        case .voice, .messages: return KakaTheme.voiceAccent
        case .write, .profile: return KakaTheme.accent
        }
    }

    private func dockLabel(for tab: KakaNativeTab) -> (String, String) {
        switch tab {
        case .live: return ("Live", "line-live.png")
        case .voice: return ("Voice", "line-voice.png")
        case .write: return ("Write", "line-write.png")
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
                    let side = min(96, geometry.size.width * 0.48, geometry.size.height * 0.4)
                    ZStack {
                        Image("KakaBrand")
                            .resizable()
                            .scaledToFit()
                            .frame(width: side, height: side)
                            .accessibilityHidden(true)
                        KakaRhythmProgress(title: "Loading Kaka", matchesLaunchScreen: true)
                            .scaleEffect(min(1, side / 64))
                            .offset(y: side / 2 + 26)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(KakaTheme.base.ignoresSafeArea())
    }
}

struct KakaRhythmProgress: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let title: String
    var matchesLaunchScreen = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.16, paused: reduceMotion)) { context in
            let beat = Int(context.date.timeIntervalSinceReferenceDate * 6) % 4
            HStack(spacing: 0) {
                ForEach(0..<4) { index in
                    Image("StartupRhythm")
                        .renderingMode(matchesLaunchScreen ? .original : .template)
                        .resizable()
                        .foregroundStyle(KakaTheme.accent)
                        .scaledToFit()
                        .frame(width: 64, height: 24)
                        .offset(x: CGFloat(24 - index * 16))
                        .frame(width: 16, height: 24)
                        .clipped()
                        .opacity(reduceMotion || index == beat ? 1 : 0.56)
                }
            }
        }
        .accessibilityLabel(title)
        .accessibilityAddTraits(.updatesFrequently)
    }
}

private struct KakaEntryView: View {
    @EnvironmentObject private var store: KakaNativeStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var accepted = false
    private enum Step { case welcome, methods, email, quickRetry }
    @State private var step: Step = .welcome
    @State private var quickPassword = ""
    @State private var loginPage: KakaWebPage?
    @State private var email = ""
    @State private var password = ""
    @State private var appleNonce: String?
    @FocusState private var field: Field?

    private enum Field { case email, password, quickPassword }
    private var showingOptions: Bool { step != .welcome }
    private var editingCredentials: Bool { step == .email || step == .quickRetry }
    private var loginHeading: String {
        switch step {
        case .email: return "Sign in with email"
        case .quickRetry: return "Quick sign-in"
        default: return "Join Kaka"
        }
    }
    private var submitting: Bool { store.busy || appleNonce != nil }
    private var address: String { email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
    private var movement: Animation? { reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.88) }

    var body: some View {
        GeometryReader { viewport in
            let width = viewport.size.width
            let top = viewport.safeAreaInsets.top
            let height = viewport.size.height + top
            let wide = width >= 740 && !textSize.isAccessibilitySize
            let coverWidth = wide ? width * 0.45 : width
            let coverHeight = wide ? height : photoHeight(width: width, height: height, top: top)
            // Keep one form mounted as the available pane changes or the keyboard moves.
            ScrollViewReader { reader in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        if !wide {
                            photo(width: coverWidth, height: coverHeight, top: top)
                        }
                        VStack(alignment: .leading, spacing: 14) {
                            if showingOptions {
                                choices
                            } else {
                                welcome
                            }
                        }
                        .frame(maxWidth: 440, alignment: .leading)
                        .padding(.horizontal, width < 360 ? 16 : 24)
                        .padding(.vertical, 22)
                        .padding(.top, wide ? top : 0)
                        .frame(maxWidth: .infinity, minHeight: wide ? height : max(0, height - coverHeight))
                        .padding(.leading, wide ? coverWidth : 0)
                    }
                    .id("entry")
                }
                .overlay(alignment: .leading) {
                    if wide { photo(width: coverWidth, height: coverHeight, top: top) }
                }
                .onChange(of: step) { _ in reader.scrollTo("entry", anchor: .top) }
                .ignoresSafeArea(.container, edges: .top)
            }
        }
        .background(KakaTheme.surface.ignoresSafeArea())
        .foregroundStyle(KakaTheme.ink)
        .onAppear { if store.error != nil { step = .methods } }
        .sheet(item: $loginPage) { KakaWebReader(initial: $0) }
    }

    private func photoHeight(width: CGFloat, height: CGFloat, top: CGFloat) -> CGFloat {
        let minimum = top + 76
        if showingOptions {
            return max(minimum, min(width * 0.76, height * (editingCredentials ? 0.25 : 0.37)))
        }
        return max(minimum, min(width * 1.46, height * (textSize.isAccessibilitySize ? 0.40 : 0.615)))
    }

    private func photo(width: CGFloat, height: CGFloat, top: CGFloat) -> some View {
        Image(showingOptions ? "LoginTogether" : "WelcomeFriends")
            .resizable()
            .scaledToFill()
            .frame(width: width, height: height)
            .clipped()
            .accessibilityHidden(true)
            .id(showingOptions)
            .transition(reduceMotion ? .identity : .opacity)
            .overlay(alignment: .top) {
                HStack {
                    if showingOptions {
                        Button {
                            field = nil
                            store.error = nil
                            password = ""
                            quickPassword = ""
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
                    } else {
                        Image("KakaWordmark").resizable().scaledToFit()
                            .frame(width: 90, height: 34)
                            .accessibilityLabel("Kaka")
                    }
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
                .foregroundStyle(KakaTheme.ink)
                .padding(.horizontal, 20).padding(.top, top + 10)
            }
    }

    @ViewBuilder
    private var welcome: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("One hello.")
            Text("New friends.").foregroundStyle(KakaTheme.accent)
        }
        .font(.system(.largeTitle, design: .rounded).weight(.heavy))
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        Text("Meet people live, join a voice room or chat one on one.")
            .font(.body)
            .foregroundStyle(KakaTheme.muted)
            .fixedSize(horizontal: false, vertical: true)
        Button {
            withAnimation(movement) { step = .methods }
        } label: {
            HStack {
                Text("Get started")
                Spacer()
                KakaGlyph("next", size: 21)
            }
        }
        .buttonStyle(KakaSignInButtonStyle())
        .padding(.top, 8)
    }

    @ViewBuilder
    private var choices: some View {
        Text(loginHeading)
            .font(.system(.largeTitle, design: .rounded).weight(.bold))
            .accessibilityAddTraits(.isHeader)
        if let error = store.error {
            Text(error).font(.callout).foregroundStyle(KakaTheme.liveAccent)
                .accessibilityAddTraits(.updatesFrequently)
        }
        VStack(spacing: 10) {
            if step == .quickRetry {
                SecureField("Quick sign-in password (optional)", text: $quickPassword)
                    .textContentType(.password)
                    .focused($field, equals: .quickPassword)
                    .submitLabel(.go)
                    .onSubmit(submitQuick)
                    .multilineTextAlignment(.leading)
                    .padding(16).modifier(KakaControlSurface())
                    .disabled(submitting)
                Button("Try quick sign-in", action: submitQuick)
                    .buttonStyle(KakaSignInButtonStyle())
                    .disabled(!accepted || submitting)
            } else if step == .email {
                emailFields.disabled(submitting)
                Button("Sign in", action: submitEmail)
                    .buttonStyle(KakaSignInButtonStyle())
                    .disabled(!accepted || submitting || address.isEmpty || password.isEmpty)
            } else {
                Button { signIn(.device) } label: {
                    Text("Continue on this device")
                }
                .buttonStyle(KakaSignInButtonStyle())
                .disabled(!accepted || submitting)
                .accessibilityHint(accepted ? "" : "Accept the terms below to sign in.")

                SignInWithAppleButton(.signIn, onRequest: prepareApple, onCompletion: finishApple)
                    .signInWithAppleButtonStyle(.black)
                    .frame(height: 54)
                    .clipShape(Capsule())
                    .disabled(!accepted || submitting)

                method("Quick sign-in", icon: "signal") { submitQuick() }
                    .disabled(!accepted || submitting)
                method("Continue with email", icon: "profile") {
                    store.error = nil
                    withAnimation(movement) { step = .email }
                }
                .disabled(submitting)
            }
            if submitting {
                HStack {
                    KakaRhythmProgress(title: "Signing in…").accessibilityHidden(true)
                    Text("Signing in…").font(.subheadline.weight(.medium))
                }
                .foregroundStyle(KakaTheme.accent)
                .accessibilityAddTraits(.updatesFrequently)
            }
            policyControls
        }
        .multilineTextAlignment(.center)
    }

    private func method(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                KakaGlyph(icon, size: 21).foregroundStyle(KakaTheme.accent)
                Text(title).font(.headline)
                Spacer(minLength: 0)
                KakaGlyph("next", size: 15).foregroundStyle(KakaTheme.muted)
            }
            .padding(.horizontal, 20).padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(KakaTheme.base, in: Capsule())
        }
        .buttonStyle(KakaPressStyle())
    }

    private var emailFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Email address", text: $email)
                .keyboardType(.emailAddress)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .focused($field, equals: .email)
                .submitLabel(.next)
                .onSubmit { field = .password }
                .padding(16).modifier(KakaControlSurface())
            SecureField("Password", text: $password)
                .textContentType(.password)
                .focused($field, equals: .password)
                .submitLabel(.go)
                .onSubmit { submitEmail() }
                .padding(16).modifier(KakaControlSurface())
            Text("Use 6–64 characters. If you’re new, signing in creates your account.")
                .font(.footnote).foregroundStyle(KakaTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .multilineTextAlignment(.leading)
    }

    private func submitQuick() {
        guard accepted, !submitting else {
            if !accepted { field = nil }
            return
        }
        signIn(.quick(password: quickPassword.isEmpty ? nil : quickPassword))
        quickPassword = ""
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
        Task {
            let failure = await store.signIn(method, accepted: accepted)
            if failure == .quickRejected {
                withAnimation(movement) { step = .quickRetry }
            }
        }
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
            .background(enabled ? KakaTheme.accent : KakaTheme.accent.opacity(0.12), in: Capsule())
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
