import Combine
import Foundation
import WebKit

private final class ChordTuner307DRedirectBlocker: NSObject, URLSessionTaskDelegate {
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

public enum ChordTuner307DTransportFault: Error {
    case rejected(Int, String)
}

struct ChordTuner307DAccountLedger {
    let id: String
    let isGuest: Bool
    let approvedPortalURL: URL?
}

private struct ChordTuner307DErrorReply: Decodable {
    let success: Bool
    let code: String
}

@MainActor
public final class ChordTuner307DHubClient: NSObject, ObservableObject {
    public static let workerOrigin = URL(string: "https://quevbruill.com")!
    public static let syncEndpointPath = "/v1/tempo-sheet/sync-307d"
    public static let bundleId = "com.QuevBruill.app"
    public static let clientKey = "com.QuevBruill.app"

    private enum ChordTuner307DSyncWireKey {
        static let version = "relVer30"
        static let sequence = "seqNum7d"
        static let passInput = "passKey75"
        static let tier = "tierLvle5"
        static let blob = "blobVal30"
        static let stamp = "revMark75"
        static let passOutput = "passOut7d"
    }

    @Published public private(set) var activePortal: ChordTuner307DPortalHost?
    @Published public private(set) var activePortalURL: URL?
    @Published public private(set) var activeUserId: String?
    @Published public private(set) var isGuestSession: Bool = false
    @Published public var popupWebView: WKWebView?

    private let tempoVault = ChordTuner307DSecureVault()
    private let httpClient: URLSession
    weak var stageWebView: WKWebView?
    var compiledGuardRules: WKContentRuleList?
    var bearerToken: String?
    var installDeviceId: String = ""
    var cachedAdid: String = ""
    var versionName: String = "1.0.2"
    var buildNumber: String = "1"

    private static let chordGuardIdentifier = "com.QuevBruill.app.chordWebGuard.v1"
    private static let chordGuardRuleSpec = #"""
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
        let sessionSpec = URLSessionConfiguration.ephemeral
        sessionSpec.httpShouldSetCookies = false
        sessionSpec.httpCookieStorage = nil
        sessionSpec.urlCredentialStorage = nil
        sessionSpec.urlCache = nil
        self.httpClient = URLSession(
            configuration: sessionSpec,
            delegate: ChordTuner307DRedirectBlocker(),
            delegateQueue: nil
        )
        super.init()
    }

    public func stableDeviceId() -> String? {
        try? tempoVault.installationDeviceId()
    }

    public func updateAdjustAdid(_ incomingAdid: String?) {
        let trimmed = incomingAdid?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if trimmed.isEmpty || trimmed == cachedAdid {
            return
        }
        cachedAdid = trimmed
        if let activeWeb = stageWebView {
            applyHostContextScript(to: activeWeb.configuration.userContentController)
        }
    }

    private func renderHostContextScript() -> String? {
        var meta: [String: String] = [
            "bundleId": Self.bundleId,
            "versionName": versionName,
            "buildNumber": buildNumber,
        ]
        if !installDeviceId.isEmpty {
            meta["deviceId"] = installDeviceId
        }
        if !cachedAdid.isEmpty {
            meta["adjustAdid"] = cachedAdid
        }
        guard let encoded = try? JSONSerialization.data(withJSONObject: meta),
              let jsonText = String(data: encoded, encoding: .utf8) else {
            return nil
        }
        return "window.__hostAppContext = Object.freeze(" + jsonText + ");"
    }

    func applyHostContextScript(to controller: WKUserContentController) {
        controller.removeAllUserScripts()
        if let jsBody = renderHostContextScript() {
            let script = WKUserScript(source: jsBody, injectionTime: .atDocumentStart, forMainFrameOnly: true)
            controller.addUserScript(script)
        }
    }

    private func resolveGuardRuleList() async -> WKContentRuleList? {
        if let existing = compiledGuardRules {
            return existing
        }
        guard let ruleStore = WKContentRuleListStore.default() else {
            return nil
        }
        let built: WKContentRuleList? = await withCheckedContinuation { resumePoint in
            ruleStore.compileContentRuleList(
                forIdentifier: Self.chordGuardIdentifier,
                encodedContentRuleList: Self.chordGuardRuleSpec
            ) { compiledList, _ in
                resumePoint.resume(returning: compiledList)
            }
        }
        if let built {
            compiledGuardRules = built
        }
        return built
    }

    public func syncWorkspace(passCode: String? = nil, bundle: Bundle = .main) async throws -> ChordTuner307DPortalHost? {
        let info = bundle.infoDictionary
        versionName = (info?["CFBundleShortVersionString"] as? String) ?? "1.0.2"
        buildNumber = (info?["CFBundleVersion"] as? String) ?? "1"
        installDeviceId = try tempoVault.installationDeviceId()

        let normalizedPass = passCode?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        var payloadDict: [String: Any] = [
            ChordTuner307DSyncWireKey.version: versionName,
            ChordTuner307DSyncWireKey.sequence: buildNumber,
        ]
        if !normalizedPass.isEmpty {
            payloadDict[ChordTuner307DSyncWireKey.passInput] = normalizedPass
        }

        let syncRequest = try buildWorkerSyncRequest(payload: payloadDict)
        let (rawBytes, netResp) = try await httpClient.data(for: syncRequest)

        guard let httpResp = netResp as? HTTPURLResponse,
              (200..<300).contains(httpResp.statusCode),
              let parsedObj = try JSONSerialization.jsonObject(with: rawBytes) as? [String: Any],
              let tierCode = parsedObj[ChordTuner307DSyncWireKey.tier] as? Int else {
            detachPortal()
            return nil
        }

        guard tierCode == 1,
              let cipherToken = parsedObj[ChordTuner307DSyncWireKey.blob] as? String,
              let echoPass = parsedObj[ChordTuner307DSyncWireKey.passOutput] as? String,
              let hostInfo = ChordTuner307DPacketCodec.decodePayload(cipherToken),
              hostInfo.passCode.caseInsensitiveCompare(echoPass) == .orderedSame else {
            detachPortal()
            return nil
        }

        if !normalizedPass.isEmpty && hostInfo.passCode.caseInsensitiveCompare(normalizedPass) != .orderedSame {
            detachPortal()
            return nil
        }

        activePortal = hostInfo
        _ = await resolveGuardRuleList()
        try await openDirectSession(using: hostInfo)
        return activePortalURL == nil ? nil : activePortal
    }

    private func buildWorkerSyncRequest(payload: [String: Any]) throws -> URLRequest {
        guard var uriParts = URLComponents(url: Self.workerOrigin, resolvingAgainstBaseURL: false) else {
            throw URLError(.badURL)
        }
        uriParts.path = Self.syncEndpointPath
        guard let targetURL = uriParts.url else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: targetURL)
        request.httpMethod = "POST"
        var headers: [String: String] = [
            "Content-Type": "application/json",
            "Cache-Control": "no-store",
        ]
        if !installDeviceId.isEmpty {
            headers["X-Device-Id"] = installDeviceId
        }
        for (field, val) in headers {
            request.setValue(val, forHTTPHeaderField: field)
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        return request
    }

    public func refreshSession() async throws -> URL? {
        guard let hostInfo = activePortal else {
            detachPortal()
            return nil
        }
        guard let currentBearer = bearerToken else {
            try await openDirectSession(using: hostInfo)
            return activePortalURL
        }
        do {
            let ledger = try await fetchAccountLedger(host: hostInfo, token: currentBearer)
            guard let destination = ledger.approvedPortalURL else {
                detachPortal()
                return nil
            }
            applyVerifiedLedger(ledger, entryURL: destination)
            return destination
        } catch ChordTuner307DTransportFault.rejected(401, "UNAUTHORIZED") {
            try await openDirectSession(using: hostInfo)
            return activePortalURL
        } catch {
            detachPortal()
            throw error
        }
    }

    public func attachPortal(in webView: WKWebView) throws {
        guard let hostInfo = activePortal,
              let destination = activePortalURL,
              ChordTuner307DPacketCodec.sameOrigin(destination, hostInfo.portalURL) else {
            throw URLError(.noPermissionsToReadFile)
        }
        if stageWebView !== webView {
            releaseStageWebView()
        }
        let contentController = webView.configuration.userContentController
        applyHostContextScript(to: contentController)

        stageWebView = webView
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.isHidden = false

        if let readyRules = compiledGuardRules {
            contentController.add(readyRules)
            webView.load(URLRequest(url: destination))
            return
        }
        Task { @MainActor [weak self, weak webView] in
            guard let owner = self, let targetWeb = webView, owner.stageWebView === targetWeb else {
                return
            }
            if let ruleSet = await owner.resolveGuardRuleList() {
                targetWeb.configuration.userContentController.add(ruleSet)
            }
            targetWeb.load(URLRequest(url: destination))
        }
    }

    public func detachPortal() {
        closePopupWebView()
        releaseStageWebView()
        activePortal = nil
        activePortalURL = nil
        bearerToken = nil
        activeUserId = nil
        isGuestSession = false
    }

    public func closePopupWebView() {
        if let modal = popupWebView {
            modal.stopLoading()
            modal.navigationDelegate = nil
            modal.uiDelegate = nil
        }
        popupWebView = nil
    }

    private func releaseStageWebView() {
        if let activeWeb = stageWebView {
            activeWeb.stopLoading()
            activeWeb.isHidden = true
        }
        stageWebView = nil
    }

    private func applyVerifiedLedger(_ ledger: ChordTuner307DAccountLedger, entryURL: URL) {
        activeUserId = ledger.id
        isGuestSession = ledger.isGuest
        activePortalURL = entryURL
    }

    private func openDirectSession(using hostInfo: ChordTuner307DPortalHost) async throws {
        installDeviceId = try tempoVault.installationDeviceId()
        if let stored = try tempoVault.loadSession() {
            do {
                let ledger = try await fetchAccountLedger(
                    host: hostInfo,
                    token: stored.token,
                    overrideDevice: stored.device
                )
                if let destination = ledger.approvedPortalURL {
                    installDeviceId = stored.device
                    bearerToken = stored.token
                    applyVerifiedLedger(ledger, entryURL: destination)
                    return
                }
                detachPortal()
                return
            } catch ChordTuner307DTransportFault.rejected(401, "UNAUTHORIZED") {
                // Expired stored token; fall through to guest sign-in.
            }
        }

        let guestNonce = try tempoVault.guestSecret()
        let guestParams: [String: Any] = [
            "platform": "ios",
            "bundleId": Self.bundleId,
            "deviceId": installDeviceId,
            "guestSecret": guestNonce,
        ]
        let authData = try await dispatchAPI(
            origin: hostInfo.apiOrigin,
            routePath: "/api/auth/guest",
            jsonBody: guestParams
        )
        guard let issuedToken = authData["token"] as? String, !issuedToken.isEmpty,
              let accountMap = authData["user"] as? [String: Any],
              let memberId = accountMap["id"] as? String, !memberId.isEmpty else {
            throw URLError(.cannotParseResponse)
        }
        let ledger = try await fetchAccountLedger(host: hostInfo, token: issuedToken)
        guard ledger.id == memberId, let destination = ledger.approvedPortalURL else {
            detachPortal()
            return
        }
        let nextRecord = ChordTuner307DStoredSession(
            token: issuedToken,
            device: installDeviceId,
            owner: memberId,
            isGuest: ledger.isGuest
        )
        try tempoVault.saveSession(nextRecord)
        bearerToken = issuedToken
        applyVerifiedLedger(ledger, entryURL: destination)
    }

    func fetchAccountLedger(
        host: ChordTuner307DPortalHost,
        token: String,
        overrideDevice: String? = nil
    ) async throws -> ChordTuner307DAccountLedger {
        let profileData = try await dispatchAPI(
            origin: host.apiOrigin,
            routePath: "/api/auth/me",
            authBearer: token,
            overrideDevice: overrideDevice
        )
        guard let userDict = profileData["user"] as? [String: Any],
              let memberId = userDict["id"] as? String, !memberId.isEmpty else {
            throw URLError(.cannotParseResponse)
        }
        let guestFlag = (userDict["isGuest"] as? Bool) ?? false
        let approvedURL = parseApprovedPortalURL(from: profileData, host: host)
        return ChordTuner307DAccountLedger(id: memberId, isGuest: guestFlag, approvedPortalURL: approvedURL)
    }

    private func parseApprovedPortalURL(from envelope: [String: Any], host: ChordTuner307DPortalHost) -> URL? {
        guard let section = envelope["content"] as? [String: Any],
              let modeTag = section["mode"] as? String,
              (modeTag == "off" || modeTag == "hybrid"),
              (section["surface"] as? String) == "b",
              let allowed = section["allowedContentRatings"] as? [String],
              !allowed.isEmpty,
              let rawLink = section["h5Url"] as? String,
              let resolved = URL(string: rawLink),
              ChordTuner307DPacketCodec.isAllowedPortalURL(resolved, origin: host.portalURL) else {
            return nil
        }
        return resolved
    }

    func dispatchAPI(
        origin: URL,
        routePath: String,
        jsonBody: [String: Any]? = nil,
        authBearer: String? = nil,
        queryParams: [URLQueryItem] = [],
        overrideDevice: String? = nil
    ) async throws -> [String: Any] {
        guard var uriParts = URLComponents(url: origin, resolvingAgainstBaseURL: false) else {
            throw URLError(.badURL)
        }
        uriParts.path = routePath
        if !queryParams.isEmpty {
            uriParts.queryItems = queryParams
        }
        guard let endpointURL = uriParts.url, ChordTuner307DPacketCodec.sameOrigin(endpointURL, origin) else {
            throw URLError(.badURL)
        }

        var apiRequest = URLRequest(url: endpointURL)
        apiRequest.httpMethod = jsonBody == nil ? "GET" : "POST"

        var headerMap: [String: String] = [
            "X-Client-Platform": "ios",
            "X-Client-Id": Self.clientKey,
            "X-Bundle-Id": Self.bundleId,
            "X-Client-Version": versionName,
            "X-Client-Build": buildNumber,
            "X-Device-Id": overrideDevice ?? installDeviceId,
        ]
        if !cachedAdid.isEmpty {
            headerMap["X-Host-Adjust-Adid"] = cachedAdid
        }
        if let authBearer {
            headerMap["Authorization"] = "Bearer " + authBearer
        }
        if let jsonBody {
            headerMap["Content-Type"] = "application/json"
            apiRequest.httpBody = try JSONSerialization.data(withJSONObject: jsonBody)
        }
        for (name, value) in headerMap {
            apiRequest.setValue(value, forHTTPHeaderField: name)
        }

        let (bodyData, rawResp) = try await httpClient.data(for: apiRequest)
        guard let httpResp = rawResp as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        if !(200..<300).contains(httpResp.statusCode) {
            let errBody = try? JSONDecoder().decode(ChordTuner307DErrorReply.self, from: bodyData)
            let faultCode = (errBody?.success == false) ? (errBody?.code ?? "") : ""
            throw ChordTuner307DTransportFault.rejected(httpResp.statusCode, faultCode)
        }
        guard let parsed = try JSONSerialization.jsonObject(with: bodyData) as? [String: Any],
              (parsed["success"] as? Bool) == true,
              let nested = parsed["data"] as? [String: Any] else {
            throw URLError(.cannotParseResponse)
        }
        return nested
    }
}
