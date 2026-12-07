import SwiftUI

struct SticksView: View {
    @State private var runText = "27"
    @State private var stickText = "8"

    var body: some View {
        PageScaffold(
            title: "Sticks for a run",
            subtitle: "A run that is not an even multiple of the stick needs one more stick. Offcuts from one stick are not joined into the next gap."
        ) {
            SoftDecimalField(title: "Run to cover (ft)", text: $runText)
            SoftDecimalField(title: "One stick (ft)", text: $stickText)
            ManualBlock(title: "Result", text: result)
            LimitNote()
        }
    }

    private var result: String {
        guard let run = LumberMath.parseDecimal(runText), let stick = LumberMath.parseDecimal(stickText), run > 0, stick > 0 else {
            return "Enter a run and a stick length, both above 0."
        }
        let count = Int((run / stick).rounded(.up))
        let bought = Double(count) * stick
        return "\(LumberMath.trim(run)) / \(LumberMath.trim(stick)) needs \(count) sticks. You buy \(LumberMath.trim(bought)) ft and have \(LumberMath.trim(bought - run)) ft left over."
    }
}
