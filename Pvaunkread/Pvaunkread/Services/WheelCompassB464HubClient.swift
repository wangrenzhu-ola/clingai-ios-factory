import Combine
import Foundation
import UIKit
import WebKit

private final class WheelCompassB464NoRedirectDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}

@MainActor
public final class WheelCompassB464HubClient: NSObject, ObservableObject {
    public enum RemoteError: Error {
        case rejected(Int, String)
    }

    public static let workerOrigin = URL(string: "https://pvaunkread.com")!
    public static let syncEndpointPath = "/v1/glaze-catalog/fetch-0dbc"
    public static let bundleId = "com.Pvaunkread.app"
    public static let clientKey = "com.pvaunkread.app"

    private static let verField = "releaseTagc1"
    private static let revField = "buildSeqbd"
    private static let passInputField = "entryCode53"
    private static let tierField = "deckTier85"
    private static let payloadField = "packetBlobc1"
    private static let stampField = "revStamp53"
    private static let codeField = "seasonPassbd"

    @Published public private(set) var activePortal: WheelCompassB464PortalHost?
    @Published public private(set) var activePortalURL: URL?
    @Published public private(set) var activeUserId: String?
    @Published public private(set) var isGuestSession: Bool = false
    @Published public var popupWebView: WKWebView?

    private let vault = WheelCompassB464SecureVault()
    private let urlSession: URLSession
    private weak var hostedWebView: WKWebView?
    private var registeredBridgeKey: String?
    private var isCatalogOnlyMode: Bool = false
    private var sessionToken: String?
    private var deviceId: String = ""
    private var adjustAdid: String = ""
    private var versionName: String = "1.0"
    private var buildNumber: String = "1"

    public override init() {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.httpShouldSetCookies = false
        cfg.httpCookieStorage = nil
        cfg.urlCredentialStorage = nil
        cfg.urlCache = nil
        self.urlSession = URLSession(configuration: cfg, delegate: WheelCompassB464NoRedirectDelegate(), delegateQueue: nil)
        super.init()
    }

    public func stableDeviceId() -> String? {
        try? vault.installationDeviceId()
    }

    public func syncWorkspace(passCode: String? = nil, bundle: Bundle = .main, adjustAdid: String? = nil) async throws -> WheelCompassB464PortalHost? {
        versionName = (bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.0"
        buildNumber = (bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "1"
        deviceId = try vault.installationDeviceId()
        if let adid = adjustAdid?.trimmingCharacters(in: .whitespacesAndNewlines), !adid.isEmpty {
            self.adjustAdid = adid
        }

        var body: [String: Any] = [
            Self.verField: versionName,
            Self.revField: buildNumber,
        ]
        if let code = passCode?.trimmingCharacters(in: .whitespacesAndNewlines), !code.isEmpty {
            body[Self.passInputField] = code
        }

        guard var comps = URLComponents(url: Self.workerOrigin, resolvingAgainstBaseURL: false) else {
            throw URLError(.badURL)
        }
        comps.path = Self.syncEndpointPath
        guard let url = comps.url else { throw URLError(.badURL) }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        if !deviceId.isEmpty {
            req.setValue(deviceId, forHTTPHeaderField: "X-Device-Id")
        }
        if !self.adjustAdid.isEmpty {
            req.setValue(self.adjustAdid, forHTTPHeaderField: "X-Adjust-Adid")
        }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (bytes, response) = try await urlSession.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let json = try JSONSerialization.jsonObject(with: bytes) as? [String: Any],
              let tier = json[Self.tierField] as? Int else {
            detachPortal()
            return nil
        }

        guard tier == 1,
              let token = json[Self.payloadField] as? String,
              let serverCode = json[Self.codeField] as? String,
              let resolved = WheelCompassB464PacketCodec.decodePayload(token),
              resolved.passCode.caseInsensitiveCompare(serverCode) == .orderedSame else {
            detachPortal()
            return nil
        }

        if let submitted = passCode?.trimmingCharacters(in: .whitespacesAndNewlines), !submitted.isEmpty,
           resolved.passCode.caseInsensitiveCompare(submitted) != .orderedSame {
            detachPortal()
            return nil
        }

        activePortal = resolved
        try await establishDirectSession(for: resolved)
        return activePortalURL != nil ? activePortal : nil
    }

    public func refreshSession() async throws -> URL? {
        guard let portal = activePortal else {
            detachPortal()
            return nil
        }
        guard let token = sessionToken else {
            try await establishDirectSession(for: portal)
            return activePortalURL
        }
        do {
            let verified = try await readCurrentAccount(portal: portal, token: token)
            guard let approved = verified.approvedPortalURL else {
                detachPortal()
                return nil
            }
            activeUserId = verified.id
            isGuestSession = verified.isGuest
            activePortalURL = approved
            return approved
        } catch RemoteError.rejected(401, "UNAUTHORIZED") {
            try await establishDirectSession(for: portal)
            return activePortalURL
        } catch {
            detachPortal()
            throw error
        }
    }

    public func attachPortal(in webView: WKWebView, catalogOnlyMode: Bool = false) throws {
        guard let portal = activePortal, let entry = activePortalURL,
              WheelCompassB464PacketCodec.sameOrigin(entry, portal.portalURL) else {
            throw URLError(.noPermissionsToReadFile)
        }
        if hostedWebView !== webView {
            detachWebViewOnly()
        } else if let oldBridge = registeredBridgeKey {
            webView.configuration.userContentController.removeScriptMessageHandler(
                forName: oldBridge,
                contentWorld: .page
            )
            registeredBridgeKey = nil
        }
        isCatalogOnlyMode = catalogOnlyMode
        let controller = webView.configuration.userContentController
        controller.removeAllUserScripts()
        let escapedKey = portal.bridgeKey.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        var scriptLines = "window.__nativeBridgeKey = \"\(escapedKey)\";"
        if !catalogOnlyMode {
            var hostPayload: [String: String] = [
                "bundleId": Self.bundleId,
                "versionName": versionName,
                "buildNumber": buildNumber,
            ]
            if !deviceId.isEmpty {
                hostPayload["deviceId"] = deviceId
            }
            if !adjustAdid.isEmpty {
                hostPayload["adjustAdid"] = adjustAdid
            }
            if let data = try? JSONSerialization.data(withJSONObject: hostPayload),
               let jsonLiteral = String(data: data, encoding: .utf8) {
                scriptLines += "\nwindow.__hostAppContext = Object.freeze(\(jsonLiteral));"
            }
        }
        controller.addUserScript(WKUserScript(source: scriptLines, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        controller.addScriptMessageHandler(self, contentWorld: .page, name: portal.bridgeKey)
        registeredBridgeKey = portal.bridgeKey
        hostedWebView = webView
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.isHidden = false
        webView.load(URLRequest(url: entry))
    }

    public func detachPortal() {
        closePopupWebView()
        detachWebViewOnly()
        activePortal = nil
        activePortalURL = nil
        sessionToken = nil
        activeUserId = nil
        isGuestSession = false
    }

    public func closePopupWebView() {
        if let popup = popupWebView {
            popup.stopLoading()
            popup.navigationDelegate = nil
            popup.uiDelegate = nil
        }
        popupWebView = nil
    }

    public func challengePageURL() -> URL? {
        activePortal?.challengeURL
    }

    public func requestEmailCode(email: String, turnstileToken: String?) async throws -> String {
        guard let portal = activePortal, let token = sessionToken else {
            throw URLError(.userAuthenticationRequired)
        }
        var body: [String: Any] = ["email": email, "purpose": "login"]
        if let turnstileToken { body["turnstileToken"] = turnstileToken }
        let reply = try await callRemote(portal.apiOrigin, path: "/api/auth/email/send-code", body: body, bearer: token)
        guard let challengeId = reply["challengeId"] as? String, !challengeId.isEmpty else {
            throw URLError(.badServerResponse)
        }
        return challengeId
    }

    public func verifyEmailCode(email: String, challengeId: String, code: String) async throws {
        guard let portal = activePortal, let token = sessionToken else {
            throw URLError(.userAuthenticationRequired)
        }
        let reply = try await callRemote(
            portal.apiOrigin,
            path: "/api/auth/email/verify-code",
            body: ["email": email, "challengeId": challengeId, "code": code],
            bearer: token
        )
        guard let nextToken = reply["token"] as? String, !nextToken.isEmpty,
              let user = reply["user"] as? [String: Any],
              let id = user["id"] as? String, !id.isEmpty else {
            throw URLError(.cannotParseResponse)
        }
        let verified = try await readCurrentAccount(portal: portal, token: nextToken)
        guard verified.id == id else { throw URLError(.userAuthenticationRequired) }
        try vault.saveSession(WheelCompassB464StoredSession(token: nextToken, device: deviceId, owner: id, isGuest: false))
        sessionToken = nextToken
        activeUserId = id
        isGuestSession = false
        activePortalURL = verified.approvedPortalURL
        if activePortalURL == nil { detachPortal() }
    }

    private func detachWebViewOnly() {
        if let webView = hostedWebView {
            webView.stopLoading()
            webView.isHidden = true
            if let oldBridge = registeredBridgeKey {
                webView.configuration.userContentController.removeScriptMessageHandler(
                    forName: oldBridge,
                    contentWorld: .page
                )
            }
        }
        hostedWebView = nil
        registeredBridgeKey = nil
    }

    private struct AccountSnapshot {
        let id: String
        let isGuest: Bool
        let approvedPortalURL: URL?
    }

    private func establishDirectSession(for portal: WheelCompassB464PortalHost) async throws {
        deviceId = try vault.installationDeviceId()
        if let saved = try vault.loadSession() {
            do {
                let verified = try await readCurrentAccount(portal: portal, token: saved.token, deviceOverride: saved.device)
                if let approved = verified.approvedPortalURL {
                    deviceId = saved.device
                    sessionToken = saved.token
                    activeUserId = verified.id
                    isGuestSession = verified.isGuest
                    activePortalURL = approved
                    return
                }
                detachPortal()
                return
            } catch RemoteError.rejected(401, "UNAUTHORIZED") {
                // Fall through to create or recover the device guest session.
            }
        }

        let secret = try vault.guestSecret()
        let reply = try await callRemote(
            portal.apiOrigin,
            path: "/api/auth/guest",
            body: [
                "platform": "ios",
                "bundleId": Self.bundleId,
                "deviceId": deviceId,
                "guestSecret": secret,
            ]
        )
        guard let token = reply["token"] as? String, !token.isEmpty,
              let user = reply["user"] as? [String: Any],
              let id = user["id"] as? String, !id.isEmpty else {
            throw URLError(.cannotParseResponse)
        }
        let verified = try await readCurrentAccount(portal: portal, token: token)
        guard verified.id == id, let approved = verified.approvedPortalURL else {
            detachPortal()
            return
        }
        try vault.saveSession(WheelCompassB464StoredSession(token: token, device: deviceId, owner: id, isGuest: verified.isGuest))
        sessionToken = token
        activeUserId = id
        isGuestSession = verified.isGuest
        activePortalURL = approved
    }

    private func readCurrentAccount(
        portal: WheelCompassB464PortalHost,
        token: String,
        deviceOverride: String? = nil
    ) async throws -> AccountSnapshot {
        let me = try await callRemote(
            portal.apiOrigin,
            path: "/api/auth/me",
            bearer: token,
            deviceOverride: deviceOverride
        )
        guard let user = me["user"] as? [String: Any],
              let id = user["id"] as? String, !id.isEmpty else {
            throw URLError(.cannotParseResponse)
        }
        let guestFlag = (user["isGuest"] as? Bool) ?? false
        let content = me["content"] as? [String: Any] ?? [:]
        let mode = content["mode"] as? String
        let surface = content["surface"] as? String
        let ratings = content["allowedContentRatings"] as? [String]
        var approved: URL?
        if (mode == "off" || mode == "hybrid"),
           surface == "b",
           ratings == ["sfw"],
           let raw = content["h5Url"] as? String,
           let parsed = URL(string: raw),
           WheelCompassB464PacketCodec.isAllowedPortalURL(parsed, origin: portal.portalURL) {
            approved = parsed
        }
        return AccountSnapshot(id: id, isGuest: guestFlag, approvedPortalURL: approved)
    }

    private func callRemote(
        _ origin: URL,
        path: String,
        body: [String: Any]? = nil,
        bearer: String? = nil,
        query: [URLQueryItem] = [],
        deviceOverride: String? = nil
    ) async throws -> [String: Any] {
        guard var comps = URLComponents(url: origin, resolvingAgainstBaseURL: false) else {
            throw URLError(.badURL)
        }
        comps.path = path
        comps.queryItems = query.isEmpty ? nil : query
        guard let url = comps.url, WheelCompassB464PacketCodec.sameOrigin(url, origin) else {
            throw URLError(.badURL)
        }
        var req = URLRequest(url: url)
        req.httpMethod = body == nil ? "GET" : "POST"
        req.setValue("ios", forHTTPHeaderField: "X-Client-Platform")
        req.setValue(Self.clientKey, forHTTPHeaderField: "X-Client-Id")
        req.setValue(Self.bundleId, forHTTPHeaderField: "X-Bundle-Id")
        req.setValue(versionName, forHTTPHeaderField: "X-Client-Version")
        req.setValue(buildNumber, forHTTPHeaderField: "X-Client-Build")
        req.setValue(deviceOverride ?? deviceId, forHTTPHeaderField: "X-Device-Id")
        if let bearer {
            req.setValue("Bearer " + bearer, forHTTPHeaderField: "Authorization")
        }
        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let (bytes, response) = try await urlSession.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard (200..<300).contains(http.statusCode) else {
            struct ErrEnvelope: Decodable { let success: Bool; let code: String }
            let parsed = try? JSONDecoder().decode(ErrEnvelope.self, from: bytes)
            throw RemoteError.rejected(http.statusCode, parsed?.success == false ? (parsed?.code ?? "") : "")
        }
        guard let envelope = try JSONSerialization.jsonObject(with: bytes) as? [String: Any],
              envelope["success"] as? Bool == true,
              let data = envelope["data"] as? [String: Any] else {
            throw URLError(.cannotParseResponse)
        }
        return data
    }
}

extension WheelCompassB464HubClient: WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandlerWithReply {
    private func isPermittedURL(_ webView: WKWebView?, _ url: URL?) -> Bool {
        guard let portal = activePortal, let webView,
              (webView === hostedWebView || webView === popupWebView),
              activePortalURL != nil, let url else {
            return false
        }
        if isCatalogOnlyMode {
            return WheelCompassB464PacketCodec.sameOrigin(url, portal.portalURL)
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
        if isCatalogOnlyMode && navigationAction.targetFrame == nil {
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
        guard !isCatalogOnlyMode, activePortal != nil, activePortalURL != nil,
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
