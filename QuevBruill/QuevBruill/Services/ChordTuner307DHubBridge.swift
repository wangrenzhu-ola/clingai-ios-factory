import Foundation
import UIKit
import WebKit

extension ChordTuner307DHubClient: WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandlerWithReply {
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

    private func isTrustedFrame(_ message: WKScriptMessage) -> Bool {
        guard let portal = activePortal else { return false }
        let frame = message.frameInfo
        let sec = frame.securityOrigin
        return frame.isMainFrame
            && isPermittedURL(message.webView, frame.request.url)
            && sec.protocol.lowercased() == "https"
            && sec.host.lowercased() == portal.portalURL.host?.lowercased()
            && (sec.port == 0 ? 443 : sec.port) == (portal.portalURL.port ?? 443)
    }

    public func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage,
        replyHandler: @escaping @MainActor (Any?, String?) -> Void
    ) {
        guard let portal = activePortal,
              isTrustedFrame(message),
              let body = message.body as? [String: Any],
              let action = body["action"] as? String,
              ["session", "page", "sessionAndPage"].contains(action),
              let token = sessionToken else {
            return replyHandler(nil, "bridge_denied")
        }
        Task { @MainActor in
            do {
                guard sessionToken == token, isTrustedFrame(message) else {
                    throw URLError(.userAuthenticationRequired)
                }
                let snapshot = try await readCurrentAccount(portal: portal, token: token)
                guard snapshot.approvedPortalURL != nil else {
                    detachPortal()
                    throw URLError(.userAuthenticationRequired)
                }
                if let expected = body["expectedUserId"], expected as? String != snapshot.id {
                    throw URLError(.userAuthenticationRequired)
                }
                var result: [String: Any] = [
                    "identity": [
                        "clientId": portal.productKey.isEmpty ? Self.clientKey : portal.productKey,
                        "bundleId": Self.bundleId,
                        "clientProductId": portal.clientProductId,
                        "productKey": portal.productKey,
                        "platform": "ios",
                        "versionName": versionName,
                        "buildNumber": buildNumber,
                    ],
                    "session": [
                        "user": [
                            "id": snapshot.id,
                            "isGuest": snapshot.isGuest,
                        ]
                    ],
                ]
                if action == "session" {
                    return replyHandler(result, nil)
                }
                guard let section = body["section"] as? String,
                      ["image", "video"].contains(section),
                      let offset = (body["offset"] as? NSNumber)?.intValue, offset >= 0,
                      let limit = (body["limit"] as? NSNumber)?.intValue, (1...50).contains(limit) else {
                    throw URLError(.badURL)
                }
                let pageData = try await callRemote(
                    portal.apiOrigin,
                    path: "/api/homepage/" + section + "-templates",
                    bearer: token,
                    query: [
                        URLQueryItem(name: "maxRating", value: "sfw"),
                        URLQueryItem(name: "offset", value: String(offset)),
                        URLQueryItem(name: "limit", value: String(limit)),
                    ]
                )
                guard isTrustedFrame(message),
                      sessionToken == token,
                      let items = pageData["items"] as? [[String: Any]],
                      let total = pageData["total"] as? Int,
                      items.allSatisfy({ $0["contentRating"] as? String == "sfw" }) else {
                    throw URLError(.badServerResponse)
                }
                if action == "page" {
                    return replyHandler(["items": items, "total": total], nil)
                }
                result["items"] = items
                result["total"] = total
                replyHandler(result, nil)
            } catch {
                replyHandler(nil, "bridge_read_failed")
            }
        }
    }
}
