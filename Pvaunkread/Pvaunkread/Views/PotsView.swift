import SwiftUI
import UIKit

struct PotsView: View {
    @EnvironmentObject private var store: PotStore
    @State private var query = ""
    @State private var selectedStatus: PotStatus?
    @State private var copiedNotice = false

    private var filteredPots: [PotPiece] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return store.sortedPots().filter { pot in
            let matchesStatus = selectedStatus == nil || pot.status == selectedStatus
            let matchesQuery = trimmed.isEmpty
                || pot.name.lowercased().contains(trimmed)
                || pot.notes.lowercased().contains(trimmed)
            return matchesStatus && matchesQuery
        }
    }

    var body: some View {
        PageScaffold(
            eyebrow: "Pvaunkread",
            title: "Pots",
            subtitle: "Save a wet width, a wet height, and one shrinkage percent. Fired size is the wet size times what remains after that percent.",
            showsBack: false
        ) {
            if let note = store.startupNote {
                SoftCard {
                    Text(note).font(.subheadline).foregroundColor(AppColor.accent).fixedSize(horizontal: false, vertical: true)
                }
            }
            if store.persistError != nil {
                SoftCard {
                    Text(store.persistError ?? "").font(.subheadline).foregroundColor(AppColor.danger).fixedSize(horizontal: false, vertical: true)
                }
            }
            AppLink(destination: PotEditorView(potId: nil)) {
                SoftCard {
                    SoftLinkLabel(title: "New pot", detail: "Wet size and shrinkage percent", symbol: "plus.circle")
                }
            }
            let items = store.sortedPots()
            if !items.isEmpty {
                SoftTextField(title: "Filter pots", text: $query)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        statusChip(label: "All (\(items.count))", target: nil)
                        ForEach(PotStatus.allCases, id: \.self) { st in
                            let count = items.filter { $0.status == st }.count
                            statusChip(label: "\(st.rawValue) (\(count))", target: st)
                        }
                    }
                }
                QuietButton(title: copiedNotice ? "Copied studio summary" : "Copy studio summary") {
                    UIPasteboard.general.string = buildSummaryText(from: filteredPots)
                    copiedNotice = true
                }
            }
            if items.isEmpty {
                EmptyHint(text: "No pots yet. An 8 inch wet bowl at 12 percent fires to about 7.04 inches.")
            } else if filteredPots.isEmpty {
                EmptyHint(text: "No pots match the current filter.")
            } else {
                ForEach(filteredPots) { pot in
                    AppLink(destination: PotDetailView(potId: pot.id)) {
                        SoftCard { PotCardBody(pot: pot) }
                    }
                }
            }
            LimitNote()
        }
    }

    private func statusChip(label: String, target: PotStatus?) -> some View {
        let active = selectedStatus == target
        return Button(action: {
            AppHaptics.lightTap()
            selectedStatus = target
        }) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundColor(active ? .white : AppColor.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(active ? AppColor.accent : AppColor.inset))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func buildSummaryText(from list: [PotPiece]) -> String {
        list.map { pot in
            let a = ClayMath.trim(ClayMath.fired(wet: pot.wetAcross, shrinkPercent: pot.shrinkPercent))
            let h = ClayMath.trim(ClayMath.fired(wet: pot.wetHeight, shrinkPercent: pot.shrinkPercent))
            return "- \(pot.name) [\(pot.status.rawValue)]: wet \(ClayMath.trim(pot.wetAcross))x\(ClayMath.trim(pot.wetHeight)) in @ \(ClayMath.trim(pot.shrinkPercent))% -> fired \(a)x\(h) in"
        }.joined(separator: "\n")
    }
}

struct PotCardBody: View {
    let pot: PotPiece
    var body: some View {
        let across = ClayMath.fired(wet: pot.wetAcross, shrinkPercent: pot.shrinkPercent)
        let height = ClayMath.fired(wet: pot.wetHeight, shrinkPercent: pot.shrinkPercent)
        VStack(alignment: .leading, spacing: 8) {
            Text(pot.name).font(.title3.bold()).foregroundColor(AppColor.ink)
            Text("\(pot.status.rawValue) · wet \(ClayMath.trim(pot.wetAcross)) × \(ClayMath.trim(pot.wetHeight)) in")
                .font(.subheadline).foregroundColor(AppColor.inkSecondary)
            Text("Fires to \(ClayMath.trim(across)) × \(ClayMath.trim(height)) in")
                .font(.callout.weight(.semibold)).foregroundColor(AppColor.accent)
        }
    }
}
