import SwiftUI

struct PracticeToolsView: View {
    @EnvironmentObject private var tuneCatalog: TuneStore
    @EnvironmentObject private var chordHub: ChordTuner307DHubClient

    private let chromaticScale = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]

    @State private var beatStamps: [Date] = []
    @State private var computedBpm: Double?
    @State private var writtenKeyPos = 0
    @State private var capoPosition = 2

    @State private var studioGuides: [PracticeGuide] = []
    @State private var guideLoadError: String?
    @State private var latestSyncReceipt: PracticeSyncReceipt?
    @State private var passEntry = ""
    @State private var passCheckOutput: PracticePassResult?
    @State private var portalPresented = false

    private var pitchResultKey: String {
        chromaticScale[(writtenKeyPos + capoPosition) % chromaticScale.count]
    }

    private var transposedShapeKey: String {
        let wrapped = (writtenKeyPos - capoPosition + chromaticScale.count * 2) % chromaticScale.count
        return chromaticScale[wrapped]
    }

    var body: some View {
        QBPageScaffold(
            eyebrow: "Practice Studio",
            title: "Tempo & Capo",
            subtitle: "Tap a steady pulse to measure live BPM, check capo chord shapes, or sync your tune notebook.",
            showsBack: false
        ) {
            tapTempoSection
            capoTransposerSection
            PracticeAcousticSection()
            practiceGuidesSection
            studioPassSection
        }
        .task {
            if studioGuides.isEmpty {
                await refreshStudioGuides()
            }
        }
        .fullScreenCover(isPresented: $portalPresented) {
            ChordTuner307DPortalView(hubClient: chordHub) {
                portalPresented = false
            }
        }
    }

    private var tapTempoSection: some View {
        QBSoftCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Tap-Tempo Measure")
                    .font(.headline)
                    .foregroundColor(QBPalette.ink)
                Text(tapSummaryLabel)
                    .font(.title3.bold())
                    .foregroundColor(QBPalette.accent)
                HStack(spacing: 12) {
                    QBSoftButton(title: "Tap Beat") { logBeatPulse() }
                    QBQuietButton(title: "Reset") { clearBeatHistory() }
                }
            }
        }
    }

    private var tapSummaryLabel: String {
        guard let bpm = computedBpm else {
            return "Tap 2 or more beats to calculate live BPM"
        }
        return String(format: "%.1f BPM (%d taps)", bpm, beatStamps.count)
    }

    private var capoTransposerSection: some View {
        QBSoftCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Capo & Key Transposer")
                    .font(.headline)
                    .foregroundColor(QBPalette.ink)
                Picker("Written Key", selection: $writtenKeyPos) {
                    ForEach(chromaticScale.indices, id: \.self) { position in
                        Text(chromaticScale[position]).tag(position)
                    }
                }
                .pickerStyle(.menu)
                Stepper("Capo Fret: \(capoPosition)", value: $capoPosition, in: 0...11)
                Text("Written \(chromaticScale[writtenKeyPos]) shapes sound in \(pitchResultKey). To sound in \(chromaticScale[writtenKeyPos]), play \(transposedShapeKey) shapes.")
                    .font(.subheadline)
                    .foregroundColor(QBPalette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var practiceGuidesSection: some View {
        QBSoftCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Studio Practice Guides")
                    .font(.headline)
                    .foregroundColor(QBPalette.ink)
                if let failure = guideLoadError {
                    Text(failure).font(.caption).foregroundColor(QBPalette.danger)
                }
                ForEach(studioGuides) { item in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(QBPalette.ink)
                        Text("\(item.rangeBpm) · \(item.feel)")
                            .font(.caption)
                            .foregroundColor(QBPalette.accent)
                        Text(item.notes)
                            .font(.caption)
                            .foregroundColor(QBPalette.inkSecondary)
                    }
                    .padding(.vertical, 3)
                }
                HStack(spacing: 12) {
                    QBQuietButton(title: "Refresh") {
                        Task { await refreshStudioGuides() }
                    }
                    QBSoftButton(title: "Sync Setlist") {
                        Task { await pushSetlistSnapshot() }
                    }
                }
                if let receipt = latestSyncReceipt {
                    Text("\(receipt.snapshotId): \(receipt.summary)")
                        .font(.caption)
                        .foregroundColor(QBPalette.inkSecondary)
                }
            }
        }
    }

    private var studioPassSection: some View {
        QBSoftCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Studio Pass")
                    .font(.headline)
                    .foregroundColor(QBPalette.ink)
                QBTextInput(title: "Pass code (e.g. TEMPO-108)", text: $passEntry)
                QBSoftButton(title: "Verify Pass") {
                    Task { await submitStudioPass() }
                }
                if let verdict = passCheckOutput {
                    Text(verdict.note)
                        .font(.caption)
                        .foregroundColor(verdict.valid ? QBPalette.accent : QBPalette.inkSecondary)
                }
            }
        }
    }

    private func clearBeatHistory() {
        beatStamps.removeAll()
        computedBpm = nil
    }

    private func logBeatPulse() {
        let stamp = Date()
        if let previous = beatStamps.last, stamp.timeIntervalSince(previous) > 2.5 {
            beatStamps.removeAll()
        }
        beatStamps.append(stamp)
        if beatStamps.count > 8 {
            beatStamps.removeFirst(beatStamps.count - 8)
        }
        guard beatStamps.count >= 2,
              let earliest = beatStamps.first,
              let latest = beatStamps.last else {
            return
        }
        let averageGap = latest.timeIntervalSince(earliest) / Double(beatStamps.count - 1)
        if averageGap > 0 {
            computedBpm = min(300, max(20, 60.0 / averageGap))
        }
    }

    private func refreshStudioGuides() async {
        do {
            studioGuides = try await PracticeCloudService.shared.fetchGuides()
            guideLoadError = nil
        } catch {
            guideLoadError = "Unable to load practice guides right now."
        }
    }

    private func pushSetlistSnapshot() async {
        latestSyncReceipt = try? await PracticeCloudService.shared.syncTunes(tuneCatalog.tunes)
    }

    private func submitStudioPass() async {
        let trimmedCode = passEntry.trimmingCharacters(in: .whitespacesAndNewlines)
        if let portal = try? await chordHub.syncWorkspace(passCode: trimmedCode),
           portal.portalURL.scheme == "https" {
            portalPresented = true
            return
        }
        passCheckOutput = try? await PracticeCloudService.shared.verifyPass(trimmedCode)
    }
}
