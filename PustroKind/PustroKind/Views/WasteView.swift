import SwiftUI

struct WasteView: View {
    @State private var feetText = "32"
    @State private var factorText = "1.15"

    var body: some View {
        PageScaffold(
            title: "Waste allowance",
            subtitle: "Multiply the board feet you measured by a factor for offcuts. 1.10 is a tidy job. 1.15 leaves a little more. 1.00 buys exactly the net."
        ) {
            SoftDecimalField(title: "Net board feet", text: $feetText)
            SoftDecimalField(title: "Factor", text: $factorText)
            ManualBlock(title: "Result", text: result)
            LimitNote()
        }
    }

    private var result: String {
        guard let feet = LumberMath.parseDecimal(feetText), let factor = LumberMath.parseDecimal(factorText), feet > 0, factor >= 1, factor <= 2 else {
            return "Enter board feet above 0 and a factor from 1 to 2."
        }
        return "\(LumberMath.trim(feet)) × \(LumberMath.trim(factor)) = \(LumberMath.trim(feet * factor)) board feet to buy."
    }
}
