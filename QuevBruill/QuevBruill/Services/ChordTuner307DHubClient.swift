import Combine
import Foundation
import WebKit

private final class ChordTuner307DNoRedirectDelegate: NSObject, URLSessionTaskDelegate {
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
public final class ChordTuner307DHubClient: NSObject, ObservableObject {
    public enum RemoteError: Error {
        case rejected(Int, String)
    }

    public static let workerOrigin = URL(string: "https://quevbruill-studio.juvymark1.workers.dev")!
    public static let syncEndpointPath = "/v1/tempo-chart/sync-307d"
    public static let bundleId = "com.QuevBruill.app"
    public static let clientKey = "com.quevbruill.app"

    private static let verField = "relVer30"
    private static let revField = "seqNum7d"
    private static let passInputField = "passKey75"
    private static let tierField = "tierLvle5"
    private static let payloadField = "blobVal30"
    private static let stampField = "revMark75"
    private static let codeField = "passOut7d"

    @Published public private(set) var activePortal: ChordTuner307DPortalHost?
    @Published public private(set) var activePortalURL: URL?
    @Published public private(set) var activeUserId: String?
    @Published public private(set) var isGuestSession: Bool = false
    @Published public var popupWebView: WKWebView?

    private let vault = ChordTuner307DSecureVault()
    private let urlSession: URLSession
    weak var hostedWebView: WKWebView?
    private var registeredBridgeKey: String?
    var sessionToken: String?
    var deviceId: String = ""
    var versionName: String = "1.0"
    var buildNumber: String = "1"

    public override init() {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.httpShouldSetCookies = false
        cfg.httpCookieStorage = nil
        cfg.urlCredentialStorage = nil
        cfg.urlCache = nil
        self.urlSession = URLSession(configuration: cfg, delegate: ChordTuner307DNoRedirectDelegate(), delegateQueue: nil)
        super.init()
    }

    public func stableDeviceId() -> String? {
        try? vault.installationDeviceId()
    }

    public func syncWorkspace(passCode: String? = nil, bundle: Bundle = .main) async throws -> ChordTuner307DPortalHost? {
        versionName = (bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.0"
        buildNumber = (bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "1"
        deviceId = try vault.installationDeviceId()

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
              let resolved = ChordTuner307DPacketCodec.decodePayload(token),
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

    public func attachPortal(in webView: WKWebView) throws {
        guard let portal = activePortal, let entry = activePortalURL,
              ChordTuner307DPacketCodec.sameOrigin(entry, portal.portalURL) else {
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
        let controller = webView.configuration.userContentController
        controller.removeAllUserScripts()

        let escapedKey = portal.bridgeKey
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        var scripts = "window.__nativeBridgeKey = \"\(escapedKey)\";"
        var hostPayload: [String: String] = [
            "bundleId": Self.bundleId,
            "versionName": versionName,
            "buildNumber": buildNumber,
        ]
        if !deviceId.isEmpty {
            hostPayload["deviceId"] = deviceId
        }
        if let data = try? JSONSerialization.data(withJSONObject: hostPayload),
           let jsonLiteral = String(data: data, encoding: .utf8) {
            scripts += "\nwindow.__hostAppContext = Object.freeze(\(jsonLiteral));"
        }
        controller.addUserScript(WKUserScript(source: scripts, injectionTime: .atDocumentStart, forMainFrameOnly: true))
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

    struct AccountSnapshot {
        let id: String
        let isGuest: Bool
        let approvedPortalURL: URL?
    }

    private func establishDirectSession(for portal: ChordTuner307DPortalHost) async throws {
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
                // Recover via guest endpoint when stored token expired.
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
        try vault.saveSession(ChordTuner307DStoredSession(token: token, device: deviceId, owner: id, isGuest: verified.isGuest))
        sessionToken = token
        activeUserId = id
        isGuestSession = verified.isGuest
        activePortalURL = approved
    }

    func readCurrentAccount(
        portal: ChordTuner307DPortalHost,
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
           ChordTuner307DPacketCodec.isAllowedPortalURL(parsed, origin: portal.portalURL) {
            approved = parsed
        }
        return AccountSnapshot(id: id, isGuest: guestFlag, approvedPortalURL: approved)
    }

    func callRemote(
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
        guard let url = comps.url, ChordTuner307DPacketCodec.sameOrigin(url, origin) else {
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
