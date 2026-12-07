import CoreData
import SwiftUI

struct ZNScreenRoomDetail: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) private var presentationMode
    @ObservedObject var room: ZNRoom

    @State private var showDelete = false
    @State private var showAddPiece = false
    @State private var showEditRoom = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                if let note = room.note, !note.isEmpty {
                    Text(note)
                        .font(.body)
                        .foregroundColor(ZNPalette.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .znCard()
                }
                if room.sortedPieces.isEmpty {
                    ZNEmptyState(
                        symbol: "chair.fill",
                        title: "Empty room",
                        message: "Add furniture that belongs in \(room.displayName)."
                    )
                    .padding(.vertical, 8)
                } else {
                    VStack(spacing: 12) {
                        ForEach(room.sortedPieces) { piece in
                            NavigationLink(destination: ZNScreenPieceDetail(piece: piece)) {
                                ZNPieceRow(piece: piece)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Button("Add piece here") { showAddPiece = true }
                    .buttonStyle(ZNPrimaryButtonStyle())
                Button("Edit room") { showEditRoom = true }
                    .buttonStyle(ZNSecondaryButtonStyle())
                Button("Remove room", role: .destructive) { showDelete = true }
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(ZNPalette.destructive)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .padding(.bottom, 28)
        }
        .znScreenChrome()
        .background(
            ZStack {
                ZNHiddenNavigationLink(isActive: $showAddPiece) {
                    ZNScreenPieceForm(presetRoom: room)
                }
                ZNHiddenNavigationLink(isActive: $showEditRoom) {
                    ZNScreenRoomForm(room: room)
                }
            }
        )
        .navigationTitle(room.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Remove room?", isPresented: $showDelete) {
            Button("Remove", role: .destructive) {
                viewContext.delete(room)
                try? viewContext.save()
                presentationMode.wrappedValue.dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Furniture in this room will be deleted as well.")
        }
    }
}
