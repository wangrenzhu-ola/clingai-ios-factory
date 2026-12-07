import SwiftUI

struct SpineView: View {
    @State private var sheetsText = "12"
    @State private var caliperText = "0.004"

    var body: some View {
        PageScaffold(title: "Spine", showsBack: true) {
            Text("Nested sheets are counted once each. The thread and the kettle stitch are not added to the thickness.")
                .foregroundColor(AppTheme.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
            SoftWholeField(title: "Total sheets", text: $sheetsText)
            SoftDecimalField(title: "Paper thickness (in)", text: $caliperText)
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
              let caliper = BindingMath.parseDecimal(caliperText), caliper > 0 else {
            return "Enter the sheet count and the thickness of one sheet."
        }
        let spine = BindingMath.spineInches(caliper: caliper, sheetCount: sheets)
        return "\(sheets) × \(BindingMath.inches(caliper)) = \(BindingMath.inches(spine)) in."
    }
}
