import SwiftUI

struct ManualView: View {
    @EnvironmentObject private var store: TuneStore
    @State private var confirmClear = false

    var body: some View {
        PageScaffold(
            title: "Manual",
            subtitle: "QuevBruill divides 60 by a tempo and multiplies by beats and bars. It does not make a sound."
        ) {
            ManualBlock(
                title: "Beats and notes",
                text: "One quarter note is 60 / bpm seconds, or 60,000 / bpm milliseconds. At 120, that is 0.5 sec and 500 ms. An eighth is half, 250 ms. A sixteenth is 125 ms. A dotted quarter is 1.5 beats, 750 ms. An eighth-note triplet is one third of the quarter, about 166.7 ms."
            )
            ManualBlock(
                title: "A page of music",
                text: "Pass length = (60 / bpm) × beats per bar × bars. Thirty-two bars of 4/4 at 120 last 64 seconds, which is 1 min 4 sec. Three straight passes last 3 min 12 sec, with no gap between them. The meter is counted in quarter notes. A piece in 6/8 is not the same as six quarter notes."
            )
            ManualBlock(
                title: "Practice time",
                text: "Beats in a span = minutes × bpm. Bars = those beats divided by the beats in one bar, keeping only full bars. Three minutes at 120 in 4/4 is 90 bars. If you have 15 minutes and one pass is 64 seconds, you can play it 14 times and have 4 seconds left. A move from 100 to 120 is 20 percent faster. Four bars shrink from 9.6 sec to 8 sec."
            )
            ManualBlock(
                title: "Where the file lives",
                text: "Application Support/QuevBruill/tunes.json on this iPhone. There is no iCloud sync. Deleting the app deletes the file. Erase all data below does the same thing while the app stays installed."
            )
            QuietButton(title: "Erase all data", danger: true) { confirmClear = true }
            LimitNote()
        }
        .alert("Erase the tune file?", isPresented: $confirmClear) {
            Button("Cancel", role: .cancel) {}
            Button("Erase", role: .destructive) { store.clearAll() }
        } message: {
            Text("Every tune on this iPhone will be deleted.")
        }
    }
}
