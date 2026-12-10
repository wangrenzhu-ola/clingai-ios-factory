import SwiftUI

private struct QBNavContainer<Screen: View>: View {
    let rootScreen: Screen

    init(@ViewBuilder content: () -> Screen) {
        self.rootScreen = content()
    }

    @ViewBuilder
    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack { rootScreen }
        } else {
            NavigationView { rootScreen }
                .navigationViewStyle(StackNavigationViewStyle())
        }
    }
}

struct QBMainTabs: View {
    @Environment(\.scenePhase) private var appScenePhase

    var body: some View {
        TabView {
            QBNavContainer { TunesView() }
                .tabItem { Label("Tunes", systemImage: "music.note") }

            QBNavContainer { TempoView() }
                .tabItem { Label("Tempo", systemImage: "timer") }

            QBNavContainer { ChartTimeView() }
                .tabItem { Label("Time", systemImage: "clock") }

            QBNavContainer { PracticeToolsView() }
                .tabItem { Label("Studio", systemImage: "metronome") }

            QBNavContainer { QBMoreView() }
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
        }
        .tint(QBPalette.accent)
        .task {
            ChordTuner307DTrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: appScenePhase)
        }
        .onChange(of: appScenePhase) { updatedPhase in
            ChordTuner307DTrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: updatedPhase)
        }
    }
}
