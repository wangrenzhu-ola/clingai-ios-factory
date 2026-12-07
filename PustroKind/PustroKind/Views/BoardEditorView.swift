import SwiftUI

struct BoardEditorView: View {
    @EnvironmentObject private var store: BoardStore
    @Environment(\.dismiss) private var dismiss
    let boardId: UUID?

    @State private var draft = BoardPiece(
        id: UUID(),
        name: "",
        thicknessIn: 2,
        widthIn: 6,
        lengthFt: 8,
        count: 4,
        notes: "",
        state: .rough,
        sortOrder: 0
    )
    @State private var thickText = "2"
    @State private var widthText = "6"
    @State private var lengthText = "8"
    @State private var countText = "4"
    @State private var errorNotice: Notice?
    @State private var didLoad = false

    var body: some View {
        PageScaffold(
            title: boardId == nil ? "New board" : "Edit board",
            subtitle: "The filled-in numbers are a nominal 2 by 6, 8 feet long, four of them. That is 32 board feet. Surfaced means you also want the dressed size of those nominal inches."
        ) {
            SoftTextField(title: "Name", text: $draft.name)
            SoftChoice(title: "State", selection: $draft.state, options: Array(BoardState.allCases), name: { $0.rawValue })
            SoftDecimalField(title: "Thickness (in)", text: $thickText)
            SoftDecimalField(title: "Width (in)", text: $widthText)
            SoftDecimalField(title: "Length (ft)", text: $lengthText)
            SoftDecimalField(title: "Count", text: $countText)
            SoftTextField(title: "Notes", text: $draft.notes)
            preview
            SoftButton(title: "Save board") { save() }
            LimitNote()
        }
        .onAppear(perform: loadIfNeeded)
        .alert(item: $errorNotice) { item in
            Alert(title: Text("Cannot save"), message: Text(item.message), dismissButton: .default(Text("OK")))
        }
    }

    @ViewBuilder
    private var preview: some View {
        if let thick = LumberMath.parseDecimal(thickText),
           let width = LumberMath.parseDecimal(widthText),
           let length = LumberMath.parseDecimal(lengthText),
           let count = LumberMath.parseWhole(countText),
           thick > 0, width > 0, length > 0, count > 0 {
            let feet = LumberMath.boardFeet(thicknessIn: thick, widthIn: width, lengthFt: length, count: count)
            ManualBlock(
                title: "Preview",
                text: "\(LumberMath.trim(thick)) × \(LumberMath.trim(width)) × \(LumberMath.trim(length)) / 12 × \(count) = \(LumberMath.trim(feet)) board feet."
            )
        } else {
            EmptyHint(text: "Enter a thickness, a width, a length, and a whole count, all above 0.")
        }
    }

    private func loadIfNeeded() {
        guard !didLoad else { return }
        didLoad = true
        guard let boardId = boardId, let existing = store.board(id: boardId) else { return }
        draft = existing
        thickText = LumberMath.trim(existing.thicknessIn)
        widthText = LumberMath.trim(existing.widthIn)
        lengthText = LumberMath.trim(existing.lengthFt)
        countText = "\(existing.count)"
    }

    private func save() {
        guard let thick = LumberMath.parseDecimal(thickText),
              let width = LumberMath.parseDecimal(widthText),
              let length = LumberMath.parseDecimal(lengthText),
              let count = LumberMath.parseWhole(countText) else {
            errorNotice = Notice(message: "Sizes must be numbers. Count must be a whole number.")
            return
        }
        draft.thicknessIn = thick
        draft.widthIn = width
        draft.lengthFt = length
        draft.count = count
        if let message = store.upsert(draft) {
            errorNotice = Notice(message: message)
            return
        }
        dismiss()
    }
}
