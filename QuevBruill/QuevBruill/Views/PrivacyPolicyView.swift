import SwiftUI
import UIKit
import WebKit

enum QBLinks {
    static let hostOrigin = "https://quevbruill.com"
    static let supportEmail = "support@quevbruill.com"

    static let privacyPolicy = URL(string: hostOrigin + "/privacy")!
    static let termsOfService = URL(string: hostOrigin + "/terms")!
    static let supportCenter = URL(string: hostOrigin + "/support")!
}

struct QBWebSheet: UIViewRepresentable {
    let pageURL: URL
    let refreshCounter: Int
    @Binding var loadingFlag: Bool
    @Binding var failureMessage: String?

    final class QBWebDelegate: NSObject, WKNavigationDelegate, WKUIDelegate {
        var currentURL: URL?
        var currentRefresh = -1
        private let expectedHost: String?
        private let loadingBinding: Binding<Bool>
        private let errorBinding: Binding<String?>

        init(expectedHost: String?, loadingBinding: Binding<Bool>, errorBinding: Binding<String?>) {
            self.expectedHost = expectedHost?.lowercased()
            self.loadingBinding = loadingBinding
            self.errorBinding = errorBinding
        }

        private func matchesExpectedHost(_ candidate: URL) -> Bool {
            guard let proto = candidate.scheme?.lowercased(),
                  (proto == "https" || proto == "http"),
                  let hostName = candidate.host?.lowercased(),
                  let expectedHost else {
                return false
            }
            return hostName == expectedHost
        }

        private func launchSystemBrowser(_ destination: URL) {
            DispatchQueue.main.async {
                UIApplication.shared.open(destination, options: [:], completionHandler: nil)
            }
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let destination = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            let proto = destination.scheme?.lowercased() ?? ""
            if proto == "mailto" || proto == "tel" {
                launchSystemBrowser(destination)
                decisionHandler(.cancel)
                return
            }
            if navigationAction.navigationType == .linkActivated {
                if !matchesExpectedHost(destination) || navigationAction.targetFrame == nil {
                    launchSystemBrowser(destination)
                    decisionHandler(.cancel)
                    return
                }
            }
            decisionHandler(.allow)
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if let destination = navigationAction.request.url {
                if matchesExpectedHost(destination) {
                    webView.load(navigationAction.request)
                } else {
                    launchSystemBrowser(destination)
                }
            }
            return nil
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            updateState(loading: true, error: nil)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            updateState(loading: false, error: nil)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            reportLoadFailure(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            reportLoadFailure(error)
        }

        private func updateState(loading: Bool, error: String?) {
            DispatchQueue.main.async {
                self.loadingBinding.wrappedValue = loading
                self.errorBinding.wrappedValue = error
            }
        }

        private func reportLoadFailure(_ error: Error) {
            let bridged = error as NSError
            if bridged.domain == NSURLErrorDomain && bridged.code == NSURLErrorCancelled { return }
            if bridged.domain == "WebKitErrorDomain" && bridged.code == 102 { return }
            updateState(
                loading: false,
                error: "Could not load this page. Check your internet connection and try again."
            )
        }
    }

    func makeCoordinator() -> QBWebDelegate {
        QBWebDelegate(expectedHost: pageURL.host, loadingBinding: $loadingFlag, errorBinding: $failureMessage)
    }

    func makeUIView(context: Context) -> WKWebView {
        let browser = WKWebView()
        browser.navigationDelegate = context.coordinator
        browser.uiDelegate = context.coordinator
        browser.backgroundColor = .white
        browser.isOpaque = true
        browser.scrollView.backgroundColor = .white
        browser.allowsBackForwardNavigationGestures = true
        context.coordinator.currentURL = pageURL
        context.coordinator.currentRefresh = refreshCounter
        browser.load(URLRequest(url: pageURL))
        return browser
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        let needsLoad = context.coordinator.currentURL != pageURL
            || context.coordinator.currentRefresh != refreshCounter
        guard needsLoad else { return }
        context.coordinator.currentURL = pageURL
        context.coordinator.currentRefresh = refreshCounter
        uiView.load(URLRequest(url: pageURL))
    }
}

struct QBPrivacySheet: View {
    let url: URL
    let pageTitle: String
    @Environment(\.dismiss) private var closeSheet
    @State private var loadingFlag = true
    @State private var failureMessage: String?
    @State private var refreshCounter = 0

    init(url: URL = QBLinks.privacyPolicy, pageTitle: String = "Privacy Policy") {
        self.url = url
        self.pageTitle = pageTitle
    }

    var body: some View {
        VStack(spacing: 0) {
            sheetTopBar
            Divider()
            ZStack {
                QBWebSheet(
                    pageURL: url,
                    refreshCounter: refreshCounter,
                    loadingFlag: $loadingFlag,
                    failureMessage: $failureMessage
                )
                .opacity(failureMessage == nil ? 1 : 0)

                if let errText = failureMessage {
                    offlineFallback(message: errText)
                } else if loadingFlag {
                    ProgressView("Loading...")
                        .tint(QBPalette.accent)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.white.ignoresSafeArea(edges: .bottom))
        .qbHideNavBar()
    }

    private var sheetTopBar: some View {
        HStack(spacing: 12) {
            Button {
                closeSheet()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.backward")
                    Text("Back")
                }
                .font(.callout.weight(.semibold))
                .foregroundColor(QBPalette.accent)
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            Spacer()
            Text(pageTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(QBPalette.ink)
            Spacer()
            Button {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            } label: {
                Image(systemName: "safari")
                    .font(.body.weight(.semibold))
                    .foregroundColor(QBPalette.accent)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .background(QBPalette.card)
    }

    private func offlineFallback(message: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "wifi.exclamationmark")
                .font(.largeTitle)
                .foregroundColor(QBPalette.accent)
            Text(message)
                .font(.subheadline)
                .foregroundColor(QBPalette.inkSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            QBSoftButton(title: "Retry") {
                failureMessage = nil
                loadingFlag = true
                refreshCounter += 1
            }
            .frame(maxWidth: 220)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(QBPalette.card)
    }
}
