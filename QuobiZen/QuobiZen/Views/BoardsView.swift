import SwiftUI

struct BoardsView: View {
    @State private var widthText = "4.25"
    @State private var heightText = "5.5"
    @State private var overhangText = "0.125"

    var body: some View {
        PageScaffold(title: "Cover boards", showsBack: false) {
            Text("The overhang is added once to the width, on the fore-edge. It is added twice to the height, at the head and the tail. The spine edge of the board stays flush with the page.")
                .foregroundColor(AppTheme.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
            SoftDecimalField(title: "Page width (in)", text: $widthText)
            SoftDecimalField(title: "Page height (in)", text: $heightText)
            SoftDecimalField(title: "Overhang (in)", text: $overhangText)
            SoftCard {
                Text("Result")
                    .font(.headline)
                    .foregroundColor(AppTheme.ink)
                Text(resultLine)
                    .foregroundColor(AppTheme.ink.opacity(0.82))
                    .fixedSize(horizontal: false, vertical: true)
            }
            AppLink(title: "Case cloth", subtitle: "Two boards, the spine, and the turn-in", symbol: "rectangle", destination: CaseClothView())
            LimitNote()
        }
    }

    private var resultLine: String {
        guard let width = BindingMath.parseDecimal(widthText), width > 0,
              let height = BindingMath.parseDecimal(heightText), height > 0,
              let overhang = BindingMath.parseDecimal(overhangText), overhang >= 0 else {
            return "Enter the page size and the overhang."
        }
        let board = BindingMath.boardSize(pageWidth: width, pageHeight: height, overhang: overhang)
        return "\(BindingMath.inches(width)) + \(BindingMath.inches(overhang)) = \(BindingMath.inches(board.width)) in wide. \(BindingMath.inches(height)) + \(BindingMath.inches(overhang)) × 2 = \(BindingMath.inches(board.height)) in tall."
    }
}
