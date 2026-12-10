import SwiftUI

struct TempoView: View {
    @State private var bpmText = "120"

    var body: some View {
        QBPageScaffold(
            eyebrow: "QuevBruill",
            title: "Note lengths",
            subtitle: "A quarter note lasts 60 seconds divided by the tempo. Shorter notes are fractions of that beat. A dotted note adds half of itself.",
            showsBack: false
        ) {
            QBDecimalInput(title: "Tempo (bpm)", text: $bpmText)
            QBManualCard(title: "Result", text: result)
            QBNavLink(destination: TempoChangeView()) {
                QBSoftCard { QBLinkLabel(title: "Tempo change", detail: "Percent faster or slower, and a 4-bar phrase", symbol: "arrow.left.and.right") }
            }
            QBNavLink(destination: BarsFromClockView()) {
                QBSoftCard { QBLinkLabel(title: "Bars in a span", detail: "How many bars fit in a number of minutes", symbol: "clock") }
            }
            QBLimitNote()
        }
    }

    private var result: String {
        guard let bpm = TempoMath.parseDecimal(bpmText), bpm > 0 else {
            return "Enter a tempo above 0."
        }
        let quarter = TempoMath.milliseconds(bpm: bpm, beats: 1)
        let eighth = TempoMath.milliseconds(bpm: bpm, beats: 0.5)
        let sixteenth = TempoMath.milliseconds(bpm: bpm, beats: 0.25)
        let dotted = TempoMath.milliseconds(bpm: bpm, beats: 1.5)
        let triplet = TempoMath.milliseconds(bpm: bpm, beats: 1.0 / 3.0)
        return "Quarter \(TempoMath.trim(quarter)) ms. Eighth \(TempoMath.trim(eighth)) ms. Sixteenth \(TempoMath.trim(sixteenth)) ms. Dotted quarter \(TempoMath.trim(dotted)) ms. Eighth-note triplet \(TempoMath.trim(triplet)) ms."
    }
}
