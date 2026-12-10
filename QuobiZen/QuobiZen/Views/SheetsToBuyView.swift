import SwiftUI

struct SheetsToBuyView: View {
    @State private var sheetsText = "12"
    @State private var wasteText = "10"

    var body: some View {
        FolioPageCanvas(title: "Sheets to Buy", showsBack: true) {
            Text("Waste covers a spoiled sheet and a trimming mistake. QuobiZen rounds the result up to a whole sheet.")
                .font(.subheadline)
                .foregroundColor(AppTheme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            readoutCard

            IndustrialCard(cornerRadius: 20, padding: 15) {
                VStack(alignment: .leading, spacing: 14) {
                    FolioWholeInput(title: "Sheets in the book", text: $sheetsText)
                    FolioDecimalInput(title: "Waste (%)", text: $wasteText)
                }
            }
        }
    }

    private var readoutCard: some View {
        IndustrialCard(cornerRadius: 22, padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center) {
                    Text("ORDER QUANTITY")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.orangeHi)
                    Spacer()
                    if let waste = BindingMath.parseDecimal(wasteText), waste >= 0 {
                        IndustrialUnitPill(text: "+\(BindingMath.inches(waste))% WASTE", tint: AppTheme.orangeHi)
                    }
                }

                if let order = computedOrder {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(order.buy)")
                            .font(.largeTitle.weight(.bold).monospacedDigit())
                            .foregroundColor(AppTheme.ink)
                        Text("sheets to buy")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(AppTheme.inkSecondary)
                    }

                    HStack(spacing: 10) {
                        orderWell(title: "EXACT CALC", value: BindingMath.inches(order.exact), tint: AppTheme.cobalt)
                        orderWell(title: "SPARE BUFFER", value: "+\(order.spare) sht", tint: AppTheme.signalGreen)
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

    private func orderWell(title: String, value: String, tint: Color) -> some View {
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

    private var computedOrder: (exact: Double, buy: Int, spare: Int)? {
        guard let sheets = BindingMath.parseWhole(sheetsText), sheets > 0,
              let waste = BindingMath.parseDecimal(wasteText), waste >= 0 else {
            return nil
        }
        let buy = BindingMath.sheetsToBuy(sheetCount: sheets, wastePercent: waste)
        return (buy.exact, buy.buy, max(0, buy.buy - sheets))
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
