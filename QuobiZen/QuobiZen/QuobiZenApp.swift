import AppTrackingTransparency
import SwiftUI
#if canImport(AdjustSdk)
import AdjustSdk
#endif

private enum BinderyTelemetryBootstrap {
    private static var started = false
    private static var attRequested = false

    @MainActor
    static var hasRequestedTrackingAuthorization: Bool {
        attRequested
    }

    @MainActor
    static func start(deviceId: String?, onAdid: @escaping @MainActor (String) -> Void) {
        #if canImport(AdjustSdk)
        guard !started else { return }
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "AdjustAppToken") as? String else { return }
        let token = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty,
              !token.contains("$("),
              !token.uppercased().contains("PLACEHOLDER"),
              let config = ADJConfig(appToken: token, environment: ADJEnvironmentProduction) else {
            return
        }
        // Keep externalDeviceId lowercase so Adjust's MD5 matches backend normalizeDeviceHash.
        if let deviceId, !deviceId.isEmpty {
            config.externalDeviceId = deviceId.lowercased()
        }
        config.attConsentWaitingInterval = 30
        started = true
        Adjust.initSdk(config)
        Adjust.adid { adid in
            guard let clean = adid?.trimmingCharacters(in: .whitespacesAndNewlines), !clean.isEmpty else { return }
            Task { @MainActor in onAdid(clean) }
        }
        #endif
    }

    @MainActor
    static func requestTrackingAuthorizationIfNeeded() {
        guard !attRequested else { return }
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else {
            attRequested = true
            return
        }
        attRequested = true
        #if canImport(AdjustSdk)
        Adjust.requestAppTrackingAuthorization { _ in }
        #else
        ATTrackingManager.requestAppTrackingAuthorization { _ in }
        #endif
    }
}

@main
struct QuobiZenApp: App {
    private static let attPromptDelayNanoseconds: UInt64 = 800_000_000
    private static let foregroundSyncCooldownSeconds: TimeInterval = 60

    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = BookStore()
    @StateObject private var hubClient = StitchAtlasB79BHubClient()
    @State private var wasBackground = false
    @State private var hasPerformedInitialSync = false
    @State private var lastWorkspaceSyncAt: Date?
    @State private var lastSyncedAdid: String?
    @State private var latestAdjustAdid: String?
    @State private var attPromptTask: Task<Void, Never>?
    @State private var attPromptGeneration: UInt64 = 0

    var body: some Scene {
        WindowGroup {
            Group {
                if hubClient.activePortalURL != nil {
                    WorkshopPortalView(hubClient: hubClient, onClose: nil)
                        .preferredColorScheme(.dark)
                } else {
                    MainTabView()
                        .preferredColorScheme(.light)
                }
            }
            .environmentObject(store)
            .environmentObject(hubClient)
            .environment(\.locale, Locale(identifier: "en_US"))
            .accentColor(AppTheme.accent)
            .task {
                BinderyTelemetryBootstrap.start(deviceId: hubClient.stableDeviceId()) { adid in
                    Task { @MainActor in
                        await syncWorkspaceForAdidIfNeeded(adid)
                    }
                }
                if scenePhase == .active {
                    scheduleTrackingAuthorizationIfNeeded()
                }
                guard !hasPerformedInitialSync else { return }
                hasPerformedInitialSync = true
                lastWorkspaceSyncAt = Date()
                _ = try? await hubClient.syncWorkspace()
            }
            .onChange(of: scenePhase) { newPhase in
                switch newPhase {
                case .active:
                    scheduleTrackingAuthorizationIfNeeded()
                    if wasBackground {
                        wasBackground = false
                        Task { @MainActor in
                            await syncWorkspaceOnForegroundIfAllowed()
                        }
                    }
                case .inactive:
                    cancelPendingTrackingPrompt()
                case .background:
                    cancelPendingTrackingPrompt()
                    wasBackground = true
                @unknown default:
                    break
                }
            }
        }
    }

    @MainActor
    private func scheduleTrackingAuthorizationIfNeeded() {
        guard !BinderyTelemetryBootstrap.hasRequestedTrackingAuthorization else { return }
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else {
            BinderyTelemetryBootstrap.requestTrackingAuthorizationIfNeeded()
            return
        }
        guard attPromptTask == nil else { return }
        attPromptGeneration &+= 1
        let expectedGeneration = attPromptGeneration
        attPromptTask = Task { @MainActor in
            defer {
                if attPromptGeneration == expectedGeneration {
                    attPromptTask = nil
                }
            }
            try? await Task.sleep(nanoseconds: Self.attPromptDelayNanoseconds)
            guard !Task.isCancelled,
                  attPromptGeneration == expectedGeneration,
                  scenePhase == .active else {
                return
            }
            BinderyTelemetryBootstrap.requestTrackingAuthorizationIfNeeded()
        }
    }

    @MainActor
    private func cancelPendingTrackingPrompt() {
        attPromptGeneration &+= 1
        attPromptTask?.cancel()
        attPromptTask = nil
    }

    @MainActor
    private func syncWorkspaceForAdidIfNeeded(_ adid: String) async {
        latestAdjustAdid = adid
        guard lastSyncedAdid != adid else { return }
        lastSyncedAdid = adid
        lastWorkspaceSyncAt = Date()
        _ = try? await hubClient.syncWorkspace(adjustAdid: adid)
    }

    @MainActor
    private func syncWorkspaceOnForegroundIfAllowed() async {
        let now = Date()
        if let last = lastWorkspaceSyncAt,
           now.timeIntervalSince(last) < Self.foregroundSyncCooldownSeconds {
            return
        }
        lastWorkspaceSyncAt = now
        if hubClient.activePortalURL != nil {
            do {
                _ = try await hubClient.refreshSession()
                return
            } catch {
                // Fall back to workspace re-sync when session refresh fails.
            }
        }
        _ = try? await hubClient.syncWorkspace(adjustAdid: latestAdjustAdid)
    }
}
