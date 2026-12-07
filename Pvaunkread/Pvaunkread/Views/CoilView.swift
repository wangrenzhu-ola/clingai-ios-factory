import SwiftUI

struct CoilView: View {
    @State private var diameterText = "8"
    @State private var heightText = "6"
    @State private var coilText = "0.5"

    var body: some View {
        PageScaffold(
            title: "Coil length",
            subtitle: "Turns are the height divided by the coil thickness. Each turn is pi times the diameter through the middle of the coil. Coils squash, so cut a little extra."
        ) {
            SoftDecimalField(title: "Outside diameter (in)", text: $diameterText)
            SoftDecimalField(title: "Wall height (in)", text: $heightText)
            SoftDecimalField(title: "Coil thickness (in)", text: $coilText)
            ManualBlock(title: "Result", text: result)
            LimitNote()
        }
    }

    private var result: String {
        guard let diameter = ClayMath.parseDecimal(diameterText),
              let height = ClayMath.parseDecimal(heightText),
              let coil = ClayMath.parseDecimal(coilText),
              diameter > coil, height > 0, coil > 0 else {
            return "Enter an outside diameter larger than the coil, and a height and coil thickness above 0."
        }
        let turns = height / coil
        let mean = diameter - coil
        let each = Double.pi * mean
        let total = each * turns
        return "\(ClayMath.trim(height)) / \(ClayMath.trim(coil)) = \(ClayMath.trim(turns)) turns. Each is about \(ClayMath.trim(each)) in. Total \(ClayMath.trim(total)) in, about \(ClayMath.trim(total / 12)) ft."
    }
}
