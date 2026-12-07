import SwiftUI

struct DressedView: View {
    @State private var thickText = "2"
    @State private var widthText = "6"

    var body: some View {
        PageScaffold(
            title: "Dressed size",
            subtitle: "Common US softwood: 1 inch dresses to 0.75. From 2 through 7, subtract half an inch. From 8 through 24, subtract 0.75. Hardwood and metric stock do not follow this table."
        ) {
            SoftDecimalField(title: "Nominal thickness (in)", text: $thickText)
            SoftDecimalField(title: "Nominal width (in)", text: $widthText)
            ManualBlock(title: "Result", text: result)
            LimitNote()
        }
    }

    private var result: String {
        guard let thick = LumberMath.parseDecimal(thickText), let width = LumberMath.parseDecimal(widthText), thick > 0, width > 0 else {
            return "Enter a thickness and a width, both above 0."
        }
        guard let dressedThick = LumberMath.dressedInches(thick), let dressedWidth = LumberMath.dressedInches(width) else {
            return "Use whole nominal inches from 1 to 24. A size you already measured, such as 1.5, is left alone."
        }
        return "\(LumberMath.trim(thick)) × \(LumberMath.trim(width)) dresses to about \(LumberMath.trim(dressedThick)) × \(LumberMath.trim(dressedWidth)) in."
    }
}
