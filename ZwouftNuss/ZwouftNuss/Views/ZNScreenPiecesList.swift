import CoreData
import SwiftUI

struct ZNScreenPiecesList: View {
    @Binding var selectedTab: ZNTab

    @FetchRequest(sortDescriptors: [
        NSSortDescriptor(keyPath: \ZNRoom.sortOrder, ascending: true),
    ])
    private var rooms: FetchedResults<ZNRoom>

    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \ZNPiece.title, ascending: true)])
    private var pieces: FetchedResults<ZNPiece>

    @State private var showNewPiece = false

    private var canAddPieces: Bool { !rooms.isEmpty }

    var body: some View {
        NavigationView {
            Group {
                if !canAddPieces {
                    ZNPiecesNeedsRoom {
                        selectedTab = .rooms
                    }
                } else if pieces.isEmpty {
                    ZNEmptyScreen {
                        VStack(spacing: 22) {
                            ZNEmptyState(
                                symbol: "chair.fill",
                                title: "No pieces yet",
                                message: "Pick a room and catalog what's in it—sofas, beds, desks, with optional sizes."
                            )
                            Button {
                                showNewPiece = true
                            } label: {
                                Text("Add first piece")
                            }
                            .buttonStyle(ZNPrimaryButtonStyle())
                        }
                    }
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 12) {
                            ForEach(pieces) { piece in
                                NavigationLink(destination: ZNScreenPieceDetail(piece: piece)) {
                                    ZNPieceRow(piece: piece)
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
            .background(ZNHiddenNavigationLink(isActive: $showNewPiece) { ZNScreenPieceForm() })
            .navigationTitle("Pieces")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showNewPiece = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.body.weight(.semibold))
                    }
                    .disabled(!canAddPieces)
                    .opacity(canAddPieces ? 1 : 0.35)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
