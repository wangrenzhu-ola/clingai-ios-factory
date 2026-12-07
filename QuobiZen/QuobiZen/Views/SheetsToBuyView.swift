import SwiftUI

struct SheetsToBuyView: View {
    @State private var sheetsText = "12"
    @State private var wasteText = "10"

    var body: some View {
        PageScaffold(title: "Sheets to buy", showsBack: true) {
            Text("Waste covers a spoiled sheet and a trimming mistake. QuobiZen rounds the result up to a whole sheet.")
                .foregroundColor(AppTheme.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
            SoftWholeField(title: "Sheets in the book", text: $sheetsText)
            SoftDecimalField(title: "Waste (%)", text: $wasteText)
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
        guard let sheets = BindingMath.parseWhole(sheetsText), sheets > 0,
              let waste = BindingMath.parseDecimal(wasteText), waste >= 0 else {
            return "Enter the sheets in the book and a waste percent."
        }
        let buy = BindingMath.sheetsToBuy(sheetCount: sheets, wastePercent: waste)
        return "\(sheets) × \(BindingMath.inches(1 + waste / 100)) = \(BindingMath.inches(buy.exact)). Buy \(buy.buy) sheets."
    }
}
