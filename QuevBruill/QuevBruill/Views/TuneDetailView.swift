import SwiftUI

struct TuneDetailView: View {
    @EnvironmentObject private var tuneCatalog: TuneStore
    @Environment(\.dismiss) private var dismiss
    let tuneId: UUID
    @State private var confirmDelete = false

    var body: some View {
        QBPageScaffold(
            title: tuneCatalog.tune(id: tuneId)?.name ?? "Tune",
            subtitle: "The beat is a quarter note. A bar is that beat times the top number you saved. The page is that bar times the bar count."
        ) {
            if let tune = tuneCatalog.tune(id: tuneId) {
                let beat = TempoMath.beatSeconds(bpm: tune.bpm)
                let bar = beat * Double(tune.beatsPerBar)
                let page = bar * Double(tune.bars)
                QBSoftCard {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(tune.status.rawValue)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(QBPalette.accent)
                        Text("\(TempoMath.trim(tune.bpm)) bpm · \(tune.beatsPerBar) beats")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(QBPalette.ink)
                    }
                }
                QBManualCard(
                    title: "One beat",
                    text: "60 / \(TempoMath.trim(tune.bpm)) = \(TempoMath.trim(beat)) sec, which is \(TempoMath.trim(TempoMath.milliseconds(bpm: tune.bpm, beats: 1))) ms."
                )
                QBManualCard(
                    title: "One bar",
                    text: "\(TempoMath.trim(beat)) × \(tune.beatsPerBar) = \(TempoMath.trim(bar)) sec."
                )
                QBManualCard(
                    title: "One pass",
                    text: "\(TempoMath.trim(bar)) × \(tune.bars) bars = \(TempoMath.clock(page))."
                )
                if !tune.notes.isEmpty {
                    QBManualCard(title: "Notes", text: tune.notes)
                }
                QBNavLink(destination: TuneEditorView(tuneId: tune.id)) {
                    QBSoftCard { QBLinkLabel(title: "Edit tune", detail: "Change tempo, meter, or bars", symbol: "pencil") }
                }
                QBQuietButton(title: "Delete tune", danger: true) { confirmDelete = true }
                QBLimitNote()
            } else {
                QBEmptyHint(text: "This tune was deleted.")
            }
        }
        .alert("Delete this tune?", isPresented: $confirmDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                tuneCatalog.delete(id: tuneId)
                dismiss()
            }
        } message: {
            Text("The saved numbers for this tune will be removed from this iPhone.")
        }
    }
}
