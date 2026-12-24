//
//  GameScreen.swift
//  Space Travel
//

import SwiftUI
import WebKit
import UIKit

enum GamePhase: Equatable {
    case loading
    case ready
    case failed(isOffline: Bool)
}

struct GameScreen: View {
    private let gameURL = URL(string: "https://space-travele.netlify.app/")!

    @State private var phase = GamePhase.loading
    @State private var attempt = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // The game keeps its own header clear of the status bar, so its sky can run up behind it.
            GameWebView(url: gameURL, attempt: attempt, phase: $phase)
                .ignoresSafeArea(.container, edges: .top)

            if phase != .ready {
                LaunchCover(phase: phase) {
                    phase = .loading
                    attempt += 1
                }
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.6), value: phase)
    }
}

/// Picks up exactly where the launch screen leaves off and stays until the game can be seen.
private struct LaunchCover: View {
    let phase: GamePhase
    let retry: () -> Void

    @Environment(\.verticalSizeClass) private var heightClass

    /// The old words leave before the new ones arrive, so they never overlap.
    private let turn = AnyTransition.asymmetric(
        insertion: .opacity.animation(.easeOut(duration: 0.4).delay(0.2)),
        removal: .opacity.animation(.easeOut(duration: 0.15))
    )

    private var hasFailed: Bool {
        if case .failed = phase { true } else { false }
    }

    var body: some View {
        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            // The launch screen centres its emblem on the whole screen, so the loader does too.
            let diameter = Emblem.diameter(fitting: CGSize(
                width: proxy.size.width + insets.leading + insets.trailing,
                height: proxy.size.height + insets.top + insets.bottom
            ))
            // The porthole dims and makes room for the message when the game can't be reached.
            let porthole = hasFailed ? diameter * 0.7 : diameter
            // In landscape there's no room for the message below it, only beside it.
            let isWide = heightClass == .compact
            let layout = hasFailed && isWide
                ? AnyLayout(HStackLayout(spacing: Emblem.spacing))
                : AnyLayout(VStackLayout(spacing: Emblem.spacing))

            layout {
                Image(.porthole)
                    .resizable()
                    .frame(width: porthole, height: porthole)
                    .saturation(hasFailed ? 0.25 : 1)
                    .overlay {
                        if !hasFailed {
                            RimComet(diameter: diameter)
                                .transition(turn)
                        }
                    }
                    .accessibilityHidden(true)

                if case .failed(let isOffline) = phase {
                    FailureMessage(isOffline: isOffline, retry: retry)
                        .frame(maxWidth: isWide ? 480 : 320)
                        .padding(.horizontal, 24)
                        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                        .transition(turn)
                } else {
                    title(width: diameter * Emblem.wordmarkShare)
                        .transition(turn)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // The message has a button to press, so it stays clear of the tab bar.
            .padding(hasFailed ? insets : EdgeInsets())
            .ignoresSafeArea()
        }
        .background { Palette.hull.ignoresSafeArea() }
    }

    private func title(width: CGFloat) -> some View {
        VStack(spacing: 0) {
            Image(.wordmark)
                .resizable()
                .scaledToFit()
                .frame(width: width)
            if heightClass != .compact {
                // Takes no height, so the emblem stays centred where the launch screen had it.
                Text("Oyun yükleniyor")
                    .font(.ruleTitle)
                    .foregroundStyle(Palette.ice.opacity(0.7))
                    .fixedSize()
                    .padding(.top, Emblem.spacing)
                    .frame(height: 0, alignment: .top)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Oyun yükleniyor")
    }
}

private struct FailureMessage: View {
    let isOffline: Bool
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text(isOffline ? "İnternet bağlantısı yok" : "Oyuna ulaşılamadı")
                .font(.sectionTitle)
                .foregroundStyle(Palette.ice)
            Text(isOffline ? "Oyun internet üzerinden açılır. Bağlanıp yeniden dene." : "Sunucu şu anda yanıt vermiyor. Birazdan yeniden dene.")
                .foregroundStyle(Palette.ice.opacity(0.78))
            Button(action: retry) {
                Text("Yeniden Dene")
                    .font(.ruleTitle)
                    .foregroundStyle(Palette.hullShade)
                    .padding(.horizontal, 12)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .padding(.top, 12)
        }
        .multilineTextAlignment(.center)
    }
}

private struct GameWebView: UIViewRepresentable {
    let url: URL
    let attempt: Int
    @Binding var phase: GamePhase

    private static let readinessMessage = "gameReady"

    /// By now the game is running and draws stand-ins for any pictures still on their way. Give the
    /// pictures a moment, but don't keep the player waiting for them on a slow connection.
    private static let readinessScript = """
    (() => {
        const show = () => requestAnimationFrame(() => window.webkit.messageHandlers.\(readinessMessage).postMessage(null));
        window.addEventListener("load", show);
        setTimeout(show, 2500);
    })();
    """

    func makeUIView(context: Context) -> WKWebView {
        let appInstallID = AppInstallIDProvider.current()

        let scriptSource = """
        window.APP_INSTALL_ID = "\(appInstallID)";
        try {
            localStorage.setItem("APP_INSTALL_ID", "\(appInstallID)");
        } catch (e) {}
        """

        let contentController = WKUserContentController()
        let script = WKUserScript(
            source: scriptSource,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
        contentController.addUserScript(script)
        contentController.addUserScript(WKUserScript(
            source: Self.readinessScript,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        ))
        contentController.add(context.coordinator, name: Self.readinessMessage)

        let configuration = WKWebViewConfiguration()
        configuration.userContentController = contentController

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.bounces = false
        webView.backgroundColor = .black
        webView.isOpaque = true

        load(in: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.phase = $phase
        if context.coordinator.attempt != attempt {
            context.coordinator.attempt = attempt
            load(in: webView)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(appInstallID: AppInstallIDProvider.current(), attempt: attempt, phase: $phase)
    }

    private func load(in webView: WKWebView) {
        let request = URLRequest(
            url: url,
            cachePolicy: .reloadIgnoringLocalCacheData
        )
        webView.load(request)
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        private let appInstallID: String
        var attempt: Int
        var phase: Binding<GamePhase>

        init(appInstallID: String, attempt: Int, phase: Binding<GamePhase>) {
            self.appInstallID = appInstallID
            self.attempt = attempt
            self.phase = phase
        }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            phase.wrappedValue = .ready
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            let js = """
            window.APP_INSTALL_ID = "\(appInstallID)";
            try {
                localStorage.setItem("APP_INSTALL_ID", "\(appInstallID)");
            } catch (e) {}
            """
            webView.evaluateJavaScript(js)
            phase.wrappedValue = .ready
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            fail(with: error)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            fail(with: error)
        }

        /// iOS can reclaim the page's memory in the background, which would leave a black screen.
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            phase.wrappedValue = .loading
            webView.reload()
        }

        private func fail(with error: Error) {
            let code = (error as? URLError)?.code
            // A cancelled load has been replaced by a newer one.
            guard code != .cancelled else { return }
            let offlineCodes: [URLError.Code] = [.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed]
            phase.wrappedValue = .failed(isOffline: code.map(offlineCodes.contains) ?? false)
        }
    }
}

private enum AppInstallIDProvider {
    private static let key = "APP_INSTALL_ID"
    private static let plistKey = "APP_INSTALL_ID"

    static func current() -> String {
        if let provided = Bundle.main.object(forInfoDictionaryKey: plistKey) as? String,
           !provided.isEmpty {
            UserDefaults.standard.set(provided, forKey: key)
            return provided
        }

        if let existing = UserDefaults.standard.string(forKey: key), !existing.isEmpty {
            return existing
        }

        let installID = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        UserDefaults.standard.set(installID, forKey: key)
        return installID
    }
}
