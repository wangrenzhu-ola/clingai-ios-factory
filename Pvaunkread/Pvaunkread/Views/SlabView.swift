import SwiftUI

struct SlabView: View {
    @State private var lengthText = "10"
    @State private var widthText = "6"
    @State private var shrinkText = "12"

    var body: some View {
        PageScaffold(
            title: "Slab both ways",
            subtitle: "A flat slab shrinks on both edges. This uses one percent for both, which is close enough for a plan and wrong if the clay was stretched harder one way."
        ) {
            SoftDecimalField(title: "Wet length (in)", text: $lengthText)
            SoftDecimalField(title: "Wet width (in)", text: $widthText)
            SoftDecimalField(title: "Shrinkage (%)", text: $shrinkText)
            ManualBlock(title: "Result", text: result)
            LimitNote()
        }
    }

    private var result: String {
        guard let length = ClayMath.parseDecimal(lengthText),
              let width = ClayMath.parseDecimal(widthText),
              let shrink = ClayMath.parseDecimal(shrinkText),
              length > 0, width > 0, shrink > 0, shrink < 80 else {
            return "Enter a length, a width, and a shrinkage percent above 0 and under 80."
        }
        let firedLength = ClayMath.fired(wet: length, shrinkPercent: shrink)
        let firedWidth = ClayMath.fired(wet: width, shrinkPercent: shrink)
        return "\(ClayMath.trim(length)) × \(ClayMath.trim(width)) in wet becomes \(ClayMath.trim(firedLength)) × \(ClayMath.trim(firedWidth)) in fired."
    }
}
