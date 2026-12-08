import SwiftUI

struct ZNShellRoot: View {
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZNShellTabs()
            .task {
                RoomScale6195TrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: scenePhase)
            }
            .onChange(of: scenePhase) { newPhase in
                RoomScale6195TrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: newPhase)
            }
    }
}
