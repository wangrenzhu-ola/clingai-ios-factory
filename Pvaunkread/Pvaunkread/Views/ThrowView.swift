import SwiftUI

struct ThrowView: View {
    @State private var firedText = "7"
    @State private var shrinkText = "12"

    var body: some View {
        PageScaffold(
            title: "Size to throw",
            subtitle: "Start from the finished size you want. Divide by the fraction that remains. At 12 percent, you divide by 0.88."
        ) {
            SoftDecimalField(title: "Fired size you want (in)", text: $firedText)
            SoftDecimalField(title: "Shrinkage (%)", text: $shrinkText)
            ManualBlock(title: "Result", text: result)
            LimitNote()
        }
    }

    private var result: String {
        guard let fired = ClayMath.parseDecimal(firedText),
              let shrink = ClayMath.parseDecimal(shrinkText),
              fired > 0, shrink > 0, shrink < 80,
              let wet = ClayMath.wet(fired: fired, shrinkPercent: shrink) else {
            return "Enter a fired size above 0 and a shrinkage percent above 0 and under 80."
        }
        let keep = 1 - shrink / 100
        return "\(ClayMath.trim(fired)) / \(ClayMath.trim(keep)) = \(ClayMath.trim(wet)) in wet."
    }
}
