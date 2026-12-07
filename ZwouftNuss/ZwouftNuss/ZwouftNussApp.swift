import SwiftUI

@main
struct ZwouftNussApp: App {
    private static let foregroundSyncCooldownSeconds: TimeInterval = 60

    @Environment(\.scenePhase) private var scenePhase
    private let persistence = ZNPersistenceController.shared
    @StateObject private var hubClient = RoomScale6195HubClient()
    @State private var wasBackground = false
    @State private var hasPerformedInitialSync = false
    @State private var lastSyncAt: Date?

    init() {
        ZNChrome.apply()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if hubClient.activePortalURL != nil {
                    RoomScale6195PortalView(hubClient: hubClient, onClose: nil)
                        .preferredColorScheme(.dark)
                } else {
                    ZNShellRoot()
                        .environment(\.managedObjectContext, persistence.container.viewContext)
                        .environment(\.locale, ZNAppLocale.presentation)
                }
            }
            .environmentObject(hubClient)
            .task {
                guard !hasPerformedInitialSync else { return }
                hasPerformedInitialSync = true
                lastSyncAt = Date()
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
                // Fall back to workspace re-sync if refresh fails.
            }
        }
        _ = try? await hubClient.syncWorkspace()
    }
}
