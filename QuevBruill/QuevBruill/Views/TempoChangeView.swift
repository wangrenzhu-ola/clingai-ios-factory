import SwiftUI

struct TempoChangeView: View {
    @State private var oldText = "100"
    @State private var newText = "120"
    @State private var beatsText = "4"

    var body: some View {
        PageScaffold(
            title: "Tempo change",
            subtitle: "Percent is the new tempo minus the old one, divided by the old one. A phrase of four bars shows how much clock time that percent removes or adds."
        ) {
            SoftDecimalField(title: "Old tempo (bpm)", text: $oldText)
            SoftDecimalField(title: "New tempo (bpm)", text: $newText)
            SoftDecimalField(title: "Beats per bar", text: $beatsText)
            ManualBlock(title: "Result", text: result)
            LimitNote()
        }
    }

    private var result: String {
        guard let old = TempoMath.parseDecimal(oldText),
              let new = TempoMath.parseDecimal(newText),
              let beats = TempoMath.parseWhole(beatsText),
              old > 0, new > 0, beats > 0 else {
            return "Enter two tempos above 0 and a whole number of beats per bar."
        }
        let percent = (new - old) / old * 100
        let before = TempoMath.chartSeconds(bpm: old, beatsPerBar: beats, bars: 4)
        let after = TempoMath.chartSeconds(bpm: new, beatsPerBar: beats, bars: 4)
        let direction = percent >= 0 ? "faster" : "slower"
        return "(\(TempoMath.trim(new)) − \(TempoMath.trim(old))) / \(TempoMath.trim(old)) × 100 = \(TempoMath.trim(percent))% \(direction). Four bars go from \(TempoMath.clock(before)) to \(TempoMath.clock(after))."
    }
}
