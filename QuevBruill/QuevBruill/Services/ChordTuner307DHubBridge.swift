import Foundation
import UIKit
import WebKit

extension ChordTuner307DHubClient: WKNavigationDelegate, WKUIDelegate {
    private func isPermittedURL(_ webView: WKWebView?, _ url: URL?) -> Bool {
        guard activePortal != nil, let webView,
              (webView === hostedWebView || webView === popupWebView),
              activePortalURL != nil, let url else {
            return false
        }
        let scheme = url.scheme?.lowercased() ?? ""
        return scheme == "https" || scheme == "http" || scheme == "about" || scheme == "blob" || scheme == "data"
    }

    private func isExternalActionScheme(_ url: URL?) -> Bool {
        guard let scheme = url?.scheme?.lowercased() else { return false }
        return scheme == "mailto" || scheme == "tel" || scheme == "sms"
    }

    public func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        guard activePortal != nil, activePortalURL != nil,
              (webView === hostedWebView || webView === popupWebView) else {
            decisionHandler(.cancel)
            return
        }
        if let url = navigationAction.request.url, isExternalActionScheme(url) {
            UIApplication.shared.open(url)
            decisionHandler(.cancel)
            return
        }
        guard isPermittedURL(webView, navigationAction.request.url) else {
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    public func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard activePortal != nil, activePortalURL != nil,
              (webView === hostedWebView || webView === popupWebView) else {
            return nil
        }
        if let url = navigationAction.request.url {
            if isExternalActionScheme(url) {
                UIApplication.shared.open(url)
                return nil
            }
            let scheme = url.scheme?.lowercased() ?? ""
            if !["https", "http", "about", "blob", "data"].contains(scheme) {
                return nil
            }
        }
        closePopupWebView()
        installHostContextUserScript(on: configuration.userContentController)
        if let ruleList = webAdjustBlockerRuleList {
            configuration.userContentController.add(ruleList)
        }
        let child = WKWebView(frame: .zero, configuration: configuration)
        child.navigationDelegate = self
        child.uiDelegate = self
        child.allowsBackForwardNavigationGestures = true
        child.scrollView.contentInsetAdjustmentBehavior = .automatic
        popupWebView = child
        return child
    }

    public func webViewDidClose(_ webView: WKWebView) {
        if webView === popupWebView {
            closePopupWebView()
        }
    }

    public func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse,
        decisionHandler: @escaping @MainActor (WKNavigationResponsePolicy) -> Void
    ) {
        decisionHandler(isPermittedURL(webView, navigationResponse.response.url) ? .allow : .cancel)
    }
}
