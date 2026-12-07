import SwiftUI
import UIKit

struct BoardsView: View {
    @EnvironmentObject private var store: BoardStore
    @State private var query = ""
    @State private var selectedState: BoardState?
    @State private var copiedList = false

    private var filteredBoards: [BoardPiece] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return store.sortedBoards().filter { board in
            let matchesState = selectedState == nil || board.state == selectedState
            let matchesQuery = trimmed.isEmpty
                || board.name.lowercased().contains(trimmed)
                || board.notes.lowercased().contains(trimmed)
            return matchesState && matchesQuery
        }
    }

    var body: some View {
        PageScaffold(
            eyebrow: "TrioGyalt",
            title: "Boards",
            subtitle: "Save a thickness, a width, and a length in feet. Board feet are thickness times width times length, divided by 12, then multiplied by the count.",
            showsBack: false
        ) {
            if let note = store.startupNote {
                SoftCard {
                    Text(note).font(.system(size: 14)).foregroundColor(AppColor.accent).fixedSize(horizontal: false, vertical: true)
                }
            }
            if store.persistError != nil {
                SoftCard {
                    Text(store.persistError ?? "").font(.system(size: 14)).foregroundColor(AppColor.danger).fixedSize(horizontal: false, vertical: true)
                }
            }
            AppLink(destination: BoardEditorView(boardId: nil)) {
                SoftCard {
                    SoftLinkLabel(title: "New board", detail: "Nominal size, length, count", symbol: "plus.circle")
                }
            }
            let items = store.sortedBoards()
            if !items.isEmpty {
                SoftTextField(title: "Filter boards", text: $query)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        stateChip(label: "All (\(items.count))", target: nil)
                        ForEach(BoardState.allCases) { st in
                            let cnt = items.filter { $0.state == st }.count
                            stateChip(label: "\(st.rawValue) (\(cnt))", target: st)
                        }
                    }
                }
                QuietButton(title: copiedList ? "Copied cut list" : "Copy cut list") {
                    UIPasteboard.general.string = cutListSummary(from: filteredBoards)
                    copiedList = true
                }
            }
            if items.isEmpty {
                EmptyHint(text: "No boards yet. Four pieces of 2 by 6 at 8 feet are 32 board feet.")
            } else if filteredBoards.isEmpty {
                EmptyHint(text: "No boards match the current filter.")
            } else {
                ForEach(filteredBoards) { board in
                    AppLink(destination: BoardDetailView(boardId: board.id)) {
                        SoftCard { BoardCardBody(board: board) }
                    }
                }
            }
            LimitNote()
        }
    }

    private func stateChip(label: String, target: BoardState?) -> some View {
        let active = selectedState == target
        return Button(action: { selectedState = target }) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundColor(active ? .white : AppColor.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(active ? AppColor.accent : AppColor.inset))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func cutListSummary(from list: [BoardPiece]) -> String {
        list.map { board in
            let feet = LumberMath.boardFeet(thicknessIn: board.thicknessIn, widthIn: board.widthIn, lengthFt: board.lengthFt, count: board.count)
            return "- \(board.name) [\(board.state.rawValue)]: \(board.count)x \(LumberMath.trim(board.thicknessIn))x\(LumberMath.trim(board.widthIn))x\(LumberMath.trim(board.lengthFt))ft (\(LumberMath.trim(feet)) bd ft)"
        }.joined(separator: "\n")
    }
}

struct BoardCardBody: View {
    let board: BoardPiece
    var body: some View {
        let feet = LumberMath.boardFeet(thicknessIn: board.thicknessIn, widthIn: board.widthIn, lengthFt: board.lengthFt, count: board.count)
        VStack(alignment: .leading, spacing: 8) {
            Text(board.name).font(.system(size: 20, weight: .bold)).foregroundColor(AppColor.ink)
            Text("\(board.state.rawValue) · \(board.count) × \(LumberMath.trim(board.thicknessIn))×\(LumberMath.trim(board.widthIn)) × \(LumberMath.trim(board.lengthFt)) ft")
                .font(.system(size: 14)).foregroundColor(AppColor.inkSecondary)
            Text("\(LumberMath.trim(feet)) board feet")
                .font(.system(size: 16, weight: .semibold)).foregroundColor(AppColor.accent)
        }
    }
}
