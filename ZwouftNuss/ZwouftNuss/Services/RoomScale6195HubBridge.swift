import Foundation
import UIKit
import WebKit

private enum RoomScale6195NavigationPolicy {
    case permitInBrowser
    case launchSystemApp(URL)
    case reject

    private static let browserSchemes: Set<String> = ["https", "http", "about", "blob", "data"]
    private static let systemHandoffSchemes: Set<String> = ["mailto", "tel", "sms"]

    static func evaluate(url: URL?) -> RoomScale6195NavigationPolicy {
        guard let destination = url, let rawScheme = destination.scheme?.lowercased() else {
            return .reject
        }
        if systemHandoffSchemes.contains(rawScheme) {
            return .launchSystemApp(destination)
        }
        return browserSchemes.contains(rawScheme) ? .permitInBrowser : .reject
    }
}

extension RoomScale6195HubClient: WKNavigationDelegate, WKUIDelegate {
    private func ownsBrowserInstance(_ candidate: WKWebView) -> Bool {
        guard activeHost != nil, activeDestinationURL != nil else {
            return false
        }
        return candidate === mountedWebView || candidate === overlayWebView
    }

    public func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        guard ownsBrowserInstance(webView) else {
            decisionHandler(.cancel)
            return
        }
        switch RoomScale6195NavigationPolicy.evaluate(url: navigationAction.request.url) {
        case .permitInBrowser:
            decisionHandler(.allow)
        case .launchSystemApp(let externalURL):
            UIApplication.shared.open(externalURL)
            decisionHandler(.cancel)
        case .reject:
            decisionHandler(.cancel)
        }
    }

    public func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard ownsBrowserInstance(webView) else {
            return nil
        }
        if let requestedURL = navigationAction.request.url {
            switch RoomScale6195NavigationPolicy.evaluate(url: requestedURL) {
            case .permitInBrowser:
                break
            case .launchSystemApp(let externalURL):
                UIApplication.shared.open(externalURL)
                return nil
            case .reject:
                return nil
            }
        }
        return spawnOverlayBrowser(using: configuration)
    }

    public func webViewDidClose(_ webView: WKWebView) {
        guard webView === overlayWebView else { return }
        dismissOverlayBrowser()
    }

    public func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse,
        decisionHandler: @escaping @MainActor (WKNavigationResponsePolicy) -> Void
    ) {
        guard ownsBrowserInstance(webView) else {
            decisionHandler(.cancel)
            return
        }
        let verdict = RoomScale6195NavigationPolicy.evaluate(url: navigationResponse.response.url)
        if case .permitInBrowser = verdict {
            decisionHandler(.allow)
        } else {
            decisionHandler(.cancel)
        }
    }

    private func spawnOverlayBrowser(using configuration: WKWebViewConfiguration) -> WKWebView {
        dismissOverlayBrowser()
        let contentCtrl = configuration.userContentController
        injectHostContextScript(into: contentCtrl)
        if let rules = compiledFilterRules {
            contentCtrl.add(rules)
        }
        let modalBrowser = WKWebView(frame: .zero, configuration: configuration)
        modalBrowser.navigationDelegate = self
        modalBrowser.uiDelegate = self
        modalBrowser.allowsBackForwardNavigationGestures = true
        modalBrowser.scrollView.contentInsetAdjustmentBehavior = .automatic
        overlayWebView = modalBrowser
        return modalBrowser
    }
}
