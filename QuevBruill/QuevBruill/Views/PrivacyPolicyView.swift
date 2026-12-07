import SwiftUI
import UIKit
import WebKit

enum AppLinks {
    static let hostOrigin = "https://quevbruill-studio.juvymark1.workers.dev"
    static let supportEmail = "support@quevbruill.com"

    static let privacyPolicy = URL(string: "\(hostOrigin)/privacy")!
    static let termsOfService = URL(string: "\(hostOrigin)/terms")!
    static let supportCenter = URL(string: "\(hostOrigin)/support")!
}

struct RemoteWebView: UIViewRepresentable {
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

        private func isInAppPolicyURL(_ candidate: URL) -> Bool {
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

        private func isInAppURL(_ url: URL) -> Bool { isInAppPolicyURL(url) }

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let target = navigationAction.request.url {
                if isInAppPolicyURL(target) {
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
                self.loadError.wrappedValue = "Could not load this page. Check your internet connection and try again."
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(allowedHost: url.host, isLoading: $isLoading, loadError: $loadError)
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.backgroundColor = .white
        webView.isOpaque = true
        webView.scrollView.backgroundColor = .white
        webView.allowsBackForwardNavigationGestures = true
        context.coordinator.lastLoadedURL = url
        context.coordinator.lastReloadToken = reloadToken
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        if context.coordinator.lastLoadedURL != url || context.coordinator.lastReloadToken != reloadToken {
            context.coordinator.lastLoadedURL = url
            context.coordinator.lastReloadToken = reloadToken
            uiView.load(URLRequest(url: url))
        }
    }
}

struct PrivacyPolicyView: View {
    let url: URL
    let pageTitle: String
    @Environment(\.dismiss) private var dismiss
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var reloadToken = 0

    init(url: URL = AppLinks.privacyPolicy, pageTitle: String = "Privacy Policy") {
        self.url = url
        self.pageTitle = pageTitle
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button(action: { dismiss() }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.backward")
                        Text("Back")
                    }
                    .font(.callout.weight(.semibold))
                    .foregroundColor(AppColor.accent)
                    .frame(minHeight: 44)
                }
                .buttonStyle(PlainButtonStyle())
                Spacer()
                Text(pageTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppColor.ink)
                Spacer()
                Button(action: { UIApplication.shared.open(url, options: [:], completionHandler: nil) }) {
                    Image(systemName: "safari")
                        .font(.body.weight(.semibold))
                        .foregroundColor(AppColor.accent)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
            .background(AppColor.card)
            Divider()
            ZStack {
                RemoteWebView(url: url, reloadToken: reloadToken, isLoading: $isLoading, loadError: $loadError)
                    .opacity(loadError == nil ? 1 : 0)
                if let err = loadError {
                    VStack(spacing: 14) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.largeTitle)
                            .foregroundColor(AppColor.accent)
                        Text(err)
                            .font(.subheadline)
                            .foregroundColor(AppColor.inkSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                        SoftButton(title: "Retry") {
                            loadError = nil
                            isLoading = true
                            reloadToken += 1
                        }
                        .frame(maxWidth: 220)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AppColor.card)
                } else if isLoading {
                    ProgressView("Loading...")
                        .tint(AppColor.accent)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.white.ignoresSafeArea(edges: .bottom))
        .appHiddenNavigationBar()
    }
}
