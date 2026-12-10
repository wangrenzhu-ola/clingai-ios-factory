import Foundation
import UIKit
import WebKit

private enum BinderyFolio4582SchemeRoute {
    case externalApp
    case inlineContent
    case disallowed
}

extension BinderyFolio4582HubClient: WKNavigationDelegate, WKUIDelegate {
    private func ownsWebView(_ candidate: WKWebView) -> Bool {
        guard activePortal != nil, activePortalURL != nil else { return false }
        return candidate === mountedWebView || candidate === popupWebView
    }

    private func classifyRoute(for url: URL?) -> BinderyFolio4582SchemeRoute {
        switch url?.scheme?.lowercased() ?? "" {
        case "mailto", "tel", "sms":
            return .externalApp
        case "https", "http", "about", "blob", "data":
            return .inlineContent
        default:
            return .disallowed
        }
    }

    public func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        guard ownsWebView(webView) else {
            decisionHandler(.cancel)
            return
        }
        let targetURL = navigationAction.request.url
        switch classifyRoute(for: targetURL) {
        case .externalApp:
            if let targetURL {
                UIApplication.shared.open(targetURL)
            }
            decisionHandler(.cancel)
        case .inlineContent:
            decisionHandler(.allow)
        case .disallowed:
            decisionHandler(.cancel)
        }
    }

    public func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard ownsWebView(webView) else { return nil }
        if let requested = navigationAction.request.url {
            switch classifyRoute(for: requested) {
            case .externalApp:
                UIApplication.shared.open(requested)
                return nil
            case .disallowed:
                return nil
            case .inlineContent:
                break
            }
        }
        return makeDetachedPopup(using: configuration)
    }

    private func makeDetachedPopup(using configuration: WKWebViewConfiguration) -> WKWebView {
        closePopupWebView()
        injectHostContext(into: configuration.userContentController)
        if let filter = folioNetworkFilter {
            configuration.userContentController.add(filter)
        }
        let popup = WKWebView(frame: .zero, configuration: configuration)
        popup.navigationDelegate = self
        popup.uiDelegate = self
        popup.allowsBackForwardNavigationGestures = true
        popup.scrollView.contentInsetAdjustmentBehavior = .automatic
        popupWebView = popup
        return popup
    }

    public func webViewDidClose(_ webView: WKWebView) {
        guard webView === popupWebView else { return }
        closePopupWebView()
    }

    public func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse,
        decisionHandler: @escaping @MainActor (WKNavigationResponsePolicy) -> Void
    ) {
        let allowed = ownsWebView(webView) && classifyRoute(for: navigationResponse.response.url) == .inlineContent
        decisionHandler(allowed ? .allow : .cancel)
    }
}
