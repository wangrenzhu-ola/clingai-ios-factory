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
            AppNavigationContainer { TunesView() }
                .tabItem { Label("Tunes", systemImage: "music.note") }

            AppNavigationContainer { TempoView() }
                .tabItem { Label("Tempo", systemImage: "timer") }

            AppNavigationContainer { ChartTimeView() }
                .tabItem { Label("Time", systemImage: "clock") }

            AppNavigationContainer { PracticeToolsView() }
                .tabItem { Label("Studio", systemImage: "metronome") }

            AppNavigationContainer { MoreTabView() }
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
        }
        .tint(AppColor.accent)
    }
}
