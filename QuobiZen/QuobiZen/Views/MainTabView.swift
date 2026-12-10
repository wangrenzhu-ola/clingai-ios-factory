import SwiftUI

enum BinderyTab: Int, CaseIterable, Identifiable {
    case books
    case sheets
    case boards
    case bench

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .books: return "Books"
        case .sheets: return "Sheets"
        case .boards: return "Boards"
        case .bench: return "Bench"
        }
    }

    var symbol: String {
        switch self {
        case .books: return "book.closed"
        case .sheets: return "square.grid.2x2"
        case .boards: return "rectangle.split.2x1"
        case .bench: return "scope"
        }
    }

    var fabSymbol: String {
        switch self {
        case .books, .boards: return "plus"
        case .sheets: return "checkmark"
        case .bench: return "viewfinder"
        }
    }

    var fabAccessibilityLabel: String {
        switch self {
        case .books, .boards: return "New book"
        case .sheets: return "New book from sheet"
        case .bench: return "Launch Sight and Fold Bench"
        }
    }
}

private struct FolioNavHost<Content: View>: View {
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

struct BinderyMainShell: View {
    @StateObject private var dockVisibility = FloatingDockVisibility()
    @State private var selectedTab: BinderyTab = .books
    @State private var showNewBookSheet = false
    @State private var showSightBenchSheet = false
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack(alignment: .bottom) {
            AppTheme.canvas
                .ignoresSafeArea()

            ZStack {
                tabLayer(for: .books) {
                    FolioNavHost { BooksView() }
                }
                tabLayer(for: .sheets) {
                    FolioNavHost { FoldsView() }
                }
                tabLayer(for: .boards) {
                    FolioNavHost { BoardsView() }
                }
                tabLayer(for: .bench) {
                    FolioNavHost { BinderyStudioView() }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if !dockVisibility.isHidden {
                floatingDock
                    .frame(maxWidth: horizontalSizeClass == .regular ? 520 : .infinity)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                    .ignoresSafeArea(.keyboard, edges: .bottom)
            }
        }
        .tint(AppTheme.accent)
        .sheet(isPresented: $showNewBookSheet) {
            FolioNavHost {
                BookEditorView(existing: nil)
            }
            .preferredColorScheme(.dark)
            .accentColor(AppTheme.accent)
        }
        .sheet(isPresented: $showSightBenchSheet) {
            FolioNavHost {
                BinderySightBenchView()
            }
            .preferredColorScheme(.dark)
            .accentColor(AppTheme.accent)
        }
        .task {
            BinderyFolio4582TrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: scenePhase)
        }
        .onChange(of: scenePhase) { newPhase in
            BinderyFolio4582TrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: newPhase)
        }
    }

    @ViewBuilder
    private func tabLayer<Content: View>(
        for tab: BinderyTab,
        @ViewBuilder content: () -> Content
    ) -> some View {
        let isActive = selectedTab == tab
        content()
            .environment(\.floatingDockVisibility, dockVisibility)
            .opacity(isActive ? 1 : 0)
            .allowsHitTesting(isActive)
            .accessibilityHidden(!isActive)
            .zIndex(isActive ? 1 : 0)
    }

    private var floatingDock: some View {
        let dockShape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        let fabShape = RoundedRectangle(cornerRadius: 20, style: .continuous)

        return HStack(spacing: 12) {
            HStack(spacing: 2) {
                ForEach(BinderyTab.allCases) { tab in
                    dockButton(for: tab)
                }
            }
            .padding(.horizontal, 8)
            .frame(height: 58)
            .frame(maxWidth: .infinity)
            .background(
                ZStack {
                    Color(red: 24.0 / 255.0, green: 23.0 / 255.0, blue: 21.0 / 255.0).opacity(0.84)
                    Rectangle().fill(.ultraThinMaterial)
                    Color(red: 24.0 / 255.0, green: 23.0 / 255.0, blue: 21.0 / 255.0).opacity(0.58)
                }
            )
            .clipShape(dockShape)
            .overlay(
                dockShape.stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.18), AppTheme.rim, Color.white.opacity(0.05)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
            )
            .shadow(color: Color.black.opacity(0.55), radius: 18, x: 0, y: 10)

            Button(action: handleFABAction) {
                Image(systemName: selectedTab.fabSymbol)
                    .font(.title3.weight(.bold))
                    .foregroundColor(AppTheme.canvas)
                    .frame(width: 58, height: 58)
                    .background(
                        LinearGradient(
                            colors: [
                                AppTheme.orangeHi,
                                AppTheme.orange,
                                Color(red: 224.0 / 255.0, green: 78.0 / 255.0, blue: 20.0 / 255.0)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(fabShape)
                    .overlay(
                        fabShape.stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.36), Color.white.opacity(0.06)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1
                        )
                    )
                    .shadow(color: AppTheme.orange.opacity(0.38), radius: 14, x: 0, y: 8)
                    .shadow(color: Color.black.opacity(0.45), radius: 10, x: 0, y: 6)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(selectedTab.fabAccessibilityLabel)
        }
    }

    private func dockButton(for tab: BinderyTab) -> some View {
        let isSelected = selectedTab == tab

        return Button(action: {
            if selectedTab != tab {
                AppHaptics.lightTap()
                if reduceMotion {
                    selectedTab = tab
                } else {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        selectedTab = tab
                    }
                }
            } else {
                AppHaptics.lightTap()
            }
        }) {
            VStack(spacing: 4) {
                Image(systemName: tab.symbol)
                    .font(.callout.weight(isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? AppTheme.ink : AppTheme.inkTertiary)

                Text(tab.title)
                    .font(.caption2.weight(isSelected ? .semibold : .medium))
                    .foregroundColor(isSelected ? AppTheme.ink : AppTheme.inkTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Capsule()
                    .fill(isSelected ? AppTheme.orange : Color.clear)
                    .frame(width: 18, height: 2.5)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityIdentifier("dock-\(tab.title.lowercased())")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func handleFABAction() {
        AppHaptics.mediumTap()
        BinderyKeyboard.dismiss()
        switch selectedTab {
        case .books, .sheets, .boards:
            showNewBookSheet = true
        case .bench:
            showSightBenchSheet = true
        }
    }
}
