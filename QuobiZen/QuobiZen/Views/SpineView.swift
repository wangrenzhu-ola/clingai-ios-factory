import SwiftUI

struct SpineView: View {
    @State private var sheetsText = "12"
    @State private var caliperText = "0.004"

    var body: some View {
        FolioPageCanvas(title: "Spine Caliper", showsBack: true) {
            Text("Nested sheets are counted once each. The thread and the kettle stitch are not added to the thickness.")
                .font(.subheadline)
                .foregroundColor(AppTheme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            readoutCard

            IndustrialCard(cornerRadius: 20, padding: 15) {
                VStack(alignment: .leading, spacing: 14) {
                    FolioWholeInput(title: "Total sheets", text: $sheetsText)
                    FolioDecimalInput(title: "Paper thickness (in)", text: $caliperText)
                }
            }

            BinderyLink(
                title: "Sheets to buy",
                subtitle: "Add a waste percent and round up",
                symbol: "plus.circle",
                destination: SheetsToBuyView()
            )
        }
    }

    private var readoutCard: some View {
        IndustrialCard(cornerRadius: 22, padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center) {
                    Text("SPINE THICKNESS")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.yellow)
                    Spacer()
                    if let spine = computedSpine {
                        IndustrialUnitPill(text: String(format: "%.2f mm", spine * 25.4), tint: AppTheme.yellow)
                    }
                }

                if let spine = computedSpine {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(BindingMath.inches(spine))\"")
                            .font(.largeTitle.weight(.bold).monospacedDigit())
                            .foregroundColor(AppTheme.ink)
                        Text("sewn block")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(AppTheme.inkSecondary)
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

    private var computedSpine: Double? {
        guard let sheets = BindingMath.parseWhole(sheetsText), sheets > 0,
              let caliper = BindingMath.parseDecimal(caliperText), caliper > 0 else {
            return nil
        }
        return BindingMath.spineInches(caliper: caliper, sheetCount: sheets)
    }

    private var resultLine: String {
        guard let sheets = BindingMath.parseWhole(sheetsText), sheets > 0,
              let caliper = BindingMath.parseDecimal(caliperText), caliper > 0 else {
            return "Enter the sheet count and the thickness of one sheet."
        }
        let spine = BindingMath.spineInches(caliper: caliper, sheetCount: sheets)
        return "\(sheets) × \(BindingMath.inches(caliper)) = \(BindingMath.inches(spine)) in."
    }
}
