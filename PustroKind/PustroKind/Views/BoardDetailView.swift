import SwiftUI

struct BoardDetailView: View {
    @EnvironmentObject private var store: BoardStore
    @Environment(\.dismiss) private var dismiss
    let boardId: UUID
    @State private var confirmDelete = false

    var body: some View {
        PageScaffold(
            title: store.board(id: boardId)?.name ?? "Board",
            subtitle: "Yards sell softwood by the nominal size. A surfaced 2 by 6 is really about 1.5 by 5.5 inches. The board-foot price still uses 2 by 6."
        ) {
            if let board = store.board(id: boardId) {
                let feet = LumberMath.boardFeet(thicknessIn: board.thicknessIn, widthIn: board.widthIn, lengthFt: board.lengthFt, count: board.count)
                let one = LumberMath.boardFeet(thicknessIn: board.thicknessIn, widthIn: board.widthIn, lengthFt: board.lengthFt, count: 1)
                SoftCard {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(board.state.rawValue).font(.system(size: 13, weight: .semibold)).foregroundColor(AppColor.accent)
                        Text("\(board.count) pieces · \(LumberMath.trim(board.lengthFt)) ft")
                            .font(.system(size: 16, weight: .semibold)).foregroundColor(AppColor.ink)
                    }
                }
                ManualBlock(
                    title: "Nominal board feet",
                    text: "One piece: \(LumberMath.trim(board.thicknessIn)) × \(LumberMath.trim(board.widthIn)) × \(LumberMath.trim(board.lengthFt)) / 12 = \(LumberMath.trim(one)). All \(board.count): \(LumberMath.trim(feet)) board feet."
                )
                ManualBlock(title: "Dressed size", text: dressedText(board))
                if !board.notes.isEmpty {
                    ManualBlock(title: "Notes", text: board.notes)
                }
                AppLink(destination: BoardEditorView(boardId: board.id)) {
                    SoftCard { SoftLinkLabel(title: "Edit board", detail: "Change size or count", symbol: "pencil") }
                }
                QuietButton(title: "Delete board", danger: true) { confirmDelete = true }
                LimitNote()
            } else {
                EmptyHint(text: "This board was deleted.")
            }
        }
        .alert("Delete this board?", isPresented: $confirmDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                store.delete(id: boardId)
                dismiss()
            }
        } message: {
            Text("The saved sizes for this board will be removed from this iPhone.")
        }
    }

    private func dressedText(_ board: BoardPiece) -> String {
        guard board.state == .surfaced else {
            return "Marked rough, so the order uses the nominal inches as written. Switch the state to Surfaced to apply the softwood dress table."
        }
        guard let thick = LumberMath.dressedInches(board.thicknessIn), let width = LumberMath.dressedInches(board.widthIn) else {
            return "These inches are not whole nominal sizes from 1 to 24, so they are left as entered."
        }
        let actual = LumberMath.boardFeet(thicknessIn: thick, widthIn: width, lengthFt: board.lengthFt, count: board.count)
        return "Dressed about \(LumberMath.trim(thick)) × \(LumberMath.trim(width)) in. Wood in hand is about \(LumberMath.trim(actual)) board feet. You still buy the nominal \(LumberMath.trim(LumberMath.boardFeet(thicknessIn: board.thicknessIn, widthIn: board.widthIn, lengthFt: board.lengthFt, count: board.count)))."
    }
}
