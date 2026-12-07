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
            AppNavigationContainer { BooksView() }
                .tabItem {
                    Image(systemName: "book")
                    Text("Books")
                }

            AppNavigationContainer { FoldsView() }
                .tabItem {
                    Image(systemName: "square.stack")
                    Text("Sheets")
                }

            AppNavigationContainer { BoardsView() }
                .tabItem {
                    Image(systemName: "rectangle")
                    Text("Boards")
                }

            AppNavigationContainer { BinderyStudioView() }
                .tabItem {
                    Image(systemName: "sparkles.rectangle.stack")
                    Text("Studio")
                }

            AppNavigationContainer { MoreTabView() }
                .tabItem {
                    Image(systemName: "ellipsis.circle")
                    Text("More")
                }
        }
        .tint(AppTheme.accent)
    }
}
