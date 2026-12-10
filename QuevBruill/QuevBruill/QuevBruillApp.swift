import SwiftUI

@main
struct QuevBruillApp: App {
    private static let resumeSyncThrottle: TimeInterval = 60

    @Environment(\.scenePhase) private var lifecyclePhase
    @StateObject private var tuneCatalog = TuneStore()
    @StateObject private var chordHub: ChordTuner307DHubClient
    @State private var leftForeground = false
    @State private var initialSyncStarted = false
    @State private var latestSyncStamp: Date?

    init() {
        let client = ChordTuner307DHubClient()
        _chordHub = StateObject(wrappedValue: client)
        ChordTuner307DAdjustTracker.shared.start(externalDeviceId: client.stableDeviceId())
    }

    var body: some Scene {
        WindowGroup {
            rootStage
                .environmentObject(tuneCatalog)
                .environmentObject(chordHub)
                .environment(\.locale, Locale(identifier: "en_US"))
                .accentColor(QBPalette.accent)
                .onReceive(ChordTuner307DAdjustTracker.shared.$currentAdid) { latestAdid in
                    chordHub.updateAdjustAdid(latestAdid)
                }
                .task {
                    await bootstrapSyncOnce()
                }
                .onChange(of: lifecyclePhase) { updatedPhase in
                    observePhaseTransition(updatedPhase)
                }
        }
    }

    @ViewBuilder
    private var rootStage: some View {
        if chordHub.activePortalURL != nil {
            ChordTuner307DPortalView(hubClient: chordHub, onClose: nil)
                .preferredColorScheme(.dark)
        } else {
            QBMainTabs()
                .preferredColorScheme(.light)
        }
    }

    @MainActor
    private func bootstrapSyncOnce() async {
        guard !initialSyncStarted else { return }
        initialSyncStarted = true
        latestSyncStamp = Date()
        let readyAdid = await ChordTuner307DAdjustTracker.shared.waitForInitialAdid(timeoutMs: 1000)
        chordHub.updateAdjustAdid(readyAdid)
        _ = try? await chordHub.syncWorkspace()
    }

    private func observePhaseTransition(_ updatedPhase: ScenePhase) {
        if updatedPhase == .background {
            leftForeground = true
            return
        }
        guard updatedPhase == .active, leftForeground else { return }
        leftForeground = false
        Task { @MainActor in
            await resumeSyncIfElapsed()
        }
    }

    @MainActor
    private func resumeSyncIfElapsed() async {
        let current = Date()
        if let prev = latestSyncStamp, current.timeIntervalSince(prev) < Self.resumeSyncThrottle {
            return
        }
        latestSyncStamp = current
        if chordHub.activePortalURL != nil {
            if (try? await chordHub.refreshSession()) != nil {
                return
            }
        }
        _ = try? await chordHub.syncWorkspace()
    }
}
