import SwiftUI

@main
struct PustroKindApp: App {
    private static let foregroundSyncCooldownSeconds: TimeInterval = 60

    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = BoardStore()
    @StateObject private var hubClient: TimberCut1286HubClient
    @State private var wasBackground = false
    @State private var hasPerformedInitialSync = false
    @State private var lastSyncAt: Date?

    init() {
        let hub = TimberCut1286HubClient()
        _hubClient = StateObject(wrappedValue: hub)
        TimberCut1286AdjustTracker.shared.start(externalDeviceId: hub.stableDeviceId())
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if hubClient.activePortalURL != nil {
                    TimberCut1286PortalView(hubClient: hubClient, onClose: nil)
                        .preferredColorScheme(.dark)
                } else {
                    MainTabView()
                        .preferredColorScheme(.light)
                }
            }
            .environmentObject(store)
            .environmentObject(hubClient)
            .environment(\.locale, Locale(identifier: "en_US"))
            .accentColor(AppColor.accent)
            .onReceive(TimberCut1286AdjustTracker.shared.$currentAdid) { adid in
                hubClient.updateAdjustAdid(adid)
            }
            .task {
                guard !hasPerformedInitialSync else { return }
                hasPerformedInitialSync = true
                lastSyncAt = Date()
                let initialAdid = await TimberCut1286AdjustTracker.shared.waitForInitialAdid(timeoutMs: 1000)
                hubClient.updateAdjustAdid(initialAdid)
                _ = try? await hubClient.syncWorkspace()
            }
            .onChange(of: scenePhase) { newPhase in
                switch newPhase {
                case .active:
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
