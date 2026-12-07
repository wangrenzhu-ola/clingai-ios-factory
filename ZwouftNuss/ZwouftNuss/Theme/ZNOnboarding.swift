import SwiftUI

/// Hearth empty home: explains room-first catalog and what makes ZwouftNuss distinct.
struct ZNHearthWelcome: View {
    var onAddRoom: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Your home, room by room")
                        .font(.title2.weight(.bold))
                        .foregroundColor(ZNPalette.ink)
                    Text("ZwouftNuss is an offline furniture catalog—not a chore list, plant log, or maintenance tracker.")
                        .font(.subheadline)
                        .foregroundColor(ZNPalette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .znCard()

                VStack(alignment: .leading, spacing: 14) {
                    Text("How it works")
                        .font(.headline)
                        .foregroundColor(ZNPalette.ink)
                    ZNFlowStep(number: 1, title: "Rooms first", detail: "Name each space—living room, bedroom, office.", isCurrent: true)
                    ZNFlowStep(number: 2, title: "Then pieces", detail: "Add furniture with optional sizes, material, and notes.", isCurrent: false)
                    ZNFlowStep(number: 3, title: "Hearth overview", detail: "See counts and open any room when you move or rearrange.", isCurrent: false)
                }
                .znCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Built for")
                        .font(.headline)
                        .foregroundColor(ZNPalette.ink)
                    featureRow("Moving day", "List large items and rough dimensions offline.")
                    featureRow("Rearranging", "Know what already lives in a room before you buy.")
                    featureRow("Home inventory", "Your own on-device list for insurance or move-in checks.")
                }
                .znCard()

                Button(action: onAddRoom) {
                    Text("Add first room")
                }
                .buttonStyle(ZNPrimaryButtonStyle())
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
    }

    private func featureRow(_ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(ZNPalette.amberDeep)
                .font(.subheadline)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(ZNPalette.ink)
                Text(detail)
                    .font(.caption)
                    .foregroundColor(ZNPalette.inkMuted)
            }
        }
    }
}

struct ZNFlowStep: View {
    let number: Int
    let title: String
    let detail: String
    let isCurrent: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .foregroundColor(isCurrent ? .white : ZNPalette.inkMuted)
                .frame(width: 26, height: 26)
                .background(Circle().fill(isCurrent ? ZNPalette.amberDeep : ZNPalette.fieldFill))
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(ZNPalette.ink)
                Text(detail)
                    .font(.caption)
                    .foregroundColor(ZNPalette.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Shown on Pieces when there are no rooms yet.
struct ZNPiecesNeedsRoom: View {
    var onGoRooms: () -> Void

    var body: some View {
        ZNEmptyScreen {
            VStack(spacing: 22) {
                ZNEmptyState(
                    symbol: "square.grid.2x2",
                    title: "Rooms come first",
                    message: "Pieces belong to a room. Create at least one room before adding furniture."
                )
                VStack(alignment: .leading, spacing: 8) {
                    ZNFlowStep(number: 1, title: "Add a room", detail: "e.g. Living room", isCurrent: true)
                    ZNFlowStep(number: 2, title: "Add pieces", detail: "Sofa, bed, desk…", isCurrent: false)
                }
                .znCard()
                Button(action: onGoRooms) {
                    Text("Go to Rooms")
                }
                .buttonStyle(ZNPrimaryButtonStyle())
            }
        }
    }
}

/// Banner when rooms exist but no pieces yet.
struct ZNAddPiecesBanner: View {
    var roomCount: Int
    var onAddPiece: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Step 2: Add furniture")
                .font(.headline)
                .foregroundColor(ZNPalette.ink)
            Text("You have \(roomCount) \(roomCount == 1 ? "room" : "rooms"). Add pieces from a room card below or from the Pieces tab.")
                .font(.subheadline)
                .foregroundColor(ZNPalette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: onAddPiece) {
                Text("Add first piece")
            }
            .buttonStyle(ZNSecondaryButtonStyle())
        }
        .znCard()
    }
}
