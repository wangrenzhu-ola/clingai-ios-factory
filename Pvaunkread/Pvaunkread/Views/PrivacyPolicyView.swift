import SwiftUI
import UIKit
import WebKit

enum AppLinks {
    static let hostOrigin = "https://pvaunkread.com"
    static let supportEmail = "support@pvaunkread.com"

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
        var lastReloadToken: Int = -1
        private let allowedHost: String?
        private var isLoading: Binding<Bool>
        private var loadError: Binding<String?>

        init(allowedHost: String?, isLoading: Binding<Bool>, loadError: Binding<String?>) {
            self.allowedHost = allowedHost?.lowercased()
            self.isLoading = isLoading
            self.loadError = loadError
        }

        private func isInAppPolicyURL(_ candidate: URL) -> Bool {
            guard let scheme = candidate.scheme?.lowercased(),
                  scheme == "https" || scheme == "http" else {
                return false
            }
            guard let host = candidate.host?.lowercased(),
                  let allowedHost else {
                return false
            }
            return host == allowedHost
        }

        private func openExternally(_ url: URL) {
            DispatchQueue.main.async {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let targetURL = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            let scheme = targetURL.scheme?.lowercased() ?? ""
            if scheme == "mailto" || scheme == "tel" {
                openExternally(targetURL)
                decisionHandler(.cancel)
                return
            }
            if navigationAction.navigationType == .linkActivated {
                if !isInAppPolicyURL(targetURL) || navigationAction.targetFrame == nil {
                    openExternally(targetURL)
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
            if let targetURL = navigationAction.request.url {
                if isInAppPolicyURL(targetURL) {
                    webView.load(navigationAction.request)
                } else {
                    openExternally(targetURL)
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
            let nsError = error as NSError
            if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
                return
            }
            if nsError.domain == "WebKitErrorDomain" && nsError.code == 102 {
                return
            }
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
    @Environment(\.dismiss) private var dismiss
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var reloadToken = 0

    init(url: URL = AppLinks.privacyPolicy) {
        self.url = url
    }

    private var pageTitle: String {
        switch url.path.lowercased() {
        case "/privacy":
            return "Privacy Policy"
        case "/terms":
            return "Terms of Service"
        case "/support":
            return "Support Center"
        default:
            return "Studio Info"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            ZStack {
                RemoteWebView(
                    url: url,
                    reloadToken: reloadToken,
                    isLoading: $isLoading,
                    loadError: $loadError
                )
                .opacity(loadError == nil ? 1 : 0)

                if let errorText = loadError {
                    VStack(spacing: 16) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.largeTitle)
                            .foregroundColor(AppColor.accent)
                            .accessibilityHidden(true)
                        Text(errorText)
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
                        QuietButton(title: "Open in Safari") {
                            UIApplication.shared.open(url, options: [:], completionHandler: nil)
                        }
                        .frame(maxWidth: 220)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AppColor.card)
                } else if isLoading {
                    ProgressView("Loading...")
                        .tint(AppColor.accent)
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white.opacity(0.94))
                                .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 2)
                        )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.white.ignoresSafeArea(edges: .bottom))
        .appHiddenNavigationBar()
    }

    private var headerBar: some View {
        HStack(spacing: 12) {
            Button(action: {
                AppHaptics.lightTap()
                dismiss()
            }) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.backward")
                        .accessibilityHidden(true)
                    Text("Back")
                }
                .font(.callout.weight(.semibold))
                .foregroundColor(AppColor.accent)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel("Back")
            .accessibilityHint("Closes this policy page")

            Spacer()

            Text(pageTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(AppColor.ink)
                .lineLimit(1)

            Spacer()

            Button(action: {
                AppHaptics.lightTap()
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }) {
                Image(systemName: "safari")
                    .font(.body.weight(.semibold))
                    .foregroundColor(AppColor.accent)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel("Open in Safari")
            .accessibilityHint("Opens this page in Safari")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .background(AppColor.card)
    }
}
