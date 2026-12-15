import SwiftUI
import WebKit

enum KakaWebPage: String, Identifiable, CaseIterable {
    case home, privacy, terms

    var id: String { rawValue }
    var title: String {
        switch self {
        case .home: return "Kaka website"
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

    // Only the three published documents and their in-page anchors belong to this reader.
    static func match(_ url: URL) -> Self? {
        guard var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        parts.fragment = nil
        guard let document = parts.url else { return nil }
        return allCases.first { $0.published == document }
    }
}

struct KakaWebReader: View {
    let initial: KakaWebPage
    @Environment(\.dismiss) private var dismiss
    @State private var history: [KakaWebPage] = []

    private var current: KakaWebPage { history.last ?? initial }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                if !history.isEmpty {
                    Button {
                        _ = history.popLast()
                    } label: {
                        control("line-next.png").scaleEffect(x: -1, y: 1)
                    }
                    .accessibilityLabel("Back")
                }
                Text(current.published?.host ?? current.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(KakaTheme.muted)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .layoutPriority(-1)
                Spacer(minLength: 0)
                Button { dismiss() } label: { control("line-close.png") }
                    .accessibilityLabel("Close")
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)

            // Keep only the route in history. Reopening a document always makes a network request.
            KakaWebDocument(page: current) { next in
                history.append(next)
            }
            .id(current)
        }
        .foregroundStyle(KakaTheme.ink)
        .background(KakaTheme.base.ignoresSafeArea())
        .preferredColorScheme(.light)
    }

    private func control(_ name: String) -> some View {
        KakaNativeImage(asset: name)
            .scaledToFit()
            .frame(width: 18, height: 18)
            .frame(width: 44, height: 44)
            .kakaGlass(Circle(), interactive: true)
            .contentShape(Circle())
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
        let view = WKWebView(frame: .zero, configuration: config)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.backgroundColor = .clear
        view.allowsLinkPreview = false
        view.allowsBackForwardNavigationGestures = false
        view.navigationDelegate = context.coordinator

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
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
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        var parent: KakaWebsiteView
        init(_ parent: KakaWebsiteView) { self.parent = parent }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard action.targetFrame?.isMainFrame == true,
                  action.request.httpMethod == "GET", let target = action.request.url else {
                decisionHandler(.cancel)
                if parent.phase == .loading { parent.phase = .failed }
                return
            }
            if action.navigationType == .linkActivated,
               target.absoluteString == "mailto:kakahelputimes2222@gmail.com" {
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
                decisionHandler(.allow)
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
            guard response.isForMainFrame, let http = response.response as? HTTPURLResponse,
                  http.statusCode == 200, http.mimeType == "text/html",
                  let url = http.url, KakaWebPage.match(url)?.published == parent.url else {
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
