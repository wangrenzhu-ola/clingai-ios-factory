import SwiftUI

struct RepeatsView: View {
    @State private var bpmText = "120"
    @State private var beatsText = "4"
    @State private var barsText = "32"
    @State private var timesText = "3"

    var body: some View {
        QBPageScaffold(
            title: "Repeats",
            subtitle: "Multiply one pass by how many times you will play it straight through. A gap between passes is not added."
        ) {
            QBDecimalInput(title: "Tempo (bpm)", text: $bpmText)
            QBDecimalInput(title: "Beats per bar", text: $beatsText)
            QBDecimalInput(title: "Bars", text: $barsText)
            QBDecimalInput(title: "Times through", text: $timesText)
            QBManualCard(title: "Result", text: result)
            QBLimitNote()
        }
    }

    private var result: String {
        guard let bpm = TempoMath.parseDecimal(bpmText),
              let beats = TempoMath.parseWhole(beatsText),
              let bars = TempoMath.parseWhole(barsText),
              let times = TempoMath.parseWhole(timesText),
              bpm > 0, beats > 0, bars > 0, times > 0 else {
            return "Enter a tempo above 0, and whole numbers for beats, bars, and times."
        }
        let once = TempoMath.chartSeconds(bpm: bpm, beatsPerBar: beats, bars: bars)
        let all = once * Double(times)
        return "One pass is \(TempoMath.clock(once)). × \(times) = \(TempoMath.clock(all))."
    }
}
