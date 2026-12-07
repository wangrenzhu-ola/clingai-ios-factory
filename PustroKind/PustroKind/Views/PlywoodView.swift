import SwiftUI

struct PlywoodView: View {
    @State private var projectLength = "10"
    @State private var projectWidth = "4"
    @State private var sheetLength = "8"
    @State private var sheetWidth = "4"

    var body: some View {
        PageScaffold(
            title: "Plywood sheets",
            subtitle: "Compare areas only. This does not nest odd offcuts, so a long narrow piece can need an extra sheet even when the area looks fine. Measure both rectangles in feet."
        ) {
            SoftDecimalField(title: "Project length (ft)", text: $projectLength)
            SoftDecimalField(title: "Project width (ft)", text: $projectWidth)
            SoftDecimalField(title: "Sheet length (ft)", text: $sheetLength)
            SoftDecimalField(title: "Sheet width (ft)", text: $sheetWidth)
            ManualBlock(title: "Result", text: result)
            LimitNote()
        }
    }

    private var result: String {
        guard let pL = LumberMath.parseDecimal(projectLength),
              let pW = LumberMath.parseDecimal(projectWidth),
              let sL = LumberMath.parseDecimal(sheetLength),
              let sW = LumberMath.parseDecimal(sheetWidth),
              let sheets = LumberMath.sheets(projectLength: pL, projectWidth: pW, sheetLength: sL, sheetWidth: sW) else {
            return "Enter a project and a sheet, each side above 0."
        }
        let project = pL * pW
        let sheet = sL * sW
        return "Project \(LumberMath.trim(project)) sq ft. One sheet \(LumberMath.trim(sheet)) sq ft. Buy \(sheets.count) sheet\(sheets.count == 1 ? "" : "s"), with \(LumberMath.trim(sheets.leftover)) sq ft of area left over if the pieces fit."
    }
}
