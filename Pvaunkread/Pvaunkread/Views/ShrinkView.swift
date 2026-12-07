import SwiftUI

struct ShrinkView: View {
    @State private var wetText = "8"
    @State private var firedText = "7.04"

    var body: some View {
        PageScaffold(
            eyebrow: "Pvaunkread",
            title: "Shrinkage",
            subtitle: "Measure the same line wet and after the firing. Percent is the inches lost, divided by the wet inches.",
            showsBack: false
        ) {
            SoftDecimalField(title: "Wet length (in)", text: $wetText)
            SoftDecimalField(title: "Fired length (in)", text: $firedText)
            ManualBlock(title: "Result", text: result)
            AppLink(destination: ThrowView()) {
                SoftCard { SoftLinkLabel(title: "Size to throw", detail: "How big the wet piece must be", symbol: "arrow.up.left") }
            }
            AppLink(destination: SlabView()) {
                SoftCard { SoftLinkLabel(title: "Slab both ways", detail: "Shrink a rectangle on length and width", symbol: "rectangle") }
            }
            LimitNote()
        }
    }

    private var result: String {
        guard let wet = ClayMath.parseDecimal(wetText), let fired = ClayMath.parseDecimal(firedText) else {
            return "Enter a wet length and a fired length."
        }
        guard let percent = ClayMath.shrinkPercent(wet: wet, fired: fired) else {
            return "The fired length must be shorter than the wet length, and both must be above 0."
        }
        return "(\(ClayMath.trim(wet)) − \(ClayMath.trim(fired))) / \(ClayMath.trim(wet)) × 100 = \(ClayMath.trim(percent))%."
    }
}
