import SwiftUI

struct ZNShellRoot: View {
    @Environment(\.scenePhase) private var activePhase

    var body: some View {
        ZNShellTabs()
            .task {
                RoomScale6195TrackingConsentCoordinator.shared.evaluateTrackingPrompt(phase: activePhase)
            }
            .onChange(of: activePhase) { nextPhase in
                RoomScale6195TrackingConsentCoordinator.shared.evaluateTrackingPrompt(phase: nextPhase)
            }
    }
}
