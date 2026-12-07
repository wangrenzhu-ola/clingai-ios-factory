import CoreData
import SwiftUI

struct ZNScreenRoomsList: View {
    @FetchRequest(sortDescriptors: [
        NSSortDescriptor(keyPath: \ZNRoom.sortOrder, ascending: true),
        NSSortDescriptor(keyPath: \ZNRoom.name, ascending: true),
    ])
    private var rooms: FetchedResults<ZNRoom>

    @State private var showNewRoom = false

    var body: some View {
        NavigationView {
            Group {
                if rooms.isEmpty {
                    ZNEmptyScreen {
                        VStack(spacing: 22) {
                            ZNEmptyState(
                                symbol: "square.grid.2x2",
                                title: "Start with rooms",
                                message: "Every piece lives in a room. Name your spaces first—then add furniture on the Pieces tab or inside a room."
                            )
                            VStack(alignment: .leading, spacing: 8) {
                                ZNFlowStep(number: 1, title: "Create rooms", detail: "Living room, bedroom…", isCurrent: true)
                                ZNFlowStep(number: 2, title: "Add pieces", detail: "Attach furniture to a room", isCurrent: false)
                            }
                            .znCard()
                            Button {
                                showNewRoom = true
                            } label: {
                                Text("Add first room")
                            }
                            .buttonStyle(ZNPrimaryButtonStyle())
                        }
                    }
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 12) {
                            ForEach(rooms) { room in
                                NavigationLink(destination: ZNScreenRoomDetail(room: room)) {
                                    ZNRoomCard(room: room)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .padding(.bottom, 24)
                    }
                }
            }
            .znScreenChrome()
            .background(ZNHiddenNavigationLink(isActive: $showNewRoom) { ZNScreenRoomForm() })
            .navigationTitle("Rooms")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showNewRoom = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.body.weight(.semibold))
                    }
                    .accessibilityLabel("Add room")
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
