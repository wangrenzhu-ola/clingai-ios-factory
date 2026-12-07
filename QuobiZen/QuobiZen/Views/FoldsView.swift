import SwiftUI

struct FoldsView: View {
    @State private var widthText = "17"
    @State private var heightText = "11"
    @State private var foldIndex = 2

    var body: some View {
        PageScaffold(title: "Folds", showsBack: false) {
            Text("Each fold halves the longer side. One fold is 4 pages, two folds are 8, and three folds are 16.")
                .foregroundColor(AppTheme.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
            SoftDecimalField(title: "Sheet width (in)", text: $widthText)
            SoftDecimalField(title: "Sheet height (in)", text: $heightText)
            SoftChoice(title: "Folds", options: ["1 fold", "2 folds", "3 folds"], selection: $foldIndex)
            SoftCard {
                Text("Result")
                    .font(.headline)
                    .foregroundColor(AppTheme.ink)
                Text(resultLine)
                    .foregroundColor(AppTheme.ink.opacity(0.82))
                    .fixedSize(horizontal: false, vertical: true)
            }
            AppLink(title: "Pages you need", subtitle: "How many signatures cover a page count", symbol: "square.stack", destination: SignaturePlanView())
            AppLink(title: "Spine", subtitle: "Thickness from sheet count and caliper", symbol: "rectangle.split.2x1", destination: SpineView())
        }
    }

    private var resultLine: String {
        let folds = foldIndex + 1
        guard let width = BindingMath.parseDecimal(widthText), let height = BindingMath.parseDecimal(heightText), width > 0, height > 0 else {
            return "Enter both sides of the sheet."
        }
        let page = BindingMath.pageSize(width: width, height: height, folds: folds)
        let pages = BindingMath.pagesPerSheet(folds: folds)
        return "\(folds) folds make \(pages) pages on each sheet. The page is \(BindingMath.inches(page.width)) × \(BindingMath.inches(page.height)) in."
    }
}
