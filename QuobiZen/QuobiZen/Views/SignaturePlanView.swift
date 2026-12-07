import SwiftUI

struct SignaturePlanView: View {
    @State private var pagesText = "192"
    @State private var foldIndex = 2
    @State private var sheetsText = "6"

    var body: some View {
        PageScaffold(title: "Pages you need", showsBack: true) {
            Text("QuobiZen rounds up to a whole signature. Extra pages are blank leaves, not a trimmed partial section.")
                .foregroundColor(AppTheme.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
            SoftWholeField(title: "Pages you want", text: $pagesText)
            SoftChoice(title: "Folds", options: ["1 fold", "2 folds", "3 folds"], selection: $foldIndex)
            SoftWholeField(title: "Sheets in one signature", text: $sheetsText)
            SoftCard {
                Text("Result")
                    .font(.headline)
                    .foregroundColor(AppTheme.ink)
                Text(resultLine)
                    .foregroundColor(AppTheme.ink.opacity(0.82))
                    .fixedSize(horizontal: false, vertical: true)
            }
            AppLink(title: "Sheets to buy", subtitle: "Add a waste percent and round up", symbol: "plus.circle", destination: SheetsToBuyView())
        }
    }

    private var resultLine: String {
        let folds = foldIndex + 1
        guard let target = BindingMath.parseWhole(pagesText), target > 0,
              let sheets = BindingMath.parseWhole(sheetsText), sheets > 0 else {
            return "Enter the page count and the sheets in one signature."
        }
        let perSheet = BindingMath.pagesPerSheet(folds: folds)
        let perSignature = perSheet * sheets
        let signatures = BindingMath.signaturesNeeded(targetPages: target, folds: folds, sheetsPerSignature: sheets)
        let capacity = signatures * perSignature
        let blank = capacity - target
        return "\(sheets) sheets × \(perSheet) pages = \(perSignature) pages in one signature. \(target) pages need \(signatures) signatures, \(signatures * sheets) sheets, and \(capacity) page slots. \(blank) slots stay blank."
    }
}
