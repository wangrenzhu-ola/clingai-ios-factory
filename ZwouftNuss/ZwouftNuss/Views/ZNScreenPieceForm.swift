import CoreData
import SwiftUI

struct ZNScreenPieceForm: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) private var presentationMode

    @FetchRequest(sortDescriptors: [
        NSSortDescriptor(keyPath: \ZNRoom.sortOrder, ascending: true),
        NSSortDescriptor(keyPath: \ZNRoom.name, ascending: true),
    ])
    private var rooms: FetchedResults<ZNRoom>

    var piece: ZNPiece?
    var presetRoom: ZNRoom?

    @State private var title = ""
    @State private var category: ZNPieceCategory = .seating
    @State private var roomID = UUID()
    @State private var material = ""
    @State private var colorNote = ""
    @State private var note = ""
    @State private var widthText = ""
    @State private var depthText = ""
    @State private var heightText = ""

    private var isEditing: Bool { piece != nil }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                ZNFormSection("Name") {
                    ZNTextFieldRow(placeholder: "Title", text: $title)
                }
                ZNFormSection("Room") {
                    if rooms.isEmpty {
                        Text("Add a room first from the Rooms tab.")
                            .font(.subheadline)
                            .foregroundColor(ZNPalette.inkMuted)
                    } else {
                        Picker("Room", selection: $roomID) {
                            ForEach(rooms) { room in
                                if let id = room.id {
                                    Text(room.displayName).tag(id)
                                }
                            }
                        }
                        .pickerStyle(.menu)
                        .accentColor(ZNPalette.amberDeep)
                    }
                }
                ZNFormSection("Category") {
                    ZNCategoryPicker(selection: $category)
                }
                ZNFormSection("Size (centimeters)") {
                    ZNTextFieldRow(placeholder: "Width", text: $widthText, keyboard: .decimalPad)
                    ZNTextFieldRow(placeholder: "Depth", text: $depthText, keyboard: .decimalPad)
                    ZNTextFieldRow(placeholder: "Height", text: $heightText, keyboard: .decimalPad)
                }
                ZNFormSection("Details") {
                    ZNTextFieldRow(placeholder: "Material (optional)", text: $material)
                    ZNTextFieldRow(placeholder: "Color (optional)", text: $colorNote)
                    ZNTextFieldRow(placeholder: "Note", text: $note)
                }
                Button("Save") { save() }
                    .buttonStyle(ZNPrimaryButtonStyle())
                    .disabled(!canSave)
                    .opacity(canSave ? 1 : 0.45)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .padding(.bottom, 32)
        }
        .znScreenChrome()
        .navigationTitle(isEditing ? "Edit piece" : "New piece")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: hydrate)
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !rooms.isEmpty
            && rooms.contains(where: { $0.id == roomID })
    }

    private func hydrate() {
        if let piece {
            title = piece.title ?? ""
            category = piece.category
            if let rid = piece.room?.id { roomID = rid }
            material = piece.material ?? ""
            colorNote = piece.colorNote ?? ""
            note = piece.note ?? ""
            widthText = piece.widthCm > 0 ? trimmedNumber(piece.widthCm) : ""
            depthText = piece.depthCm > 0 ? trimmedNumber(piece.depthCm) : ""
            heightText = piece.heightCm > 0 ? trimmedNumber(piece.heightCm) : ""
        } else if let presetRoom, let id = presetRoom.id {
            roomID = id
        } else if let first = rooms.first?.id {
            roomID = first
        }
    }

    private func trimmedNumber(_ v: Double) -> String {
        if v.rounded(.towardZero) == v { return String(format: "%.0f", v) }
        return String(format: "%.1f", v)
    }

    private func parseCm(_ text: String) -> Double {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, let v = Double(t), v > 0 else { return 0 }
        return v
    }

    private func save() {
        guard let room = rooms.first(where: { $0.id == roomID }) else { return }
        let object: ZNPiece
        if let piece {
            object = piece
        } else {
            object = ZNPiece(context: viewContext)
            object.id = UUID()
            object.createdAt = Date()
        }
        object.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        object.categoryRaw = category.rawValue
        object.room = room
        object.material = material.isEmpty ? nil : material
        object.colorNote = colorNote.isEmpty ? nil : colorNote
        object.note = note.isEmpty ? nil : note
        object.widthCm = parseCm(widthText)
        object.depthCm = parseCm(depthText)
        object.heightCm = parseCm(heightText)
        try? viewContext.save()
        presentationMode.wrappedValue.dismiss()
    }
}
