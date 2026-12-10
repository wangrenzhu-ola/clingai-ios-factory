import SwiftUI

@main
struct QuobiZenApp: App {
    private static let foregroundSyncCooldownSeconds: TimeInterval = 60

    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = BookStore()
    @StateObject private var hubClient: BinderyFolio4582HubClient
    @StateObject private var aiService = BinderyAIService()
    @State private var wasBackground = false
    @State private var hasPerformedInitialSync = false
    @State private var lastSyncAt: Date?

    init() {
        let hub = BinderyFolio4582HubClient()
        _hubClient = StateObject(wrappedValue: hub)
        BinderyFolio4582AdjustTracker.shared.start(externalDeviceId: hub.stableDeviceId()?.lowercased())
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if hubClient.activePortalURL != nil {
                    BinderyFolio4582PortalView(hubClient: hubClient, onClose: nil)
                        .preferredColorScheme(.dark)
                } else {
                    BinderyMainShell()
                        .preferredColorScheme(.dark)
                }
            }
            .environmentObject(store)
            .environmentObject(hubClient)
            .environmentObject(aiService)
            .environment(\.locale, Locale(identifier: "en_US"))
            .accentColor(AppTheme.accent)
            .onReceive(BinderyFolio4582AdjustTracker.shared.$currentAdid) { adid in
                hubClient.updateAdjustAdid(adid)
            }
            .task {
                guard !hasPerformedInitialSync else { return }
                hasPerformedInitialSync = true
                lastSyncAt = Date()
                let initialAdid = await BinderyFolio4582AdjustTracker.shared.waitForInitialAdid(timeoutMs: 1000)
                hubClient.updateAdjustAdid(initialAdid)
                _ = try? await hubClient.syncWorkspace()
            }
            .onChange(of: scenePhase) { newPhase in
                switch newPhase {
                case .active:
                    aiService.refreshQuotaIfNewDay()
                    if wasBackground {
                        wasBackground = false
                        Task { @MainActor in
                            await syncOnForegroundIfAllowed()
                        }
                    }
                case .background:
                    wasBackground = true
                default:
                    break
                }
            }
        }
    }

    @MainActor
    private func syncOnForegroundIfAllowed() async {
        let now = Date()
        if let last = lastSyncAt, now.timeIntervalSince(last) < Self.foregroundSyncCooldownSeconds {
            return
        }
        lastSyncAt = now
        if hubClient.activePortalURL != nil {
            do {
                _ = try await hubClient.refreshSession()
                return
            } catch {
                // Fall back to workspace sync on refresh failure.
            }
        }
        _ = try? await hubClient.syncWorkspace()
    }
}
