import SwiftUI

struct ChartTimeView: View {
    @State private var bpmText = "120"
    @State private var beatsText = "4"
    @State private var barsText = "32"

    var body: some View {
        QBPageScaffold(
            eyebrow: "QuevBruill",
            title: "Chart time",
            subtitle: "One pass is the beat length times the beats in a bar times the number of bars. Repeats and fermatas are not included unless you add bars for them.",
            showsBack: false
        ) {
            QBDecimalInput(title: "Tempo (bpm)", text: $bpmText)
            QBDecimalInput(title: "Beats per bar", text: $beatsText)
            QBDecimalInput(title: "Bars", text: $barsText)
            QBManualCard(title: "Result", text: result)
            QBNavLink(destination: RepeatsView()) {
                QBSoftCard { QBLinkLabel(title: "Repeats", detail: "The same pass played several times", symbol: "arrow.2.circlepath") }
            }
            QBNavLink(destination: FitsView()) {
                QBSoftCard { QBLinkLabel(title: "Fits in the time", detail: "How many full passes fit in the minutes you have", symbol: "clock") }
            }
            QBLimitNote()
        }
    }

    private var result: String {
        guard let bpm = TempoMath.parseDecimal(bpmText),
              let beats = TempoMath.parseWhole(beatsText),
              let bars = TempoMath.parseWhole(barsText),
              bpm > 0, beats > 0, bars > 0 else {
            return "Enter a tempo above 0, and whole numbers for beats and bars."
        }
        let seconds = TempoMath.chartSeconds(bpm: bpm, beatsPerBar: beats, bars: bars)
        return "60 / \(TempoMath.trim(bpm)) × \(beats) × \(bars) = \(TempoMath.clock(seconds))."
    }
}
