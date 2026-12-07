import SwiftUI

struct FeetView: View {
    @State private var thickText = "2"
    @State private var widthText = "6"
    @State private var lengthText = "8"
    @State private var countText = "4"

    var body: some View {
        PageScaffold(
            eyebrow: "TrioGyalt",
            title: "Board feet",
            subtitle: "Divide by 12 because board feet are based on a board 1 inch thick and 12 inches wide. Length stays in feet.",
            showsBack: false
        ) {
            SoftDecimalField(title: "Thickness (in)", text: $thickText)
            SoftDecimalField(title: "Width (in)", text: $widthText)
            SoftDecimalField(title: "Length (ft)", text: $lengthText)
            SoftDecimalField(title: "Count", text: $countText)
            ManualBlock(title: "Result", text: result)
            AppLink(destination: DressedView()) {
                SoftCard { SoftLinkLabel(title: "Dressed size", detail: "Nominal whole inches to a common softwood size", symbol: "rectangle") }
            }
            AppLink(destination: PlywoodView()) {
                SoftCard { SoftLinkLabel(title: "Plywood sheets", detail: "How many sheets cover a rectangle", symbol: "square") }
            }
            AppLink(destination: SticksView()) {
                SoftCard { SoftLinkLabel(title: "Sticks for a run", detail: "How many equal lengths cover a line", symbol: "ruler") }
            }
            LimitNote()
        }
    }

    private var result: String {
        guard let thick = LumberMath.parseDecimal(thickText),
              let width = LumberMath.parseDecimal(widthText),
              let length = LumberMath.parseDecimal(lengthText),
              let count = LumberMath.parseWhole(countText),
              thick > 0, width > 0, length > 0, count > 0 else {
            return "Enter a thickness, a width, a length, and a whole count, all above 0."
        }
        let feet = LumberMath.boardFeet(thicknessIn: thick, widthIn: width, lengthFt: length, count: count)
        return "\(LumberMath.trim(thick)) × \(LumberMath.trim(width)) × \(LumberMath.trim(length)) / 12 × \(count) = \(LumberMath.trim(feet)) board feet."
    }
}
