import SwiftUI
import WebKit

// The profile camera is native. Web content never inherits its capture permission.
@MainActor
final class KakaWebCapturePolicy: NSObject, WKUIDelegate {
    static let shared = KakaWebCapturePolicy()

    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                 decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void) {
        decisionHandler(type == .microphone ? .prompt : .deny)
    }
}

enum KakaWebPage: String, Identifiable, CaseIterable {
    case home, privacy, terms

    var id: String { rawValue }
    var title: String {
        switch self {
        case .home: return "Vava website"
        case .privacy: return "Privacy Policy"
        case .terms: return "Terms of Use"
        }
    }

    private static let origin: URL? = {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "KakaWebsiteURL") as? String,
              let url = URL(string: value), url.scheme == "https", let host = url.host, !host.isEmpty,
              url.path == "/", url.user == nil, url.password == nil, url.port == nil,
              url.query == nil, url.fragment == nil else { return nil }
        return url
    }()

    var published: URL? {
        guard let origin = Self.origin else { return nil }
        return self == .home ? origin : origin.appendingPathComponent(rawValue)
    }

    fileprivate static let readerScheme = "vava-document"

    fileprivate static func readerURL(_ url: URL) -> URL? {
        guard match(url) != nil, var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        parts.scheme = readerScheme
        return parts.url
    }

    // Only the three published documents and their in-page anchors belong to this reader.
    static func match(_ url: URL) -> Self? {
        guard var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        if parts.scheme == readerScheme { parts.scheme = "https" }
        parts.fragment = nil
        guard let document = parts.url else { return nil }
        return allCases.first { $0.published == document }
    }
}

struct KakaWebReader: View {
    let initial: KakaWebPage
    @State private var history: [KakaWebPage] = []

    private var current: KakaWebPage { history.last ?? initial }

    var body: some View {
        KakaNativePane {
            VStack(spacing: 0) {
                VavaSheetHeader(title: current.title, art: .account, locked: false,
                                subtitle: current.published?.host, compact: true, showsBackButton: history.isEmpty) {
                    if !history.isEmpty {
                        Button { _ = history.popLast() } label: {
                            KakaGlyph("next", size: 18).scaleEffect(x: -1, y: 1)
                                .frame(width: 44, height: 44)
                                .contentShape(Circle())
                        }
                        .buttonStyle(KakaPressStyle())
                        .kakaGlass(Circle(), interactive: true)
                        .accessibilityLabel("Back")
                    }
                }
                // Only the route is retained. Reopening always requests the published document.
                KakaWebDocument(page: current) { next in history.append(next) }
                    .id(current)
            }
        }
        .foregroundStyle(KakaTheme.ink)
        .background(KakaTheme.base.ignoresSafeArea(.container))
        .preferredColorScheme(.light)
    }
}

private enum KakaWebPhase { case loading, ready, failed }

private struct KakaWebDocument: View {
    let page: KakaWebPage
    let navigate: (KakaWebPage) -> Void
    @State private var phase = KakaWebPhase.loading

    var body: some View {
        ZStack {
            if let url = page.published, phase != .failed {
                KakaWebsiteView(url: url, phase: $phase, navigate: navigate)
                    .opacity(phase == .ready ? 1 : 0)
                    .accessibilityHidden(phase != .ready)
                    .allowsHitTesting(phase == .ready)
                if phase == .loading { KakaRhythmProgress(title: "Opening \(page.title)") }
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        Text("Couldn’t open \(page.title)")
                            .font(.title2.bold())
                            .accessibilityAddTraits(.isHeader)
                        Text("Check your connection and try again.")
                            .foregroundStyle(KakaTheme.muted)
                        Button {
                            phase = .loading
                        } label: {
                            Text("Try again")
                                .font(.headline)
                                .foregroundStyle(KakaTheme.base)
                                .padding(.horizontal, 24)
                                .frame(minHeight: 48)
                                .kakaGlass(Capsule(), tint: KakaTheme.accent, interactive: true)
                        }
                        .buttonStyle(.plain)
                    }
                    .multilineTextAlignment(.center)
                    .padding(32)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct KakaWebsiteView: UIViewRepresentable {
    let url: URL
    @Binding var phase: KakaWebPhase
    let navigate: (KakaWebPage) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.defaultWebpagePreferences.allowsContentJavaScript = false
        config.setURLSchemeHandler(context.coordinator, forURLScheme: KakaWebPage.readerScheme)
        let view = WKWebView(frame: .zero, configuration: config)
        view.uiDelegate = KakaWebCapturePolicy.shared
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.backgroundColor = .clear
        view.allowsLinkPreview = false
        view.allowsBackForwardNavigationGestures = false
        view.navigationDelegate = context.coordinator

        guard let document = KakaWebPage.readerURL(url) else {
            DispatchQueue.main.async { phase = .failed }
            return view
        }
        var request = URLRequest(url: document, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("no-cache, no-store", forHTTPHeaderField: "Cache-Control")
        view.load(request)
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        context.coordinator.parent = self
    }

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.navigationDelegate = nil
        view.stopLoading()
        coordinator.cancelAll()
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKURLSchemeHandler {
        var parent: KakaWebsiteView
        private var loads: [ObjectIdentifier: Task<Void, Never>] = [:]
        init(_ parent: KakaWebsiteView) { self.parent = parent }

        // Only these public resources travel over the reader's scheme. No login headers or cookies.
        private static let types = [
            "/": "text/html", "/terms": "text/html", "/privacy": "text/html", "/site.css": "text/css",
            "/media/vava.png": "image/png", "/media/stage.webp": "image/webp",
            "/media/friends.webp": "image/webp", "/media/room.webp": "image/webp",
            "/media/writing.webp": "image/webp"
        ]

        func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
            guard let address = task.request.url, address.scheme == KakaWebPage.readerScheme,
                  address.host == parent.url.host, address.user == nil, address.password == nil,
                  address.port == nil, address.query == nil, task.request.httpMethod == "GET",
                  let type = Self.types[address.path] else {
                task.didFailWithError(URLError(.unsupportedURL))
                return
            }
            let id = ObjectIdentifier(task)
            loads[id] = Task { @MainActor [weak self] in
                defer { self?.loads[id] = nil }
                do {
                    let data = try await KakaRemoteClient.siteResource(path: address.path)
                    guard self?.loads[id] != nil, !Task.isCancelled else { return }
                    let response = URLResponse(url: address, mimeType: type, expectedContentLength: data.count,
                                               textEncodingName: type.hasPrefix("text/") ? "utf-8" : nil)
                    task.didReceive(response)
                    guard self?.loads[id] != nil else { return }
                    task.didReceive(data)
                    guard self?.loads[id] != nil else { return }
                    task.didFinish()
                } catch {
                    guard self?.loads[id] != nil, !Task.isCancelled else { return }
                    task.didFailWithError(error)
                }
            }
        }

        func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {
            loads.removeValue(forKey: ObjectIdentifier(task))?.cancel()
        }

        func cancelAll() {
            for load in loads.values { load.cancel() }
            loads.removeAll()
        }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard action.targetFrame?.isMainFrame == true,
                  action.request.httpMethod == "GET", let target = action.request.url else {
                decisionHandler(.cancel)
                if parent.phase == .loading { parent.phase = .failed }
                return
            }
            if action.navigationType == .linkActivated,
               target.absoluteString == "mailto:vava_servicehelp@outlook.com" {
                decisionHandler(.cancel)
                UIApplication.shared.open(target)
                return
            }
            guard let next = KakaWebPage.match(target) else {
                decisionHandler(.cancel)
                if parent.phase == .loading { parent.phase = .failed }
                return
            }
            if next.published == parent.url {
                decisionHandler(target.scheme == KakaWebPage.readerScheme ? .allow : .cancel)
            } else {
                decisionHandler(.cancel)
                if action.navigationType == .linkActivated {
                    parent.navigate(next)
                } else {
                    parent.phase = .failed
                }
            }
        }

        func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
                     decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            guard response.isForMainFrame, response.response.mimeType == "text/html",
                  let url = response.response.url, url.scheme == KakaWebPage.readerScheme,
                  KakaWebPage.match(url)?.published == parent.url else {
                decisionHandler(.cancel)
                parent.phase = .failed
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            parent.phase = .ready
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            parent.phase = .failed
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            parent.phase = .failed
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            parent.phase = .failed
        }
    }
}
