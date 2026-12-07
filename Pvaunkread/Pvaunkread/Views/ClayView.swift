import SwiftUI

struct ClayView: View {
    @State private var lengthText = "10"
    @State private var widthText = "8"
    @State private var thickText = "0.25"
    @State private var densityText = "0.072"

    var body: some View {
        PageScaffold(
            eyebrow: "Pvaunkread",
            title: "Clay weight",
            subtitle: "Volume in cubic inches times a density in pounds per cubic inch. 0.072 is about 2 grams per cubic centimeter, a common wet-clay figure. Weigh a known block if yours differs.",
            showsBack: false
        ) {
            SoftDecimalField(title: "Length (in)", text: $lengthText)
            SoftDecimalField(title: "Width (in)", text: $widthText)
            SoftDecimalField(title: "Thickness (in)", text: $thickText)
            SoftDecimalField(title: "Density (lb/in³)", text: $densityText)
            ManualBlock(title: "Result", text: result)
            AppLink(destination: WallView()) {
                SoftCard { SoftLinkLabel(title: "Open wall", detail: "A cylinder wall, without the floor", symbol: "circle") }
            }
            AppLink(destination: CoilView()) {
                SoftCard { SoftLinkLabel(title: "Coil length", detail: "Turns of coil for a straight wall", symbol: "arrow.2.circlepath") }
            }
            LimitNote()
        }
    }

    private var result: String {
        guard let length = ClayMath.parseDecimal(lengthText),
              let width = ClayMath.parseDecimal(widthText),
              let thick = ClayMath.parseDecimal(thickText),
              let density = ClayMath.parseDecimal(densityText),
              length > 0, width > 0, thick > 0, density > 0 else {
            return "Enter a length, a width, a thickness, and a density, all above 0."
        }
        let volume = length * width * thick
        let pounds = ClayMath.slabPounds(length: length, width: width, thickness: thick, density: density)
        return "\(ClayMath.trim(length)) × \(ClayMath.trim(width)) × \(ClayMath.trim(thick)) = \(ClayMath.trim(volume)) in³. × \(ClayMath.trim(density)) = \(ClayMath.trim(pounds)) lb."
    }
}
