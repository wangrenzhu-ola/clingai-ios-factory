import CoreData
import SwiftUI

struct ZNScreenRoomForm: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) private var presentationMode

    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \ZNRoom.sortOrder, ascending: true)])
    private var rooms: FetchedResults<ZNRoom>

    var room: ZNRoom?

    @State private var name = ""
    @State private var note = ""

    private var isEditing: Bool { room != nil }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                ZNFormSection("Name") {
                    ZNTextFieldRow(placeholder: "Room name", text: $name)
                }
                ZNFormSection("Note") {
                    ZNTextFieldRow(placeholder: "Optional note", text: $note)
                }
                Button("Save") { save() }
                    .buttonStyle(ZNPrimaryButtonStyle())
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .padding(.bottom, 32)
        }
        .znScreenChrome()
        .navigationTitle(isEditing ? "Edit room" : "New room")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let room {
                name = room.name ?? ""
                note = room.note ?? ""
            }
        }
    }

    private func save() {
        let object: ZNRoom
        if let room {
            object = room
        } else {
            object = ZNRoom(context: viewContext)
            object.id = UUID()
            let nextOrder = (rooms.map(\.sortOrder).max() ?? -1) + 1
            object.sortOrder = nextOrder
        }
        object.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        object.note = note.isEmpty ? nil : note
        try? viewContext.save()
        presentationMode.wrappedValue.dismiss()
    }
}
