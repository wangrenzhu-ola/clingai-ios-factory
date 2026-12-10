import SwiftUI

struct CaseClothView: View {
    @State private var boardWidthText = "4.375"
    @State private var boardHeightText = "5.75"
    @State private var spineText = "0.048"
    @State private var turnInText = "0.75"

    var body: some View {
        FolioPageCanvas(title: "Case Cloth", showsBack: true) {
            Text("The cloth covers two boards and the spine, then turns in on every side. Hinges between the boards and the spine are not given extra width.")
                .font(.subheadline)
                .foregroundColor(AppTheme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            readoutCard

            IndustrialCard(cornerRadius: 20, padding: 15) {
                VStack(alignment: .leading, spacing: 14) {
                    FolioDecimalInput(title: "Board width (in)", text: $boardWidthText)
                    FolioDecimalInput(title: "Board height (in)", text: $boardHeightText)
                    FolioDecimalInput(title: "Spine (in)", text: $spineText)
                    FolioDecimalInput(title: "Turn-in (in)", text: $turnInText)
                }
            }
        }
    }

    private var readoutCard: some View {
        IndustrialCard(cornerRadius: 22, padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center) {
                    Text("CASE CLOTH CUT")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.cobalt)
                    Spacer()
                    IndustrialUnitPill(text: "INCHES", tint: AppTheme.cobalt)
                }

                if let cloth = computedCloth {
                    Text("\(BindingMath.inches(cloth.width)) × \(BindingMath.inches(cloth.height))\"")
                        .font(.largeTitle.weight(.bold).monospacedDigit())
                        .foregroundColor(AppTheme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    HStack(spacing: 10) {
                        dimensionWell(title: "CLOTH WIDTH", value: "\(BindingMath.inches(cloth.width))\"", tint: AppTheme.cobalt)
                        dimensionWell(title: "CLOTH HEIGHT", value: "\(BindingMath.inches(cloth.height))\"", tint: AppTheme.orangeHi)
                    }
                } else {
                    Text("—")
                        .font(.largeTitle.weight(.bold).monospacedDigit())
                        .foregroundColor(AppTheme.inkTertiary)
                }

                Rectangle()
                    .fill(AppTheme.rim)
                    .frame(height: 1)

                Text(resultLine)
                    .font(.footnote.monospacedDigit())
                    .foregroundColor(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func dimensionWell(title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundColor(tint)
            Text(value)
                .font(.headline.weight(.bold).monospacedDigit())
                .foregroundColor(AppTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(AppTheme.well)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(AppTheme.rim, lineWidth: 1)
        )
    }

    private var computedCloth: (width: Double, height: Double)? {
        guard let boardWidth = BindingMath.parseDecimal(boardWidthText), boardWidth > 0,
              let boardHeight = BindingMath.parseDecimal(boardHeightText), boardHeight > 0,
              let spine = BindingMath.parseDecimal(spineText), spine >= 0,
              let turnIn = BindingMath.parseDecimal(turnInText), turnIn >= 0 else {
            return nil
        }
        return BindingMath.caseSize(boardWidth: boardWidth, boardHeight: boardHeight, spine: spine, turnIn: turnIn)
    }

    private var resultLine: String {
        guard let boardWidth = BindingMath.parseDecimal(boardWidthText), boardWidth > 0,
              let boardHeight = BindingMath.parseDecimal(boardHeightText), boardHeight > 0,
              let spine = BindingMath.parseDecimal(spineText), spine >= 0,
              let turnIn = BindingMath.parseDecimal(turnInText), turnIn >= 0 else {
            return "Enter both board sides, the spine, and the turn-in."
        }
        let cloth = BindingMath.caseSize(boardWidth: boardWidth, boardHeight: boardHeight, spine: spine, turnIn: turnIn)
        return "2 × \(BindingMath.inches(boardWidth)) + \(BindingMath.inches(spine)) + 2 × \(BindingMath.inches(turnIn)) = \(BindingMath.inches(cloth.width)) in wide. \(BindingMath.inches(boardHeight)) + 2 × \(BindingMath.inches(turnIn)) = \(BindingMath.inches(cloth.height)) in tall."
    }
}
