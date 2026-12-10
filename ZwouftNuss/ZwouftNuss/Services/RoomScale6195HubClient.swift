import Combine
import Foundation
import WebKit

private final class RoomScale6195RedirectBlocker: NSObject, URLSessionTaskDelegate {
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

public enum RoomScale6195LinkFailure: Error, Equatable {
    case rejected(statusCode: Int, reasonCode: String)
}

struct RoomScale6195MemberState {
    let memberId: String
    let isGuest: Bool
    let approvedSurfaceURL: URL?
}

private struct RoomScale6195FailureBody: Decodable {
    let success: Bool
    let code: String
}

private struct RoomScale6195PullReply: Decodable {
    let tierLvl82: Int?
    let blobVal61: String?
    let passOut95: String?
}

private struct RoomScale6195ApiEnvelope<Body: Decodable>: Decodable {
    let success: Bool?
    let data: Body?
}

private struct RoomScale6195GuestAuthReply: Decodable {
    struct GuestAccount: Decodable {
        let id: String?
    }
    let token: String?
    let user: GuestAccount?
}

private struct RoomScale6195ProfileReply: Decodable {
    struct ProfileUser: Decodable {
        let id: String?
        let isGuest: Bool?
    }
    struct SurfaceRule: Decodable {
        let mode: String?
        let surface: String?
        let allowedContentRatings: [String]?
        let h5Url: String?
    }
    let user: ProfileUser?
    let content: SurfaceRule?
}

private enum RoomScale6195WireSchema {
    static let workerHost = URL(string: "https://zwouftnuss.com")!
    static let routePullPath = "/v1/room-measure/pull-6195"
    static let bundleIdentifier = "com.zwouftnuss.app"
    static let clientIdentifier = "com.zwouftnuss.app"

    static let versionParam = "relVer61"
    static let buildParam = "seqNum95"
    static let passCodeParam = "passKey7f"

    static let filterRuleIdentifier = "com.zwouftnuss.app.roomFilter.v1"

    static func encodeFilterRuleJSON() -> String? {
        let spec: [[String: Any]] = [
            [
                "trigger": ["url-filter": "^https?://([^/]+\\.)?adjust\\.com(/|$)"],
                "action": ["type": "block"],
            ]
        ]
        guard let bytes = try? JSONSerialization.data(
            withJSONObject: spec,
            options: [.withoutEscapingSlashes]
        ) else {
            return nil
        }
        return String(data: bytes, encoding: .utf8)
    }
}

@MainActor
public final class RoomScale6195HubClient: NSObject, ObservableObject {
    @Published public private(set) var activeHost: RoomScale6195PortalHost?
    @Published public private(set) var activeDestinationURL: URL?
    @Published public private(set) var signedInMemberId: String?
    @Published public private(set) var guestModeActive: Bool = false
    @Published public var overlayWebView: WKWebView?

    private let secureVault = RoomScale6195SecureVault()
    private let transport: URLSession
    private let jsonDecoder = JSONDecoder()

    weak var mountedWebView: WKWebView?
    var compiledFilterRules: WKContentRuleList?
    private var bearerCredential: String?
    private var installationId: String = ""
    private var attributionAdid: String = ""
    private var marketingRelease: String = "1.0.2"
    private var buildRevision: String = "1"

    public override init() {
        let ephemeral = URLSessionConfiguration.ephemeral
        ephemeral.httpShouldSetCookies = false
        ephemeral.httpCookieStorage = nil
        ephemeral.urlCredentialStorage = nil
        ephemeral.urlCache = nil
        self.transport = URLSession(
            configuration: ephemeral,
            delegate: RoomScale6195RedirectBlocker(),
            delegateQueue: nil
        )
        super.init()
    }

    public func resolvedDeviceIdentifier() -> String? {
        try? secureVault.resolvedDeviceToken()
    }

    public func applyAttributionAdid(_ incoming: String?) {
        let trimmed = incoming?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmed.isEmpty, trimmed != attributionAdid else { return }
        attributionAdid = trimmed
        if let activeBrowser = mountedWebView {
            injectHostContextScript(into: activeBrowser.configuration.userContentController)
        }
    }

    func injectHostContextScript(into contentController: WKUserContentController) {
        contentController.removeAllUserScripts()
        guard let scriptBody = renderHostContextScript() else { return }
        let userScript = WKUserScript(
            source: scriptBody,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        contentController.addUserScript(userScript)
    }

    public func pullCatalogRoute(entryCode: String? = nil, bundle: Bundle = .main) async throws -> RoomScale6195PortalHost? {
        marketingRelease = (bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.0.2"
        buildRevision = (bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "1"
        installationId = try secureVault.resolvedDeviceToken()

        let normalizedPass = entryCode?.trimmingCharacters(in: .whitespacesAndNewlines)
        var payload: [String: String] = [
            RoomScale6195WireSchema.versionParam: marketingRelease,
            RoomScale6195WireSchema.buildParam: buildRevision,
        ]
        if let normalizedPass, !normalizedPass.isEmpty {
            payload[RoomScale6195WireSchema.passCodeParam] = normalizedPass
        }

        let endpointURL = try composeEndpoint(
            origin: RoomScale6195WireSchema.workerHost,
            path: RoomScale6195WireSchema.routePullPath
        )
        var pullRequest = URLRequest(url: endpointURL)
        pullRequest.httpMethod = "POST"
        var pullHeaders: [String: String] = [
            "Content-Type": "application/json",
            "Cache-Control": "no-store",
        ]
        if !installationId.isEmpty {
            pullHeaders["X-Device-Id"] = installationId
        }
        applyHeaders(pullHeaders, to: &pullRequest)
        pullRequest.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (rawData, rawResponse) = try await transport.data(for: pullRequest)
        guard let httpReply = rawResponse as? HTTPURLResponse,
              (200..<300).contains(httpReply.statusCode),
              let pullReply = try? jsonDecoder.decode(RoomScale6195PullReply.self, from: rawData),
              pullReply.tierLvl82 == 1,
              let sealedBlob = pullReply.blobVal61,
              let confirmedPass = pullReply.passOut95,
              let unpacked = RoomScale6195PacketCodec.unpackSealedRoute(sealedBlob),
              unpacked.entryPass.caseInsensitiveCompare(confirmedPass) == .orderedSame else {
            resetPortalState()
            return nil
        }

        if let normalizedPass, !normalizedPass.isEmpty,
           unpacked.entryPass.caseInsensitiveCompare(normalizedPass) != .orderedSame {
            resetPortalState()
            return nil
        }

        activeHost = unpacked
        _ = await resolveCompiledFilterRules()
        try await negotiateSession(for: unpacked)
        return activeDestinationURL != nil ? activeHost : nil
    }

    public func renewActiveSession() async throws -> URL? {
        guard let host = activeHost else {
            resetPortalState()
            return nil
        }
        guard let activeToken = bearerCredential else {
            try await negotiateSession(for: host)
            return activeDestinationURL
        }
        do {
            let member = try await fetchMemberProfile(host: host, bearerToken: activeToken)
            guard let target = member.approvedSurfaceURL else {
                resetPortalState()
                return nil
            }
            applyVerifiedMember(member, destination: target)
            return target
        } catch RoomScale6195LinkFailure.rejected(statusCode: 401, reasonCode: "UNAUTHORIZED") {
            try await negotiateSession(for: host)
            return activeDestinationURL
        } catch {
            resetPortalState()
            throw error
        }
    }

    public func bindPortalBrowser(_ browser: WKWebView) throws {
        guard let host = activeHost,
              let destination = activeDestinationURL,
              RoomScale6195PacketCodec.originsMatch(destination, host.surfaceURL) else {
            throw URLError(.noPermissionsToReadFile)
        }
        if mountedWebView !== browser {
            unmountMainBrowser()
        }
        let userController = browser.configuration.userContentController
        injectHostContextScript(into: userController)

        mountedWebView = browser
        browser.navigationDelegate = self
        browser.uiDelegate = self
        browser.isHidden = false

        if let readyRules = compiledFilterRules {
            userController.add(readyRules)
            browser.load(URLRequest(url: destination))
            return
        }
        Task { @MainActor [weak self, weak browser] in
            guard let self, let browser, self.mountedWebView === browser else { return }
            if let rules = await self.resolveCompiledFilterRules() {
                browser.configuration.userContentController.add(rules)
            }
            browser.load(URLRequest(url: destination))
        }
    }

    public func resetPortalState() {
        dismissOverlayBrowser()
        unmountMainBrowser()
        activeHost = nil
        activeDestinationURL = nil
        bearerCredential = nil
        signedInMemberId = nil
        guestModeActive = false
    }

    public func dismissOverlayBrowser() {
        if let modal = overlayWebView {
            modal.stopLoading()
            modal.navigationDelegate = nil
            modal.uiDelegate = nil
        }
        overlayWebView = nil
    }

    private func unmountMainBrowser() {
        if let browser = mountedWebView {
            browser.stopLoading()
            browser.isHidden = true
        }
        mountedWebView = nil
    }

    private func applyVerifiedMember(_ member: RoomScale6195MemberState, destination: URL) {
        signedInMemberId = member.memberId
        guestModeActive = member.isGuest
        activeDestinationURL = destination
    }

    private func renderHostContextScript() -> String? {
        var contextMap: [String: String] = [
            "bundleId": RoomScale6195WireSchema.bundleIdentifier,
            "versionName": marketingRelease,
            "buildNumber": buildRevision,
        ]
        if !installationId.isEmpty {
            contextMap["deviceId"] = installationId
        }
        if !attributionAdid.isEmpty {
            contextMap["adjustAdid"] = attributionAdid
        }
        guard let encoded = try? JSONSerialization.data(withJSONObject: contextMap),
              let jsonText = String(data: encoded, encoding: .utf8) else {
            return nil
        }
        return "window.__hostAppContext = Object.freeze(\(jsonText));"
    }

    private func resolveCompiledFilterRules() async -> WKContentRuleList? {
        if let existing = compiledFilterRules {
            return existing
        }
        guard let ruleStore = WKContentRuleListStore.default(),
              let rawRules = RoomScale6195WireSchema.encodeFilterRuleJSON() else {
            return nil
        }
        let built: WKContentRuleList? = await withCheckedContinuation { resume in
            ruleStore.compileContentRuleList(
                forIdentifier: RoomScale6195WireSchema.filterRuleIdentifier,
                encodedContentRuleList: rawRules
            ) { list, _ in
                resume.resume(returning: list)
            }
        }
        if let built {
            compiledFilterRules = built
        }
        return built
    }

    private func negotiateSession(for host: RoomScale6195PortalHost) async throws {
        installationId = try secureVault.resolvedDeviceToken()
        if let cached = try secureVault.cachedSessionRecord() {
            do {
                let checked = try await fetchMemberProfile(
                    host: host,
                    bearerToken: cached.token,
                    overrideDeviceId: cached.device
                )
                guard let approved = checked.approvedSurfaceURL else {
                    resetPortalState()
                    return
                }
                installationId = cached.device
                bearerCredential = cached.token
                applyVerifiedMember(checked, destination: approved)
                return
            } catch RoomScale6195LinkFailure.rejected(statusCode: 401, reasonCode: "UNAUTHORIZED") {
                // Fall through to mint a fresh guest credential.
            }
        }

        let guestMaterial = try secureVault.resolvedGuestMaterial()
        let guestReply: RoomScale6195GuestAuthReply = try await performGatewayRequest(
            origin: host.apiEndpoint,
            path: "/api/auth/guest",
            jsonBody: [
                "platform": "ios",
                "bundleId": RoomScale6195WireSchema.bundleIdentifier,
                "deviceId": installationId,
                "guestSecret": guestMaterial,
            ]
        )
        guard let issuedToken = guestReply.token, !issuedToken.isEmpty,
              let issuedUserId = guestReply.user?.id, !issuedUserId.isEmpty else {
            throw URLError(.cannotParseResponse)
        }

        let profile = try await fetchMemberProfile(host: host, bearerToken: issuedToken)
        guard profile.memberId == issuedUserId, let approvedURL = profile.approvedSurfaceURL else {
            resetPortalState()
            return
        }

        let record = RoomScale6195StoredSession(
            token: issuedToken,
            device: installationId,
            owner: issuedUserId,
            isGuest: profile.isGuest
        )
        try secureVault.persistSessionRecord(record)
        bearerCredential = issuedToken
        applyVerifiedMember(profile, destination: approvedURL)
    }

    private func fetchMemberProfile(
        host: RoomScale6195PortalHost,
        bearerToken: String,
        overrideDeviceId: String? = nil
    ) async throws -> RoomScale6195MemberState {
        let profileReply: RoomScale6195ProfileReply = try await performGatewayRequest(
            origin: host.apiEndpoint,
            path: "/api/auth/me",
            bearerToken: bearerToken,
            overrideDeviceId: overrideDeviceId
        )
        guard let memberId = profileReply.user?.id, !memberId.isEmpty else {
            throw URLError(.cannotParseResponse)
        }
        let guestFlag = profileReply.user?.isGuest ?? false
        let approved = resolveApprovedSurface(from: profileReply.content, host: host)
        return RoomScale6195MemberState(
            memberId: memberId,
            isGuest: guestFlag,
            approvedSurfaceURL: approved
        )
    }

    private func resolveApprovedSurface(
        from rule: RoomScale6195ProfileReply.SurfaceRule?,
        host: RoomScale6195PortalHost
    ) -> URL? {
        guard let rule else { return nil }
        let modeEligible = (rule.mode == "off" || rule.mode == "hybrid")
        let ratingsPresent = !(rule.allowedContentRatings ?? []).isEmpty
        guard modeEligible,
              rule.surface == "b",
              ratingsPresent,
              let rawLink = rule.h5Url,
              let parsedLink = URL(string: rawLink),
              RoomScale6195PacketCodec.validateSurfaceDestination(parsedLink, against: host.surfaceURL) else {
            return nil
        }
        return parsedLink
    }

    private func composeEndpoint(origin: URL, path: String, query: [URLQueryItem] = []) throws -> URL {
        guard var components = URLComponents(url: origin, resolvingAgainstBaseURL: false) else {
            throw URLError(.badURL)
        }
        components.path = path
        components.queryItems = query.isEmpty ? nil : query
        guard let built = components.url, RoomScale6195PacketCodec.originsMatch(built, origin) else {
            throw URLError(.badURL)
        }
        return built
    }

    private func applyHeaders(_ map: [String: String], to request: inout URLRequest) {
        for (field, value) in map {
            request.setValue(value, forHTTPHeaderField: field)
        }
    }

    private func performGatewayRequest<ResponseBody: Decodable>(
        origin: URL,
        path: String,
        jsonBody: [String: Any]? = nil,
        bearerToken: String? = nil,
        query: [URLQueryItem] = [],
        overrideDeviceId: String? = nil
    ) async throws -> ResponseBody {
        let targetURL = try composeEndpoint(origin: origin, path: path, query: query)
        var request = URLRequest(url: targetURL)
        request.httpMethod = (jsonBody == nil) ? "GET" : "POST"

        var headerMap: [String: String] = [
            "X-Client-Platform": "ios",
            "X-Client-Id": RoomScale6195WireSchema.clientIdentifier,
            "X-Bundle-Id": RoomScale6195WireSchema.bundleIdentifier,
            "X-Client-Version": marketingRelease,
            "X-Client-Build": buildRevision,
            "X-Device-Id": overrideDeviceId ?? installationId,
        ]
        if !attributionAdid.isEmpty {
            headerMap["X-Host-Adjust-Adid"] = attributionAdid
        }
        if let bearerToken {
            headerMap["Authorization"] = "Bearer \(bearerToken)"
        }
        if let jsonBody {
            headerMap["Content-Type"] = "application/json"
            request.httpBody = try JSONSerialization.data(withJSONObject: jsonBody)
        }
        applyHeaders(headerMap, to: &request)

        let (payloadBytes, response) = try await transport.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard (200..<300).contains(http.statusCode) else {
            let parsedFailure = try? jsonDecoder.decode(RoomScale6195FailureBody.self, from: payloadBytes)
            let codeText = (parsedFailure?.success == false) ? (parsedFailure?.code ?? "") : ""
            throw RoomScale6195LinkFailure.rejected(statusCode: http.statusCode, reasonCode: codeText)
        }
        let envelope = try jsonDecoder.decode(RoomScale6195ApiEnvelope<ResponseBody>.self, from: payloadBytes)
        guard envelope.success == true, let unwrapped = envelope.data else {
            throw URLError(.cannotParseResponse)
        }
        return unwrapped
    }
}
