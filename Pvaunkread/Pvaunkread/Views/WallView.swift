import SwiftUI

struct WallView: View {
    @State private var diameterText = "8"
    @State private var heightText = "6"
    @State private var thickText = "0.25"
    @State private var densityText = "0.072"

    var body: some View {
        PageScaffold(
            title: "Open wall",
            subtitle: "The wall is treated as a band: pi times the diameter through the middle of the wall, times height, times thickness. The floor is not included."
        ) {
            SoftDecimalField(title: "Outside diameter (in)", text: $diameterText)
            SoftDecimalField(title: "Height (in)", text: $heightText)
            SoftDecimalField(title: "Wall thickness (in)", text: $thickText)
            SoftDecimalField(title: "Density (lb/in³)", text: $densityText)
            ManualBlock(title: "Result", text: result)
            LimitNote()
        }
    }

    private var result: String {
        guard let diameter = ClayMath.parseDecimal(diameterText),
              let height = ClayMath.parseDecimal(heightText),
              let thick = ClayMath.parseDecimal(thickText),
              let density = ClayMath.parseDecimal(densityText),
              diameter > 0, height > 0, thick > 0, density > 0 else {
            return "Enter a diameter, a height, a thickness, and a density, all above 0."
        }
        guard let pounds = ClayMath.wallPounds(outsideDiameter: diameter, height: height, thickness: thick, density: density) else {
            return "The wall is thicker than the outside diameter."
        }
        let mean = diameter - thick
        return "Mean diameter \(ClayMath.trim(mean)) in. π × \(ClayMath.trim(mean)) × \(ClayMath.trim(height)) × \(ClayMath.trim(thick)) × \(ClayMath.trim(density)) = \(ClayMath.trim(pounds)) lb."
    }
}
