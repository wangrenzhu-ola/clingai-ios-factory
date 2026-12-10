import SwiftUI

struct TuneEditorView: View {
    @EnvironmentObject private var tuneCatalog: TuneStore
    @Environment(\.dismiss) private var dismiss
    let tuneId: UUID?

    @State private var draft = TunePiece(
        id: UUID(),
        name: "",
        bpm: 120,
        beatsPerBar: 4,
        bars: 32,
        notes: "",
        status: .learning,
        sortOrder: 0
    )
    @State private var bpmText = "120"
    @State private var beatsText = "4"
    @State private var barsText = "32"
    @State private var validationAlert: QBNotice?
    @State private var didLoad = false

    var body: some View {
        QBPageScaffold(
            title: tuneId == nil ? "New tune" : "Edit tune",
            subtitle: "The filled-in numbers are 120 beats per minute, 4 beats in a bar, and 32 bars. One quarter note is half a second, so the page lasts 1 min 4 sec. The meter bottom is treated as a quarter note."
        ) {
            QBTextInput(title: "Name", text: $draft.name)
            QBChoiceRow(title: "Status", selection: $draft.status, options: Array(TuneStatus.allCases), name: { $0.rawValue })
            QBDecimalInput(title: "Tempo (bpm)", text: $bpmText)
            QBDecimalInput(title: "Beats per bar", text: $beatsText)
            QBDecimalInput(title: "Bars", text: $barsText)
            QBTextInput(title: "Notes", text: $draft.notes)
            preview
            QBSoftButton(title: "Save tune") { save() }
            QBLimitNote()
        }
        .onAppear(perform: loadIfNeeded)
        .alert(item: $validationAlert) { item in
            Alert(title: Text("Cannot save"), message: Text(item.message), dismissButton: .default(Text("OK")))
        }
    }

    @ViewBuilder
    private var preview: some View {
        if let bpm = TempoMath.parseDecimal(bpmText),
           let beats = TempoMath.parseWhole(beatsText),
           let bars = TempoMath.parseWhole(barsText),
           bpm > 0, beats > 0, bars > 0 {
            let seconds = TempoMath.chartSeconds(bpm: bpm, beatsPerBar: beats, bars: bars)
            QBManualCard(
                title: "Preview",
                text: "60 / \(TempoMath.trim(bpm)) = \(TempoMath.trim(TempoMath.beatSeconds(bpm: bpm))) sec per beat. × \(beats) × \(bars) = \(TempoMath.clock(seconds))."
            )
        } else {
            QBEmptyHint(text: "Enter a tempo above 0, and whole numbers for beats per bar and bars.")
        }
    }

    private func loadIfNeeded() {
        guard !didLoad else { return }
        didLoad = true
        guard let tuneId = tuneId, let existing = tuneCatalog.tune(id: tuneId) else { return }
        draft = existing
        bpmText = TempoMath.trim(existing.bpm)
        beatsText = "\(existing.beatsPerBar)"
        barsText = "\(existing.bars)"
    }

    private func save() {
        guard let bpm = TempoMath.parseDecimal(bpmText),
              let beats = TempoMath.parseWhole(beatsText),
              let bars = TempoMath.parseWhole(barsText) else {
            validationAlert = QBNotice(message: "Tempo must be a number. Beats and bars must be whole numbers.")
            return
        }
        draft.bpm = bpm
        draft.beatsPerBar = beats
        draft.bars = bars
        if let message = tuneCatalog.upsert(draft) {
            validationAlert = QBNotice(message: message)
            return
        }
        dismiss()
    }
}
