import Combine
import SwiftUI
import UIKit
import UserNotifications

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let window = Self.makeWindow(for: windowScene)
        self.window = window
        window.makeKeyAndVisible()
        if let response = connectionOptions.notificationResponse, let tap = KakaPushNotifications.Tap(response) {
            KakaPushNotifications.shared.open(tap)
        }
    }

    static func makeWindow(for scene: UIWindowScene) -> UIWindow {
        let window = UIWindow(windowScene: scene)
        let store = KakaNativeStore()
        let controller = KakaSceneController(rootView: KakaHostedScene(scene: scene, store: store))
        controller.observeStatusBar(in: store)
        window.rootViewController = controller
        window.backgroundColor = UIColor(KakaTheme.base)
        window.overrideUserInterfaceStyle = .light
        return window
    }
}

// The room uses dark SwiftUI colors inside a light window. Follow this scene's
// full-screen route only, so minimizing a stream restores the underlying tab.
@MainActor
private final class KakaSceneController: UIHostingController<KakaHostedScene> {
    private var statusObservation: AnyCancellable?
    private var overVideo = false

    override var preferredStatusBarStyle: UIStatusBarStyle {
        overVideo ? .lightContent : super.preferredStatusBarStyle
    }

    func observeStatusBar(in store: KakaNativeStore) {
        statusObservation = store.$route.combineLatest(store.$studioOpen)
            .map { route, studioOpen in
                guard !studioOpen, case .room(let room)? = route else { return false }
                return room.kind == .live
            }
            .removeDuplicates()
            .sink { [weak self] light in
                self?.overVideo = light
                self?.setNeedsStatusBarAppearanceUpdate()
            }
    }
}

@MainActor
private struct KakaHostedScene: View {
    private weak var scene: UIWindowScene?
    private let store: KakaNativeStore
    @State private var phase: ScenePhase = .inactive

    init(scene: UIWindowScene, store: KakaNativeStore) {
        self.scene = scene
        self.store = store
    }

    var body: some View {
        KakaNativeApp(store: store)
            .environment(\.scenePhase, phase)
            .onAppear {
                switch scene?.activationState {
                case .foregroundActive: phase = .active
                case .background: phase = .background
                default: phase = .inactive
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIScene.willEnterForegroundNotification)) {
                updatePhase(.inactive, from: $0)
            }
            .onReceive(NotificationCenter.default.publisher(for: UIScene.didActivateNotification)) {
                updatePhase(.active, from: $0)
            }
            .onReceive(NotificationCenter.default.publisher(for: UIScene.willDeactivateNotification)) {
                updatePhase(.inactive, from: $0)
            }
            .onReceive(NotificationCenter.default.publisher(for: UIScene.didEnterBackgroundNotification)) {
                updatePhase(.background, from: $0)
            }
    }

    private func updatePhase(_ phase: ScenePhase, from notification: Notification) {
        guard let scene, (notification.object as? UIWindowScene) === scene else { return }
        self.phase = phase
    }
}
