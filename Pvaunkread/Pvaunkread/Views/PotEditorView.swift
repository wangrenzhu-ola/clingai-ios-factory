import SwiftUI

struct PotEditorView: View {
    @EnvironmentObject private var store: PotStore
    @Environment(\.dismiss) private var dismiss
    let potId: UUID?

    @State private var draft = PotPiece(
        id: UUID(),
        name: "",
        wetAcross: 8,
        wetHeight: 4,
        shrinkPercent: 12,
        notes: "",
        status: .green,
        sortOrder: 0
    )
    @State private var acrossText = "8"
    @State private var heightText = "4"
    @State private var shrinkText = "12"
    @State private var errorNotice: Notice?
    @State private var didLoad = false

    var body: some View {
        PageScaffold(
            title: potId == nil ? "New pot" : "Edit pot",
            subtitle: "The filled-in numbers are an 8 by 4 inch wet piece at 12 percent shrinkage. It fires to about 7.04 by 3.52 inches. Measure your own clay; bodies differ."
        ) {
            SoftTextField(title: "Name", text: $draft.name)
            SoftChoice(title: "Status", selection: $draft.status, options: Array(PotStatus.allCases), name: { $0.rawValue })
            SoftDecimalField(title: "Wet across (in)", text: $acrossText)
            SoftDecimalField(title: "Wet height (in)", text: $heightText)
            VStack(alignment: .leading, spacing: 8) {
                FieldLabel(text: "Clay body presets")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach([("Stoneware · 12%", "12"), ("Porcelain · 14%", "14"), ("B-Mix · 11%", "11"), ("Terracotta · 9%", "9")], id: \.0) { label, pct in
                            Button(action: {
                                AppHaptics.lightTap()
                                shrinkText = pct
                            }) {
                                Text(label)
                                    .font(.caption.weight(.semibold))
                                    .foregroundColor(shrinkText == pct ? .white : AppColor.ink)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(shrinkText == pct ? AppColor.accent : AppColor.inset))
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
            }
            SoftDecimalField(title: "Shrinkage (%)", text: $shrinkText)
            SoftTextField(title: "Notes", text: $draft.notes)
            preview
            SoftButton(title: "Save pot") { save() }
            LimitNote()
        }
        .onAppear(perform: loadIfNeeded)
        .alert(item: $errorNotice) { item in
            Alert(title: Text("Cannot save"), message: Text(item.message), dismissButton: .default(Text("OK")))
        }
    }

    @ViewBuilder
    private var preview: some View {
        if let across = ClayMath.parseDecimal(acrossText),
           let height = ClayMath.parseDecimal(heightText),
           let shrink = ClayMath.parseDecimal(shrinkText),
           across > 0, height > 0, shrink > 0, shrink < 100 {
            let firedAcross = ClayMath.fired(wet: across, shrinkPercent: shrink)
            let firedHeight = ClayMath.fired(wet: height, shrinkPercent: shrink)
            ManualBlock(
                title: "Preview",
                text: "\(ClayMath.trim(across)) × (1 − \(ClayMath.trim(shrink))/100) = \(ClayMath.trim(firedAcross)) in across. Height \(ClayMath.trim(firedHeight)) in."
            )
        } else {
            EmptyHint(text: "Enter a wet width, a wet height, and a shrinkage percent above 0 and under 100.")
        }
    }

    private func loadIfNeeded() {
        guard !didLoad else { return }
        didLoad = true
        guard let potId = potId, let existing = store.pot(id: potId) else { return }
        draft = existing
        acrossText = ClayMath.trim(existing.wetAcross)
        heightText = ClayMath.trim(existing.wetHeight)
        shrinkText = ClayMath.trim(existing.shrinkPercent)
    }

    private func save() {
        guard let across = ClayMath.parseDecimal(acrossText),
              let height = ClayMath.parseDecimal(heightText),
              let shrink = ClayMath.parseDecimal(shrinkText) else {
            errorNotice = Notice(message: "Width, height, and shrinkage must be numbers.")
            return
        }
        draft.wetAcross = across
        draft.wetHeight = height
        draft.shrinkPercent = shrink
        if let message = store.upsert(draft) {
            errorNotice = Notice(message: message)
            return
        }
        dismiss()
    }
}
