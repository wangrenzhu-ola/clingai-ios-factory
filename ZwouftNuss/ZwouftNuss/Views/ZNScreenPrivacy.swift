import SwiftUI
import UIKit
import WebKit

private struct ZNPolicyWebView: UIViewRepresentable {
    let url: URL
    let reloadToken: Int
    @Binding var isLoading: Bool
    @Binding var loadError: String?

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var lastLoadedURL: URL?
        var lastReloadToken = -1
        private let allowedHost: String?
        private var isLoading: Binding<Bool>
        private var loadError: Binding<String?>

        init(allowedHost: String?, isLoading: Binding<Bool>, loadError: Binding<String?>) {
            self.allowedHost = allowedHost?.lowercased()
            self.isLoading = isLoading
            self.loadError = loadError
        }

        private func isInAppURL(_ candidate: URL) -> Bool {
            guard let s = candidate.scheme?.lowercased(), s == "https" || s == "http",
                  let h = candidate.host?.lowercased(), let allowedHost else { return false }
            return h == allowedHost
        }

        private func openExternally(_ url: URL) {
            DispatchQueue.main.async {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let target = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            let scheme = target.scheme?.lowercased() ?? ""
            if scheme == "mailto" || scheme == "tel" {
                openExternally(target)
                decisionHandler(.cancel)
                return
            }
            if navigationAction.navigationType == .linkActivated,
               (!isInAppURL(target) || navigationAction.targetFrame == nil) {
                openExternally(target)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let target = navigationAction.request.url {
                if isInAppURL(target) {
                    webView.load(navigationAction.request)
                } else {
                    openExternally(target)
                }
            }
            return nil
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.isLoading.wrappedValue = true
                self.loadError.wrappedValue = nil
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.isLoading.wrappedValue = false
                self.loadError.wrappedValue = nil
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handleError(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handleError(error)
        }

        private func handleError(_ error: Error) {
            let ns = error as NSError
            if ns.domain == NSURLErrorDomain && ns.code == NSURLErrorCancelled { return }
            if ns.domain == "WebKitErrorDomain" && ns.code == 102 { return }
            DispatchQueue.main.async {
                self.isLoading.wrappedValue = false
                self.loadError.wrappedValue = "Could not load this page. Check your connection and try again."
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(allowedHost: url.host, isLoading: $isLoading, loadError: $loadError)
    }

    func makeUIView(context: Context) -> WKWebView {
        let wv = WKWebView()
        wv.navigationDelegate = context.coordinator
        wv.uiDelegate = context.coordinator
        wv.backgroundColor = .white
        wv.isOpaque = true
        wv.allowsBackForwardNavigationGestures = true
        context.coordinator.lastLoadedURL = url
        context.coordinator.lastReloadToken = reloadToken
        wv.load(URLRequest(url: url))
        return wv
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        if context.coordinator.lastLoadedURL != url || context.coordinator.lastReloadToken != reloadToken {
            context.coordinator.lastLoadedURL = url
            context.coordinator.lastReloadToken = reloadToken
            uiView.load(URLRequest(url: url))
        }
    }
}

struct ZNScreenPrivacy: View {
    let url: URL
    let pageTitle: String
    @Environment(\.dismiss) private var dismiss
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var reloadToken = 0

    init(url: URL = ZNAppLinks.privacyPolicy, pageTitle: String = "Privacy Policy") {
        self.url = url
        self.pageTitle = pageTitle
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Back") { dismiss() }
                    .font(.callout.weight(.semibold))
                    .foregroundColor(ZNPalette.amberDeep)
                Spacer()
                Text(pageTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(ZNPalette.ink)
                Spacer()
                Button {
                    UIApplication.shared.open(url, options: [:], completionHandler: nil)
                } label: {
                    Image(systemName: "safari")
                        .foregroundColor(ZNPalette.amberDeep)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(ZNPalette.card)
            Divider()
            ZStack {
                ZNPolicyWebView(url: url, reloadToken: reloadToken, isLoading: $isLoading, loadError: $loadError)
                    .opacity(loadError == nil ? 1 : 0)
                if let err = loadError {
                    VStack(spacing: 14) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.largeTitle)
                            .foregroundColor(ZNPalette.amberDeep)
                        Text(err)
                            .font(.subheadline)
                            .foregroundColor(ZNPalette.inkMuted)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                        Button("Retry") {
                            loadError = nil
                            isLoading = true
                            reloadToken += 1
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(ZNPalette.amberDeep)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(ZNPalette.card)
                } else if isLoading {
                    ProgressView("Loading...")
                        .tint(ZNPalette.amberDeep)
                }
            }
        }
        .background(Color.white.ignoresSafeArea(edges: .bottom))
    }
}
