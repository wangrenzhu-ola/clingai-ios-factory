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
    var body: some View {
        TabView {
            AppNavigationContainer { PotsView() }
                .tabItem { Label("Pots", systemImage: "circle") }

            AppNavigationContainer { ShrinkView() }
                .tabItem { Label("Shrink", systemImage: "arrow.left.and.right") }

            AppNavigationContainer { ClayView() }
                .tabItem { Label("Clay", systemImage: "cube") }

            AppNavigationContainer { StudioWorkshopView() }
                .tabItem { Label("Workshop", systemImage: "flame") }

            AppNavigationContainer { MoreTabView() }
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
        }
        .tint(AppColor.accent)
    }
}
