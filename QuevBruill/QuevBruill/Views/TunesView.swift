import SwiftUI
import UIKit

struct TunesView: View {
    @EnvironmentObject private var store: TuneStore
    @State private var query = ""
    @State private var selectedStatus: TuneStatus?
    @State private var copiedSetlist = false

    private var filteredTunes: [TunePiece] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return store.sortedTunes().filter { tune in
            let matchesStatus = selectedStatus == nil || tune.status == selectedStatus
            let matchesQuery = trimmed.isEmpty
                || tune.name.lowercased().contains(trimmed)
                || tune.notes.lowercased().contains(trimmed)
            return matchesStatus && matchesQuery
        }
    }

    var body: some View {
        PageScaffold(
            eyebrow: "QuevBruill",
            title: "Tunes",
            subtitle: "Save a tempo, the beats in each bar, and how many bars are on the page. The length of one pass is calculated on this iPhone.",
            showsBack: false
        ) {
            if let note = store.startupNote {
                SoftCard {
                    Text(note).font(.system(size: 14)).foregroundColor(AppColor.accent).fixedSize(horizontal: false, vertical: true)
                }
            }
            if store.persistError != nil {
                SoftCard {
                    Text(store.persistError ?? "").font(.system(size: 14)).foregroundColor(AppColor.danger).fixedSize(horizontal: false, vertical: true)
                }
            }
            AppLink(destination: TuneEditorView(tuneId: nil)) {
                SoftCard {
                    SoftLinkLabel(title: "New tune", detail: "Tempo, meter, bar count", symbol: "plus.circle")
                }
            }
            let items = store.sortedTunes()
            if !items.isEmpty {
                SoftTextField(title: "Filter tunes", text: $query)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        statusChip(label: "All (\(items.count))", target: nil)
                        ForEach(TuneStatus.allCases) { st in
                            let cnt = items.filter { $0.status == st }.count
                            statusChip(label: "\(st.rawValue) (\(cnt))", target: st)
                        }
                    }
                }
                QuietButton(title: copiedSetlist ? "Copied setlist summary" : "Copy setlist summary") {
                    UIPasteboard.general.string = setlistText(from: filteredTunes)
                    copiedSetlist = true
                }
            }
            if items.isEmpty {
                EmptyHint(text: "No tunes yet. Thirty-two bars of 4/4 at 120 beats per minute last 1 min 4 sec.")
            } else if filteredTunes.isEmpty {
                EmptyHint(text: "No tunes match the current filter.")
            } else {
                ForEach(filteredTunes) { tune in
                    AppLink(destination: TuneDetailView(tuneId: tune.id)) {
                        SoftCard { TuneCardBody(tune: tune) }
                    }
                }
            }
            LimitNote()
        }
    }

    private func statusChip(label: String, target: TuneStatus?) -> some View {
        let active = selectedStatus == target
        return Button(action: { selectedStatus = target }) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundColor(active ? .white : AppColor.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(active ? AppColor.accent : AppColor.inset))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func setlistText(from list: [TunePiece]) -> String {
        list.map { tune in
            let sec = TempoMath.chartSeconds(bpm: tune.bpm, beatsPerBar: tune.beatsPerBar, bars: tune.bars)
            return "- \(tune.name) [\(tune.status.rawValue)]: \(TempoMath.trim(tune.bpm)) bpm, \(tune.beatsPerBar)/4, \(tune.bars) bars (\(TempoMath.clock(sec)))"
        }.joined(separator: "\n")
    }
}

struct TuneCardBody: View {
    let tune: TunePiece
    var body: some View {
        let seconds = TempoMath.chartSeconds(bpm: tune.bpm, beatsPerBar: tune.beatsPerBar, bars: tune.bars)
        VStack(alignment: .leading, spacing: 8) {
            Text(tune.name).font(.system(size: 20, weight: .bold)).foregroundColor(AppColor.ink)
            Text("\(tune.status.rawValue) · \(TempoMath.trim(tune.bpm)) bpm · \(tune.beatsPerBar)/4 · \(tune.bars) bars")
                .font(.system(size: 14)).foregroundColor(AppColor.inkSecondary)
            Text(TempoMath.clock(seconds))
                .font(.system(size: 16, weight: .semibold)).foregroundColor(AppColor.accent)
        }
    }
}
