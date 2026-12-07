import CoreData
import SwiftUI

struct ZNScreenPieceDetail: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.presentationMode) private var presentationMode
    @ObservedObject var piece: ZNPiece

    @State private var showDelete = false
    @State private var showEdit = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(piece.category.tint.opacity(0.2))
                            .frame(width: 56, height: 56)
                        Image(systemName: piece.category.symbolName)
                            .font(.title2)
                            .foregroundColor(piece.category.tint)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(piece.category.title)
                            .font(.headline)
                        Text(piece.roomName)
                            .font(.subheadline)
                            .foregroundColor(ZNPalette.inkMuted)
                    }
                    Spacer(minLength: 0)
                }
                .znCard()
                if let dims = piece.dimensionsLabel {
                    detailCard(title: "Dimensions", body: dims)
                }
                let extras = detailRows
                if !extras.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(extras, id: \.0) { row in
                            detailRow(row.0, row.1)
                        }
                    }
                    .znCard()
                }
                Button("Edit piece") { showEdit = true }
                    .buttonStyle(ZNPrimaryButtonStyle())
                Button("Remove piece", role: .destructive) { showDelete = true }
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(ZNPalette.destructive)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .padding(.bottom, 28)
        }
        .znScreenChrome()
        .background(
            ZNHiddenNavigationLink(isActive: $showEdit) {
                ZNScreenPieceForm(piece: piece)
            }
        )
        .navigationTitle(piece.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Remove piece?", isPresented: $showDelete) {
            Button("Remove", role: .destructive) {
                viewContext.delete(piece)
                try? viewContext.save()
                presentationMode.wrappedValue.dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var detailRows: [(String, String)] {
        var rows: [(String, String)] = []
        if let material = piece.material, !material.isEmpty { rows.append(("Material", material)) }
        if let color = piece.colorNote, !color.isEmpty { rows.append(("Color", color)) }
        if let note = piece.note, !note.isEmpty { rows.append(("Note", note)) }
        if let created = piece.createdAt { rows.append(("Added", ZNAppLocale.mediumDate(created))) }
        return rows
    }

    private func detailCard(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(ZNPalette.inkMuted)
            Text(body)
                .font(.body)
                .foregroundColor(ZNPalette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .znCard()
    }

    private func detailRow(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundColor(ZNPalette.inkMuted)
            Text(value)
                .font(.body)
                .foregroundColor(ZNPalette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
