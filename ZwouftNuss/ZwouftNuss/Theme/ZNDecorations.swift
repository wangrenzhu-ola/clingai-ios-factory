import SwiftUI

struct ZNHearthSummary: View {
    let roomCount: Int
    let pieceCount: Int

    var body: some View {
        HStack(spacing: 0) {
            stat(value: roomCount, label: roomCount == 1 ? "Room" : "Rooms")
            Rectangle()
                .fill(ZNPalette.cardStroke)
                .frame(width: 1, height: 48)
            stat(value: pieceCount, label: pieceCount == 1 ? "Piece" : "Pieces")
        }
        .znCard()
    }

    private func stat(value: Int, label: String) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 34, weight: .semibold, design: .rounded))
                .foregroundColor(ZNPalette.ink)
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundColor(ZNPalette.inkMuted)
        }
        .frame(maxWidth: .infinity)
    }
}

struct ZNRoomCard: View {
    let room: ZNRoom

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(ZNPalette.amberSoft)
                    .frame(width: 44, height: 44)
                Image(systemName: "square.grid.2x2")
                    .font(.body.weight(.semibold))
                    .foregroundColor(ZNPalette.amberDeep)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(room.displayName)
                    .font(.headline)
                    .foregroundColor(ZNPalette.ink)
                Text("\(room.pieceCount) \(room.pieceCount == 1 ? "piece" : "pieces")")
                    .font(.subheadline)
                    .foregroundColor(ZNPalette.inkMuted)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundColor(ZNPalette.inkMuted)
        }
        .znCard()
    }
}

struct ZNPieceRow: View {
    let piece: ZNPiece

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(piece.category.tint.opacity(0.16))
                    .frame(width: 44, height: 44)
                Image(systemName: piece.category.symbolName)
                    .font(.body.weight(.semibold))
                    .foregroundColor(piece.category.tint)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(piece.displayTitle)
                    .font(.headline)
                    .foregroundColor(ZNPalette.ink)
                    .lineLimit(2)
                Text("\(piece.category.title) · \(piece.roomName)")
                    .font(.subheadline)
                    .foregroundColor(ZNPalette.inkMuted)
                    .lineLimit(1)
                if let dims = piece.dimensionsLabel {
                    Text(dims)
                        .font(.caption)
                        .foregroundColor(ZNPalette.amberDeep)
                }
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundColor(ZNPalette.inkMuted)
        }
        .znCard()
    }
}

struct ZNCategoryPicker: View {
    @Binding var selection: ZNPieceCategory

    private let columns = [GridItem(.adaptive(minimum: 88), spacing: 8)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(ZNPieceCategory.allCases) { cat in
                Button {
                    selection = cat
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: cat.symbolName)
                            .font(.subheadline)
                        Text(cat.title)
                            .font(.caption2.weight(.medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundColor(selection == cat ? .white : ZNPalette.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(selection == cat ? ZNPalette.amberDeep : ZNPalette.fieldFill)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}
