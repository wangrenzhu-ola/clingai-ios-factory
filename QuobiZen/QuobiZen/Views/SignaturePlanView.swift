import SwiftUI

struct SignaturePlanView: View {
    @State private var pagesText = "192"
    @State private var foldIndex = 2
    @State private var sheetsText = "6"

    var body: some View {
        FolioPageCanvas(title: "Signature Planner", showsBack: true) {
            Text("QuobiZen rounds up to a whole signature. Extra pages are blank leaves, not a trimmed partial section.")
                .font(.subheadline)
                .foregroundColor(AppTheme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            readoutCard

            IndustrialCard(cornerRadius: 20, padding: 15) {
                VStack(alignment: .leading, spacing: 14) {
                    FolioWholeInput(title: "Pages you want", text: $pagesText)
                    FolioOptionPicker(title: "Folds", options: ["1 fold", "2 folds", "3 folds"], selection: $foldIndex)
                    FolioWholeInput(title: "Sheets in one signature", text: $sheetsText)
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
                    Text("SIGNATURE LAYOUT")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.signalGreen)
                    Spacer()
                    IndustrialUnitPill(text: "\(pagesPerSheet) PP / SHT", tint: AppTheme.cobalt)
                }

                if let plan = computedPlan {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(plan.signatures) × \(plan.sheetsPerSignature)")
                            .font(.largeTitle.weight(.bold).monospacedDigit())
                            .foregroundColor(AppTheme.ink)
                        Text("sigs × sheets")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(AppTheme.inkSecondary)
                    }

                    HStack(spacing: 10) {
                        metricWell(title: "SHEETS", value: "\(plan.totalSheets)", tint: AppTheme.orangeHi)
                        metricWell(title: "SLOTS", value: "\(plan.capacity)", tint: AppTheme.cobalt)
                        metricWell(title: "BLANK", value: "\(plan.blank)", tint: AppTheme.signalGreen)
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

    private func metricWell(title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundColor(tint)
            Text(value)
                .font(.headline.weight(.bold).monospacedDigit())
                .foregroundColor(AppTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(AppTheme.well)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(AppTheme.rim, lineWidth: 1)
        )
    }

    private var folds: Int {
        foldIndex + 1
    }

    private var pagesPerSheet: Int {
        BindingMath.pagesPerSheet(folds: folds)
    }

    private var computedPlan: (signatures: Int, sheetsPerSignature: Int, totalSheets: Int, perSignature: Int, capacity: Int, blank: Int, target: Int)? {
        guard let target = BindingMath.parseWhole(pagesText), target > 0,
              let sheets = BindingMath.parseWhole(sheetsText), sheets > 0 else {
            return nil
        }
        let perSheet = BindingMath.pagesPerSheet(folds: folds)
        let perSignature = perSheet * sheets
        let signatures = BindingMath.signaturesNeeded(targetPages: target, folds: folds, sheetsPerSignature: sheets)
        let totalSheets = BindingMath.totalSheets(perSignature: sheets, signatures: signatures)
        let capacity = signatures * perSignature
        let blank = capacity - target
        return (signatures, sheets, totalSheets, perSignature, capacity, blank, target)
    }

    private var resultLine: String {
        guard let plan = computedPlan else {
            return "Enter the page count and the sheets in one signature."
        }
        return "\(plan.sheetsPerSignature) sheets × \(pagesPerSheet) pages = \(plan.perSignature) pages in one signature. \(plan.target) pages need \(plan.signatures) signatures, \(plan.totalSheets) sheets, and \(plan.capacity) page slots. \(plan.blank) slots stay blank."
    }
}
