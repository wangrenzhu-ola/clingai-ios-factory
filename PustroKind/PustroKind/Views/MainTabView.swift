import SwiftUI

private struct AppNavigationContainer<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    @ViewBuilder
    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack { content }
        } else {
            NavigationView { content }
                .navigationViewStyle(StackNavigationViewStyle())
        }
    }
}

struct MainTabView: View {
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            AppNavigationContainer { BoardsView() }
                .tabItem { Label("Boards", systemImage: "rectangle") }

            AppNavigationContainer { FeetView() }
                .tabItem { Label("Feet", systemImage: "ruler") }

            AppNavigationContainer { FinishView() }
                .tabItem { Label("Finish", systemImage: "paintbrush") }

            AppNavigationContainer { TimberCostView() }
                .tabItem { Label("Shop", systemImage: "hammer") }

            AppNavigationContainer { MoreTabView() }
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
        }
        .tint(AppColor.accent)
        .task {
            TimberCut1286TrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: scenePhase)
        }
        .onChange(of: scenePhase) { newPhase in
            TimberCut1286TrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: newPhase)
        }
    }
}
