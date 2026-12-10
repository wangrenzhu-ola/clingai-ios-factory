import SwiftUI

struct QBManualView: View {
    @EnvironmentObject private var tuneCatalog: TuneStore
    @State private var showErasePrompt = false

    var body: some View {
        QBPageScaffold(
            title: "Manual",
            subtitle: "QuevBruill divides 60 by a tempo and multiplies by beats and bars. It does not make a sound."
        ) {
            QBManualCard(
                title: "Beats and notes",
                text: "One quarter note is 60 / bpm seconds, or 60,000 / bpm milliseconds. At 120, that is 0.5 sec and 500 ms. An eighth is half, 250 ms. A sixteenth is 125 ms. A dotted quarter is 1.5 beats, 750 ms. An eighth-note triplet is one third of the quarter, about 166.7 ms."
            )
            QBManualCard(
                title: "A page of music",
                text: "Pass length = (60 / bpm) × beats per bar × bars. Thirty-two bars of 4/4 at 120 last 64 seconds, which is 1 min 4 sec. Three straight passes last 3 min 12 sec, with no gap between them. The meter is counted in quarter notes. A piece in 6/8 is not the same as six quarter notes."
            )
            QBManualCard(
                title: "Practice time",
                text: "Beats in a span = minutes × bpm. Bars = those beats divided by the beats in one bar, keeping only full bars. Three minutes at 120 in 4/4 is 90 bars. If you have 15 minutes and one pass is 64 seconds, you can play it 14 times and have 4 seconds left. A move from 100 to 120 is 20 percent faster. Four bars shrink from 9.6 sec to 8 sec."
            )
            QBManualCard(
                title: "Where the file lives",
                text: "Local charts stay in Application Support/QuevBruill/tunes.json on this iPhone with no automatic iCloud sync; nothing leaves your device unless you explicitly tap Sync Setlist in Studio. Deleting the app deletes the file, and Erase all data below clears it while the app stays installed."
            )
            QBQuietButton(title: "Erase all data", danger: true) { showErasePrompt = true }
            QBLimitNote()
        }
        .alert("Erase the tune file?", isPresented: $showErasePrompt) {
            Button("Cancel", role: .cancel) {}
            Button("Erase", role: .destructive) { tuneCatalog.clearAll() }
        } message: {
            Text("Every tune on this iPhone will be deleted.")
        }
    }
}
