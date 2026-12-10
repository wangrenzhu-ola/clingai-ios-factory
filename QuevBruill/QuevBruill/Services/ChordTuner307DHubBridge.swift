import Foundation
import UIKit
import WebKit

extension ChordTuner307DHubClient: WKNavigationDelegate, WKUIDelegate {
    private static let inlineWebSchemes: Set<String> = ["https", "http", "about", "blob", "data"]
    private static let handoffSchemes: Set<String> = ["mailto", "tel", "sms"]

    private func belongsToHostedSession(_ candidateWeb: WKWebView) -> Bool {
        guard activePortal != nil, activePortalURL != nil else { return false }
        return candidateWeb === stageWebView || candidateWeb === popupWebView
    }

    private func allowsInlineNavigation(in candidateWeb: WKWebView, target: URL?) -> Bool {
        guard belongsToHostedSession(candidateWeb), let scheme = target?.scheme?.lowercased() else {
            return false
        }
        return Self.inlineWebSchemes.contains(scheme)
    }

    private func matchesExternalHandoff(_ target: URL?) -> Bool {
        guard let scheme = target?.scheme?.lowercased() else { return false }
        return Self.handoffSchemes.contains(scheme)
    }

    public func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        guard belongsToHostedSession(webView) else {
            decisionHandler(.cancel)
            return
        }
        let targetURL = navigationAction.request.url
        if let external = targetURL, matchesExternalHandoff(external) {
            UIApplication.shared.open(external)
            decisionHandler(.cancel)
            return
        }
        let allowed = allowsInlineNavigation(in: webView, target: targetURL)
        decisionHandler(allowed ? .allow : .cancel)
    }

    public func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard belongsToHostedSession(webView) else {
            return nil
        }
        if let requested = navigationAction.request.url {
            if matchesExternalHandoff(requested) {
                UIApplication.shared.open(requested)
                return nil
            }
            let lowerScheme = requested.scheme?.lowercased() ?? ""
            if !Self.inlineWebSchemes.contains(lowerScheme) {
                return nil
            }
        }
        closePopupWebView()
        let contentCtrl = configuration.userContentController
        applyHostContextScript(to: contentCtrl)
        if let activeRules = compiledGuardRules {
            contentCtrl.add(activeRules)
        }
        let modalWeb = WKWebView(frame: .zero, configuration: configuration)
        modalWeb.navigationDelegate = self
        modalWeb.uiDelegate = self
        modalWeb.allowsBackForwardNavigationGestures = true
        modalWeb.scrollView.contentInsetAdjustmentBehavior = .automatic
        popupWebView = modalWeb
        return modalWeb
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
        let ok = allowsInlineNavigation(in: webView, target: navigationResponse.response.url)
        decisionHandler(ok ? .allow : .cancel)
    }
}
