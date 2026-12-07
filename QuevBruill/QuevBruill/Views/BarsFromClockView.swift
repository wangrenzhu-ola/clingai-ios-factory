import SwiftUI

struct BarsFromClockView: View {
    @State private var minutesText = "3"
    @State private var bpmText = "120"
    @State private var beatsText = "4"

    var body: some View {
        PageScaffold(
            title: "Bars in a span",
            subtitle: "Beats in the span are minutes times the tempo. Bars are those beats divided by the beats in one bar. A leftover beat is not a full bar."
        ) {
            SoftDecimalField(title: "Minutes", text: $minutesText)
            SoftDecimalField(title: "Tempo (bpm)", text: $bpmText)
            SoftDecimalField(title: "Beats per bar", text: $beatsText)
            ManualBlock(title: "Result", text: result)
            LimitNote()
        }
    }

    private var result: String {
        guard let minutes = TempoMath.parseDecimal(minutesText),
              let bpm = TempoMath.parseDecimal(bpmText),
              let beats = TempoMath.parseWhole(beatsText),
              minutes > 0, bpm > 0, beats > 0 else {
            return "Enter minutes and a tempo above 0, and a whole number of beats per bar."
        }
        let totalBeats = minutes * bpm
        let bars = Int((totalBeats / Double(beats)).rounded(.down))
        let used = Double(bars * beats)
        let leftover = totalBeats - used
        return "\(TempoMath.trim(minutes)) × \(TempoMath.trim(bpm)) = \(TempoMath.trim(totalBeats)) beats. / \(beats) = \(bars) full bars, with \(TempoMath.trim(leftover)) beat left over."
    }
}
