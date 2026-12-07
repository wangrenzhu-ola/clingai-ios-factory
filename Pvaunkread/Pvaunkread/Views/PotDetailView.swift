import SwiftUI

struct PotDetailView: View {
    @EnvironmentObject private var store: PotStore
    @Environment(\.dismiss) private var dismiss
    let potId: UUID
    @State private var confirmDelete = false

    var body: some View {
        PageScaffold(
            title: store.pot(id: potId)?.name ?? "Pot",
            subtitle: "The same percent is applied to width and height. Real clay can shrink a little differently in each direction."
        ) {
            if let pot = store.pot(id: potId) {
                let across = ClayMath.fired(wet: pot.wetAcross, shrinkPercent: pot.shrinkPercent)
                let height = ClayMath.fired(wet: pot.wetHeight, shrinkPercent: pot.shrinkPercent)
                let keep = 1 - pot.shrinkPercent / 100
                SoftCard {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(pot.status.rawValue).font(.footnote.weight(.semibold)).foregroundColor(AppColor.accent)
                        Text("\(ClayMath.trim(pot.shrinkPercent))% shrinkage")
                            .font(.callout.weight(.semibold)).foregroundColor(AppColor.ink)
                    }
                }
                ManualBlock(
                    title: "Across",
                    text: "\(ClayMath.trim(pot.wetAcross)) × \(ClayMath.trim(keep)) = \(ClayMath.trim(across)) in. The factor \(ClayMath.trim(keep)) is what remains after \(ClayMath.trim(pot.shrinkPercent)) percent."
                )
                ManualBlock(
                    title: "Height",
                    text: "\(ClayMath.trim(pot.wetHeight)) × \(ClayMath.trim(keep)) = \(ClayMath.trim(height)) in."
                )
                if !pot.notes.isEmpty {
                    ManualBlock(title: "Notes", text: pot.notes)
                }
                AppLink(destination: PotEditorView(potId: pot.id)) {
                    SoftCard { SoftLinkLabel(title: "Edit pot", detail: "Change the wet size or the percent", symbol: "pencil") }
                }
                QuietButton(title: "Delete pot", danger: true) { confirmDelete = true }
                LimitNote()
            } else {
                EmptyHint(text: "This pot was deleted.")
            }
        }
        .alert("Delete this pot?", isPresented: $confirmDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                store.delete(id: potId)
                dismiss()
            }
        } message: {
            Text("The saved sizes for this pot will be removed from this iPhone.")
        }
    }
}
