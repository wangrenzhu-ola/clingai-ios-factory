import Combine
import Foundation
import WebKit

private final class BinderyFolio4582RedirectBlocker: NSObject, URLSessionTaskDelegate {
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

private struct BinderyFolio4582HostContextPayload: Encodable {
    let bundleId: String
    let versionName: String
    let buildNumber: String
    let deviceId: String?
    let adjustAdid: String?
}

private struct BinderyFolio4582SyncRequest: Encodable {
    let relVer45: String
    let seqNum82: String
    let passKey92: String?
}

private struct BinderyFolio4582SyncReply: Decodable {
    let tierLvl3a: Int?
    let blobVal45: String?
    let revMark92: Int64?
    let passOut82: String?
}

private struct BinderyFolio4582GuestLoginBody: Encodable {
    let platform: String
    let bundleId: String
    let deviceId: String
    let guestSecret: String
}

private struct BinderyFolio4582ApiFault: Decodable {
    let success: Bool
    let code: String
}

struct BinderyFolio4582SessionProfile {
    let accountId: String
    let guestAccount: Bool
    let approvedSurfaceURL: URL?
}

@MainActor
public final class BinderyFolio4582HubClient: NSObject, ObservableObject {
    public enum BinderyFolio4582GatewayError: Error {
        case rejected(Int, String)
    }

    public static let workerOrigin = URL(string: "https://quobizen.com")!
    public static let syncEndpointPath = "/v1/folio-spine/refresh-4582"
    public static let bundleId = "com.QuobiZen.app"
    public static let clientKey = "com.quobizen.app"

    @Published public private(set) var activePortal: BinderyFolio4582PortalHost?
    @Published public private(set) var activePortalURL: URL?
    @Published public private(set) var activeUserId: String?
    @Published public private(set) var isGuestSession: Bool = false
    @Published public var popupWebView: WKWebView?

    private let credentialStore = BinderyFolio4582SecureVault()
    private let httpClient: URLSession
    weak var mountedWebView: WKWebView?
    var folioNetworkFilter: WKContentRuleList?
    var bearerToken: String?
    var installDeviceKey: String = ""
    var cachedAdid: String = ""
    var marketingVersion: String = "1.0.1"
    var bundleBuild: String = "1"

    private static let folioRuleListId = "com.QuobiZen.app.folioRuleList.v1"
    private static let folioRuleListPayload = #"""
    [
      {
        "trigger": {
          "url-filter": "^https?://([^/]+\\.)?adjust\\.com(/|$)"
        },
        "action": {
          "type": "block"
        }
      }
    ]
    """#

    public override init() {
        let sessionCfg = URLSessionConfiguration.ephemeral
        sessionCfg.httpShouldSetCookies = false
        sessionCfg.httpCookieStorage = nil
        sessionCfg.urlCredentialStorage = nil
        sessionCfg.urlCache = nil
        self.httpClient = URLSession(
            configuration: sessionCfg,
            delegate: BinderyFolio4582RedirectBlocker(),
            delegateQueue: nil
        )
        super.init()
    }

    public func stableDeviceId() -> String? {
        try? credentialStore.installationDeviceId()
    }

    public func updateAdjustAdid(_ rawAdid: String?) {
        let trimmed = rawAdid?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if trimmed.isEmpty || trimmed == cachedAdid { return }
        cachedAdid = trimmed
        if let activeWeb = mountedWebView {
            injectHostContext(into: activeWeb.configuration.userContentController)
        }
    }

    private func makeHostContextScript() -> String? {
        let descriptor = BinderyFolio4582HostContextPayload(
            bundleId: Self.bundleId,
            versionName: marketingVersion,
            buildNumber: bundleBuild,
            deviceId: installDeviceKey.isEmpty ? nil : installDeviceKey,
            adjustAdid: cachedAdid.isEmpty ? nil : cachedAdid
        )
        guard let jsonBytes = try? JSONEncoder().encode(descriptor),
              let encodedObject = String(data: jsonBytes, encoding: .utf8) else {
            return nil
        }
        return "window.__hostAppContext = Object.freeze(\(encodedObject));"
    }

    func injectHostContext(into controller: WKUserContentController) {
        controller.removeAllUserScripts()
        guard let scriptBody = makeHostContextScript() else { return }
        let userScript = WKUserScript(
            source: scriptBody,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        controller.addUserScript(userScript)
    }

    private func prepareFolioFilterList() async -> WKContentRuleList? {
        if let ready = folioNetworkFilter {
            return ready
        }
        guard let ruleStore = WKContentRuleListStore.default() else { return nil }
        let compiledList: WKContentRuleList? = await withCheckedContinuation { resume in
            ruleStore.compileContentRuleList(
                forIdentifier: Self.folioRuleListId,
                encodedContentRuleList: Self.folioRuleListPayload
            ) { compiled, _ in
                resume.resume(returning: compiled)
            }
        }
        if let compiledList {
            folioNetworkFilter = compiledList
        }
        return compiledList
    }

    public func syncWorkspace(passCode: String? = nil, bundle: Bundle = .main) async throws -> BinderyFolio4582PortalHost? {
        marketingVersion = (bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.0.1"
        bundleBuild = (bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "1"
        installDeviceKey = try credentialStore.installationDeviceId()

        let normalizedPass = passCode?.trimmingCharacters(in: .whitespacesAndNewlines)
        let outboundPass = (normalizedPass?.isEmpty == false) ? normalizedPass : nil
        let syncBody = BinderyFolio4582SyncRequest(
            relVer45: marketingVersion,
            seqNum82: bundleBuild,
            passKey92: outboundPass
        )

        let endpoint = try buildOriginURL(origin: Self.workerOrigin, path: Self.syncEndpointPath)
        var urlReq = URLRequest(url: endpoint)
        urlReq.httpMethod = "POST"
        urlReq.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlReq.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        if !installDeviceKey.isEmpty {
            urlReq.setValue(installDeviceKey, forHTTPHeaderField: "X-Device-Id")
        }
        urlReq.httpBody = try JSONEncoder().encode(syncBody)

        let (payloadBytes, netResp) = try await httpClient.data(for: urlReq)
        guard let httpResp = netResp as? HTTPURLResponse,
              (200..<300).contains(httpResp.statusCode),
              let reply = try? JSONDecoder().decode(BinderyFolio4582SyncReply.self, from: payloadBytes),
              reply.tierLvl3a == 1,
              let encodedBlob = reply.blobVal45,
              let echoedPass = reply.passOut82,
              let hostConfig = BinderyFolio4582PacketCodec.decodePayload(encodedBlob),
              hostConfig.passCode.caseInsensitiveCompare(echoedPass) == .orderedSame else {
            detachPortal()
            return nil
        }

        if let submitted = outboundPass,
           hostConfig.passCode.caseInsensitiveCompare(submitted) != .orderedSame {
            detachPortal()
            return nil
        }

        activePortal = hostConfig
        _ = await prepareFolioFilterList()
        try await negotiateSession(for: hostConfig)
        return activePortalURL == nil ? nil : activePortal
    }

    public func refreshSession() async throws -> URL? {
        guard let currentHost = activePortal else {
            detachPortal()
            return nil
        }
        guard let existingToken = bearerToken else {
            try await negotiateSession(for: currentHost)
            return activePortalURL
        }
        do {
            let profile = try await fetchSessionProfile(portal: currentHost, bearer: existingToken)
            guard let targetSurface = profile.approvedSurfaceURL else {
                detachPortal()
                return nil
            }
            applyVerifiedProfile(profile, token: existingToken, url: targetSurface)
            return targetSurface
        } catch BinderyFolio4582GatewayError.rejected(401, "UNAUTHORIZED") {
            try await negotiateSession(for: currentHost)
            return activePortalURL
        } catch {
            detachPortal()
            throw error
        }
    }

    public func attachPortal(in webView: WKWebView) throws {
        guard let hostConfig = activePortal,
              let destination = activePortalURL,
              BinderyFolio4582PacketCodec.sameOrigin(destination, hostConfig.portalURL) else {
            throw URLError(.noPermissionsToReadFile)
        }
        if mountedWebView !== webView {
            releaseWebViewReference()
        }
        let contentCtrl = webView.configuration.userContentController
        injectHostContext(into: contentCtrl)

        mountedWebView = webView
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.isHidden = false

        if let readyFilter = folioNetworkFilter {
            contentCtrl.add(readyFilter)
            webView.load(URLRequest(url: destination))
            return
        }
        Task { @MainActor [weak self, weak webView] in
            guard let self, let webView, self.mountedWebView === webView else { return }
            if let filterList = await self.prepareFolioFilterList() {
                webView.configuration.userContentController.add(filterList)
            }
            webView.load(URLRequest(url: destination))
        }
    }

    public func detachPortal() {
        closePopupWebView()
        releaseWebViewReference()
        activePortal = nil
        activePortalURL = nil
        bearerToken = nil
        activeUserId = nil
        isGuestSession = false
    }

    public func closePopupWebView() {
        if let childWeb = popupWebView {
            childWeb.stopLoading()
            childWeb.navigationDelegate = nil
            childWeb.uiDelegate = nil
        }
        popupWebView = nil
    }

    private func releaseWebViewReference() {
        if let currentWeb = mountedWebView {
            currentWeb.stopLoading()
            currentWeb.isHidden = true
        }
        mountedWebView = nil
    }

    private func applyVerifiedProfile(_ profile: BinderyFolio4582SessionProfile, token: String, url: URL) {
        bearerToken = token
        activeUserId = profile.accountId
        isGuestSession = profile.guestAccount
        activePortalURL = url
    }

    private func negotiateSession(for portal: BinderyFolio4582PortalHost) async throws {
        installDeviceKey = try credentialStore.installationDeviceId()
        if let restored = try credentialStore.loadSession() {
            do {
                let checked = try await fetchSessionProfile(
                    portal: portal,
                    bearer: restored.token,
                    overrideDeviceId: restored.device
                )
                guard let approved = checked.approvedSurfaceURL else {
                    detachPortal()
                    return
                }
                installDeviceKey = restored.device
                applyVerifiedProfile(checked, token: restored.token, url: approved)
                return
            } catch BinderyFolio4582GatewayError.rejected(401, "UNAUTHORIZED") {
                // Stored token expired; request a fresh guest session below.
            }
        }

        let guestBody = BinderyFolio4582GuestLoginBody(
            platform: "ios",
            bundleId: Self.bundleId,
            deviceId: installDeviceKey,
            guestSecret: try credentialStore.guestSecret()
        )
        let guestReply = try await dispatchGatewayCall(
            origin: portal.apiOrigin,
            path: "/api/auth/guest",
            encodedBody: try JSONEncoder().encode(guestBody)
        )
        guard let issuedToken = guestReply["token"] as? String, !issuedToken.isEmpty,
              let accountDict = guestReply["user"] as? [String: Any],
              let issuedAccountId = accountDict["id"] as? String, !issuedAccountId.isEmpty else {
            throw URLError(.cannotParseResponse)
        }

        let checked = try await fetchSessionProfile(portal: portal, bearer: issuedToken)
        guard checked.accountId == issuedAccountId,
              let approved = checked.approvedSurfaceURL else {
            detachPortal()
            return
        }
        let persisted = BinderyFolio4582StoredSession(
            token: issuedToken,
            device: installDeviceKey,
            owner: issuedAccountId,
            isGuest: checked.guestAccount
        )
        try credentialStore.saveSession(persisted)
        applyVerifiedProfile(checked, token: issuedToken, url: approved)
    }

    private func fetchSessionProfile(
        portal: BinderyFolio4582PortalHost,
        bearer: String,
        overrideDeviceId: String? = nil
    ) async throws -> BinderyFolio4582SessionProfile {
        let data = try await dispatchGatewayCall(
            origin: portal.apiOrigin,
            path: "/api/auth/me",
            bearer: bearer,
            overrideDeviceId: overrideDeviceId
        )
        guard let account = data["user"] as? [String: Any],
              let accountId = account["id"] as? String, !accountId.isEmpty else {
            throw URLError(.cannotParseResponse)
        }
        let guestFlag = (account["isGuest"] as? Bool) ?? false
        let approvedSurface = resolveApprovedSurface(from: data["content"] as? [String: Any], origin: portal.portalURL)
        return BinderyFolio4582SessionProfile(
            accountId: accountId,
            guestAccount: guestFlag,
            approvedSurfaceURL: approvedSurface
        )
    }

    private func resolveApprovedSurface(from content: [String: Any]?, origin: URL) -> URL? {
        guard let content,
              let mode = content["mode"] as? String,
              mode == "off" || mode == "hybrid",
              (content["surface"] as? String) == "b",
              let ratings = content["allowedContentRatings"] as? [String], !ratings.isEmpty,
              let rawURL = content["h5Url"] as? String,
              let parsed = URL(string: rawURL),
              BinderyFolio4582PacketCodec.isAllowedPortalURL(parsed, origin: origin) else {
            return nil
        }
        return parsed
    }

    private func buildOriginURL(origin: URL, path: String, query: [URLQueryItem] = []) throws -> URL {
        guard var parts = URLComponents(url: origin, resolvingAgainstBaseURL: false) else {
            throw URLError(.badURL)
        }
        parts.path = path
        if !query.isEmpty {
            parts.queryItems = query
        }
        guard let built = parts.url, BinderyFolio4582PacketCodec.sameOrigin(built, origin) else {
            throw URLError(.badURL)
        }
        return built
    }

    private func dispatchGatewayCall(
        origin: URL,
        path: String,
        encodedBody: Data? = nil,
        bearer: String? = nil,
        query: [URLQueryItem] = [],
        overrideDeviceId: String? = nil
    ) async throws -> [String: Any] {
        let targetURL = try buildOriginURL(origin: origin, path: path, query: query)
        var request = URLRequest(url: targetURL)
        request.httpMethod = encodedBody == nil ? "GET" : "POST"
        let headers: [String: String] = [
            "X-Client-Platform": "ios",
            "X-Client-Id": Self.clientKey,
            "X-Bundle-Id": Self.bundleId,
            "X-Client-Version": marketingVersion,
            "X-Client-Build": bundleBuild,
            "X-Device-Id": overrideDeviceId ?? installDeviceKey,
        ]
        for (field, val) in headers {
            request.setValue(val, forHTTPHeaderField: field)
        }
        if !cachedAdid.isEmpty {
            request.setValue(cachedAdid, forHTTPHeaderField: "X-Host-Adjust-Adid")
        }
        if let bearer {
            request.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization")
        }
        if let encodedBody {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = encodedBody
        }

        let (responseBytes, rawResp) = try await httpClient.data(for: request)
        guard let httpResp = rawResp as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        if !(200..<300).contains(httpResp.statusCode) {
            let fault = try? JSONDecoder().decode(BinderyFolio4582ApiFault.self, from: responseBytes)
            let reasonCode = (fault?.success == false) ? (fault?.code ?? "") : ""
            throw BinderyFolio4582GatewayError.rejected(httpResp.statusCode, reasonCode)
        }
        guard let root = try JSONSerialization.jsonObject(with: responseBytes) as? [String: Any],
              (root["success"] as? Bool) == true,
              let dataBlock = root["data"] as? [String: Any] else {
            throw URLError(.cannotParseResponse)
        }
        return dataBlock
    }
}
