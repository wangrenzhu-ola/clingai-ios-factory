import SwiftUI

enum ZNTab: Hashable {
    case hearth, rooms, pieces, nook
}

struct ZNShellTabs: View {
    @State private var tab: ZNTab = .hearth
    @State private var openNewRoomFromHearth = false
    @State private var openNewPieceFromHearth = false

    var body: some View {
        TabView(selection: $tab) {
            ZNScreenHearth(
                selectedTab: $tab,
                openNewRoom: $openNewRoomFromHearth,
                openNewPiece: $openNewPieceFromHearth
            )
            .tabItem { Label("Hearth", systemImage: "house.fill") }
            .tag(ZNTab.hearth)

            ZNScreenRoomsList()
                .tabItem { Label("Rooms", systemImage: "square.grid.2x2") }
                .tag(ZNTab.rooms)

            ZNScreenPiecesList(selectedTab: $tab)
                .tabItem { Label("Pieces", systemImage: "chair.fill") }
                .tag(ZNTab.pieces)

            ZNScreenNook()
                .tabItem { Label("Nook", systemImage: "books.vertical.fill") }
                .tag(ZNTab.nook)
        }
        .accentColor(ZNPalette.amberDeep)
    }
}
