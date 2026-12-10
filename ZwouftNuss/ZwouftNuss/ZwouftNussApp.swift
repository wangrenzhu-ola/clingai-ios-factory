import SwiftUI

@main
struct ZwouftNussApp: App {
    private static let resumeSyncMinimumGap: TimeInterval = 60

    @Environment(\.scenePhase) private var lifecyclePhase
    private let coreDataStack = ZNPersistenceController.shared
    @StateObject private var routeHub: RoomScale6195HubClient
    @State private var enteredBackground = false
    @State private var didBootSync = false
    @State private var recentSyncTimestamp: Date?

    init() {
        ZNChrome.apply()
        let client = RoomScale6195HubClient()
        _routeHub = StateObject(wrappedValue: client)
        RoomScale6195AdjustTracker.shared.bootstrap(deviceIdentifier: client.resolvedDeviceIdentifier())
    }

    var body: some Scene {
        WindowGroup {
            rootStage
                .environmentObject(routeHub)
                .onReceive(RoomScale6195AdjustTracker.shared.$resolvedAdid) { latestAdid in
                    routeHub.applyAttributionAdid(latestAdid)
                }
                .task {
                    await runStartupSyncOnce()
                }
                .onChange(of: lifecyclePhase) { nextPhase in
                    handleLifecycleTransition(to: nextPhase)
                }
        }
    }

    @ViewBuilder
    private var rootStage: some View {
        if routeHub.activeDestinationURL != nil {
            RoomScale6195PortalView(client: routeHub, dismissHandler: nil)
                .preferredColorScheme(.dark)
        } else {
            ZNShellRoot()
                .environment(\.managedObjectContext, coreDataStack.container.viewContext)
                .environment(\.locale, ZNAppLocale.presentation)
        }
    }

    @MainActor
    private func runStartupSyncOnce() async {
        guard !didBootSync else { return }
        didBootSync = true
        recentSyncTimestamp = Date()
        let initialAdid = await RoomScale6195AdjustTracker.shared.awaitInitialAdid(maxWaitMilliseconds: 1000)
        routeHub.applyAttributionAdid(initialAdid)
        _ = try? await routeHub.pullCatalogRoute()
    }

    private func handleLifecycleTransition(to nextPhase: ScenePhase) {
        if nextPhase == .background {
            enteredBackground = true
        } else if nextPhase == .active, enteredBackground {
            enteredBackground = false
            Task { @MainActor in
                await refreshRouteAfterResume()
            }
        }
    }

    @MainActor
    private func refreshRouteAfterResume() async {
        let current = Date()
        if let previous = recentSyncTimestamp,
           current.timeIntervalSince(previous) < Self.resumeSyncMinimumGap {
            return
        }
        recentSyncTimestamp = current
        if routeHub.activeDestinationURL != nil,
           (try? await routeHub.renewActiveSession()) != nil {
            return
        }
        _ = try? await routeHub.pullCatalogRoute()
    }
}
