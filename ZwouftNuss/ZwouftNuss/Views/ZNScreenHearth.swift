import CoreData
import SwiftUI

struct ZNScreenHearth: View {
    @Binding var selectedTab: ZNTab
    @Binding var openNewRoom: Bool
    @Binding var openNewPiece: Bool

    @FetchRequest(sortDescriptors: [
        NSSortDescriptor(keyPath: \ZNRoom.sortOrder, ascending: true),
        NSSortDescriptor(keyPath: \ZNRoom.name, ascending: true),
    ])
    private var rooms: FetchedResults<ZNRoom>

    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \ZNPiece.title, ascending: true)])
    private var pieces: FetchedResults<ZNPiece>

    var body: some View {
        NavigationView {
            Group {
                if rooms.isEmpty {
                    ZNHearthWelcome {
                        openNewRoom = true
                    }
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 16) {
                            ZNHearthSummary(roomCount: rooms.count, pieceCount: pieces.count)
                                .padding(.top, 8)
                            if pieces.isEmpty {
                                ZNAddPiecesBanner(roomCount: rooms.count) {
                                    openNewPiece = true
                                }
                            }
                            ForEach(rooms) { room in
                                NavigationLink(destination: ZNScreenRoomDetail(room: room)) {
                                    ZNRoomCard(room: room)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 24)
                    }
                }
            }
            .znScreenChrome()
            .background(
                ZStack {
                    ZNHiddenNavigationLink(isActive: $openNewRoom) {
                        ZNScreenRoomForm()
                    }
                    ZNHiddenNavigationLink(isActive: $openNewPiece) {
                        ZNScreenPieceForm()
                    }
                }
            )
            .navigationTitle("Hearth")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
