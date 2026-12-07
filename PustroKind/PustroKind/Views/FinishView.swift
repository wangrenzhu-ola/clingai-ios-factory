import SwiftUI

struct FinishView: View {
    @State private var widthText = "6"
    @State private var lengthText = "8"
    @State private var facesText = "2"
    @State private var coatsText = "2"
    @State private var coverText = "100"

    var body: some View {
        PageScaffold(
            eyebrow: "TrioGyalt",
            title: "Finish",
            subtitle: "Face area is width in feet times length, times the faces you coat, times the coats. Divide by the coverage printed on the can.",
            showsBack: false
        ) {
            SoftDecimalField(title: "Width (in)", text: $widthText)
            SoftDecimalField(title: "Length (ft)", text: $lengthText)
            SoftDecimalField(title: "Faces", text: $facesText)
            SoftDecimalField(title: "Coats", text: $coatsText)
            SoftDecimalField(title: "Can coverage (sq ft)", text: $coverText)
            ManualBlock(title: "Result", text: result)
            AppLink(destination: WasteView()) {
                SoftCard { SoftLinkLabel(title: "Waste allowance", detail: "Board feet times a factor above 1", symbol: "plus.circle") }
            }
            LimitNote()
        }
    }

    private var result: String {
        guard let width = LumberMath.parseDecimal(widthText),
              let length = LumberMath.parseDecimal(lengthText),
              let faces = LumberMath.parseWhole(facesText),
              let coats = LumberMath.parseWhole(coatsText),
              let cover = LumberMath.parseDecimal(coverText),
              width > 0, length > 0, faces > 0, faces <= 6, coats > 0, coats <= 6, cover > 0 else {
            return "Enter a width, a length, a coverage above 0, and whole faces and coats from 1 to 6."
        }
        let area = (width / 12) * length * Double(faces) * Double(coats)
        let cans = area / cover
        return "(\(LumberMath.trim(width)) / 12) × \(LumberMath.trim(length)) × \(faces) × \(coats) = \(LumberMath.trim(area)) sq ft. / \(LumberMath.trim(cover)) = \(LumberMath.trim(cans)) can."
    }
}
