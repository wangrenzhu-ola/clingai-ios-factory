import SwiftUI

struct CaseClothView: View {
    @State private var boardWidthText = "4.375"
    @State private var boardHeightText = "5.75"
    @State private var spineText = "0.048"
    @State private var turnInText = "0.75"

    var body: some View {
        PageScaffold(title: "Case cloth", showsBack: true) {
            Text("The cloth covers two boards and the spine, then turns in on every side. Hinges between the boards and the spine are not given extra width.")
                .foregroundColor(AppTheme.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
            SoftDecimalField(title: "Board width (in)", text: $boardWidthText)
            SoftDecimalField(title: "Board height (in)", text: $boardHeightText)
            SoftDecimalField(title: "Spine (in)", text: $spineText)
            SoftDecimalField(title: "Turn-in (in)", text: $turnInText)
            SoftCard {
                Text("Result")
                    .font(.headline)
                    .foregroundColor(AppTheme.ink)
                Text(resultLine)
                    .foregroundColor(AppTheme.ink.opacity(0.82))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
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
