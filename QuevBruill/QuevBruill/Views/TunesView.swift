import SwiftUI
import UIKit

struct TunesView: View {
    @EnvironmentObject private var tuneCatalog: TuneStore
    @State private var searchQuery = ""
    @State private var activeFilter: TuneStatus?
    @State private var copiedSummary = false

    private var matchingTunes: [TunePiece] {
        let needle = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return tuneCatalog.sortedTunes().filter { piece in
            let statusOK = activeFilter == nil || piece.status == activeFilter
            let textOK = needle.isEmpty
                || piece.name.lowercased().contains(needle)
                || piece.notes.lowercased().contains(needle)
            return statusOK && textOK
        }
    }

    var body: some View {
        QBPageScaffold(
            eyebrow: "QuevBruill",
            title: "Tunes",
            subtitle: "Save a tempo, the beats in each bar, and how many bars are on the page. The length of one pass is calculated on this iPhone.",
            showsBack: false
        ) {
            if let note = tuneCatalog.startupNote {
                QBSoftCard {
                    Text(note)
                        .font(.system(size: 14))
                        .foregroundColor(QBPalette.accent)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if let saveProblem = tuneCatalog.persistError {
                QBSoftCard {
                    Text(saveProblem)
                        .font(.system(size: 14))
                        .foregroundColor(QBPalette.danger)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            QBNavLink(destination: TuneEditorView(tuneId: nil)) {
                QBSoftCard {
                    QBLinkLabel(title: "New tune", detail: "Tempo, meter, bar count", symbol: "plus.circle")
                }
            }
            let savedItems = tuneCatalog.sortedTunes()
            if !savedItems.isEmpty {
                QBTextInput(title: "Filter tunes", text: $searchQuery)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterPill(caption: "All (\(savedItems.count))", target: nil)
                        ForEach(TuneStatus.allCases) { state in
                            let matchedCount = savedItems.filter { $0.status == state }.count
                            filterPill(caption: "\(state.rawValue) (\(matchedCount))", target: state)
                        }
                    }
                }
                QBQuietButton(title: copiedSummary ? "Copied setlist summary" : "Copy setlist summary") {
                    UIPasteboard.general.string = renderSetlistSummary(from: matchingTunes)
                    copiedSummary = true
                }
            }
            if savedItems.isEmpty {
                QBEmptyHint(text: "No tunes yet. Thirty-two bars of 4/4 at 120 beats per minute last 1 min 4 sec.")
            } else if matchingTunes.isEmpty {
                QBEmptyHint(text: "No tunes match the current filter.")
            } else {
                ForEach(matchingTunes) { piece in
                    QBNavLink(destination: TuneDetailView(tuneId: piece.id)) {
                        QBSoftCard { TuneCardBody(tune: piece) }
                    }
                }
            }
            QBLimitNote()
        }
    }

    private func filterPill(caption: String, target: TuneStatus?) -> some View {
        let selected = activeFilter == target
        return Button {
            activeFilter = target
        } label: {
            Text(caption)
                .font(.caption.weight(.semibold))
                .foregroundColor(selected ? .white : QBPalette.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(selected ? QBPalette.accent : QBPalette.inset))
        }
        .buttonStyle(.plain)
    }

    private func renderSetlistSummary(from pieces: [TunePiece]) -> String {
        pieces.map { piece in
            let totalSec = TempoMath.chartSeconds(bpm: piece.bpm, beatsPerBar: piece.beatsPerBar, bars: piece.bars)
            return "- \(piece.name) [\(piece.status.rawValue)]: \(TempoMath.trim(piece.bpm)) bpm, \(piece.beatsPerBar)/4, \(piece.bars) bars (\(TempoMath.clock(totalSec)))"
        }.joined(separator: "\n")
    }
}

struct TuneCardBody: View {
    let tune: TunePiece

    var body: some View {
        let duration = TempoMath.chartSeconds(bpm: tune.bpm, beatsPerBar: tune.beatsPerBar, bars: tune.bars)
        VStack(alignment: .leading, spacing: 8) {
            Text(tune.name)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(QBPalette.ink)
            Text("\(tune.status.rawValue) · \(TempoMath.trim(tune.bpm)) bpm · \(tune.beatsPerBar)/4 · \(tune.bars) bars")
                .font(.system(size: 14))
                .foregroundColor(QBPalette.inkSecondary)
            Text(TempoMath.clock(duration))
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(QBPalette.accent)
        }
    }
}
