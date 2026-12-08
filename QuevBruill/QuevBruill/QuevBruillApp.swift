import SwiftUI

@main
struct QuevBruillApp: App {
    private static let foregroundSyncCooldownSeconds: TimeInterval = 60

    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = TuneStore()
    @StateObject private var hubClient: ChordTuner307DHubClient
    @State private var wasBackground = false
    @State private var hasPerformedInitialSync = false
    @State private var lastSyncAt: Date?

    init() {
        let hub = ChordTuner307DHubClient()
        _hubClient = StateObject(wrappedValue: hub)
        ChordTuner307DAdjustTracker.shared.start(externalDeviceId: hub.stableDeviceId())
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if hubClient.activePortalURL != nil {
                    ChordTuner307DPortalView(hubClient: hubClient, onClose: nil)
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
            .onReceive(ChordTuner307DAdjustTracker.shared.$currentAdid) { adid in
                hubClient.updateAdjustAdid(adid)
            }
            .task {
                guard !hasPerformedInitialSync else { return }
                hasPerformedInitialSync = true
                lastSyncAt = Date()
                let initialAdid = await ChordTuner307DAdjustTracker.shared.waitForInitialAdid(timeoutMs: 1000)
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
