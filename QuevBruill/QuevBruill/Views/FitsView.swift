import SwiftUI

struct FitsView: View {
    @State private var bpmText = "120"
    @State private var beatsText = "4"
    @State private var barsText = "32"
    @State private var minutesText = "15"

    var body: some View {
        QBPageScaffold(
            title: "Fits in the time",
            subtitle: "Divide the minutes you have by the length of one pass. Only full passes are counted. The leftover seconds are not another play-through."
        ) {
            QBDecimalInput(title: "Tempo (bpm)", text: $bpmText)
            QBDecimalInput(title: "Beats per bar", text: $beatsText)
            QBDecimalInput(title: "Bars", text: $barsText)
            QBDecimalInput(title: "Minutes you have", text: $minutesText)
            QBManualCard(title: "Result", text: result)
            QBLimitNote()
        }
    }

    private var result: String {
        guard let bpm = TempoMath.parseDecimal(bpmText),
              let beats = TempoMath.parseWhole(beatsText),
              let bars = TempoMath.parseWhole(barsText),
              let minutes = TempoMath.parseDecimal(minutesText),
              bpm > 0, beats > 0, bars > 0, minutes > 0 else {
            return "Enter a tempo and minutes above 0, and whole numbers for beats and bars."
        }
        let once = TempoMath.chartSeconds(bpm: bpm, beatsPerBar: beats, bars: bars)
        let available = minutes * 60
        let plays = Int((available / once).rounded(.down))
        let leftover = available - (Double(plays) * once)
        return "One pass is \(TempoMath.clock(once)). \(TempoMath.trim(minutes)) min holds \(plays) full passes, with \(TempoMath.clock(leftover)) left over."
    }
}
