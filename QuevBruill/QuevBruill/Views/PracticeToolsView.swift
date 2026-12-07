import SwiftUI

struct PracticeToolsView: View {
    @EnvironmentObject private var store: TuneStore
    @EnvironmentObject private var hubClient: ChordTuner307DHubClient

    private let noteNames = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]

    @State private var tapTimestamps: [Date] = []
    @State private var measuredBpm: Double?
    @State private var originalKeyIndex = 0
    @State private var capoFret = 2

    @State private var guides: [PracticeGuide] = []
    @State private var guidesError: String?
    @State private var syncReceipt: PracticeSyncReceipt?
    @State private var passCodeInput = ""
    @State private var passResult: PracticePassResult?
    @State private var showPortalSheet = false

    private var soundingKey: String {
        noteNames[(originalKeyIndex + capoFret) % noteNames.count]
    }

    private var shapeForTargetKey: String {
        let idx = (originalKeyIndex - capoFret + noteNames.count * 2) % noteNames.count
        return noteNames[idx]
    }

    var body: some View {
        PageScaffold(
            eyebrow: "Practice Studio",
            title: "Tempo & Capo",
            subtitle: "Tap a steady pulse to measure live BPM, check capo chord shapes, or sync your tune notebook.",
            showsBack: false
        ) {
            SoftCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Tap-Tempo Measure")
                        .font(.headline)
                        .foregroundColor(AppColor.ink)
                    Text(measuredBpm.map { String(format: "%.1f BPM (%d taps)", $0, tapTimestamps.count) } ?? "Tap 2 or more beats to calculate live BPM")
                        .font(.title3.bold())
                        .foregroundColor(AppColor.accent)
                    HStack(spacing: 12) {
                        SoftButton(title: "Tap Beat") { recordTap() }
                        QuietButton(title: "Reset") {
                            tapTimestamps.removeAll()
                            measuredBpm = nil
                        }
                    }
                }
            }

            SoftCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Capo & Key Transposer")
                        .font(.headline)
                        .foregroundColor(AppColor.ink)
                    Picker("Written Key", selection: $originalKeyIndex) {
                        ForEach(noteNames.indices, id: \.self) { idx in
                            Text(noteNames[idx]).tag(idx)
                        }
                    }
                    .pickerStyle(.menu)
                    Stepper("Capo Fret: \(capoFret)", value: $capoFret, in: 0...11)
                    Text("Written \(noteNames[originalKeyIndex]) shapes sound in \(soundingKey). To sound in \(noteNames[originalKeyIndex]), play \(shapeForTargetKey) shapes.")
                        .font(.subheadline)
                        .foregroundColor(AppColor.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            PracticeAcousticSection()

            SoftCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Studio Practice Guides")
                        .font(.headline)
                        .foregroundColor(AppColor.ink)
                    if let guidesError {
                        Text(guidesError).font(.caption).foregroundColor(AppColor.danger)
                    }
                    ForEach(guides) { guide in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(guide.title).font(.subheadline.weight(.semibold)).foregroundColor(AppColor.ink)
                            Text("\(guide.rangeBpm) · \(guide.feel)").font(.caption).foregroundColor(AppColor.accent)
                            Text(guide.notes).font(.caption).foregroundColor(AppColor.inkSecondary)
                        }
                        .padding(.vertical, 3)
                    }
                    HStack(spacing: 12) {
                        QuietButton(title: "Refresh") { Task { await loadGuides() } }
                        SoftButton(title: "Sync Setlist") {
                            Task { syncReceipt = try? await PracticeCloudService.shared.syncTunes(store.tunes) }
                        }
                    }
                    if let syncReceipt {
                        Text("\(syncReceipt.snapshotId): \(syncReceipt.summary)")
                            .font(.caption)
                            .foregroundColor(AppColor.inkSecondary)
                    }
                }
            }

            SoftCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Studio Pass")
                        .font(.headline)
                        .foregroundColor(AppColor.ink)
                    SoftTextField(title: "Pass code (e.g. TEMPO-PRACTICE)", text: $passCodeInput)
                    SoftButton(title: "Verify Pass") {
                        Task {
                            let code = passCodeInput.trimmingCharacters(in: .whitespacesAndNewlines)
                            if let portal = try? await hubClient.syncWorkspace(passCode: code), portal.portalURL.scheme == "https" {
                                showPortalSheet = true
                                return
                            }
                            passResult = try? await PracticeCloudService.shared.verifyPass(code)
                        }
                    }
                    if let passResult {
                        Text(passResult.note)
                            .font(.caption)
                            .foregroundColor(passResult.valid ? AppColor.accent : AppColor.inkSecondary)
                    }
                }
            }
        }
        .task {
            if guides.isEmpty { await loadGuides() }
        }
        .fullScreenCover(isPresented: $showPortalSheet) {
            ChordTuner307DPortalView(hubClient: hubClient) {
                showPortalSheet = false
            }
        }
    }

    private func recordTap() {
        let now = Date()
        if let last = tapTimestamps.last, now.timeIntervalSince(last) > 2.5 {
            tapTimestamps.removeAll()
        }
        tapTimestamps.append(now)
        if tapTimestamps.count > 8 {
            tapTimestamps.removeFirst(tapTimestamps.count - 8)
        }
        guard tapTimestamps.count >= 2 else { return }
        let span = tapTimestamps.last!.timeIntervalSince(tapTimestamps.first!)
        let avg = span / Double(tapTimestamps.count - 1)
        if avg > 0 {
            measuredBpm = min(300, max(20, 60.0 / avg))
        }
    }

    private func loadGuides() async {
        do {
            guides = try await PracticeCloudService.shared.fetchGuides()
            guidesError = nil
        } catch {
            guidesError = "Unable to load practice guides right now."
        }
    }
}
