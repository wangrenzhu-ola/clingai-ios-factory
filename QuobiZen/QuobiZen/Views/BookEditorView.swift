import SwiftUI

struct BookEditorView: View {
    @EnvironmentObject private var store: BookStore
    @Environment(\.presentationMode) private var presentationMode

    let existing: BoundBook?

    @State private var name = ""
    @State private var widthText = "17"
    @State private var heightText = "11"
    @State private var foldIndex = 2
    @State private var sheetsText = "6"
    @State private var signaturesText = "2"
    @State private var caliperText = "0.004"
    @State private var overhangText = "0.125"
    @State private var turnInText = "0.75"
    @State private var notes = ""
    @State private var statusIndex = 0
    @State private var notice: Notice?

    var body: some View {
        PageScaffold(title: existing == nil ? "New book" : "Edit book", showsBack: true) {
            Text("One fold makes a folio of 4 pages. Two folds make 8. Three folds make 16. Each fold halves the longer side of the sheet.")
                .foregroundColor(AppTheme.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
            SoftTextField(title: "Name", text: $name)
            VStack(alignment: .leading, spacing: 6) {
                Text("Classic sheet presets")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.ink.opacity(0.72))
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        presetPill("Quarto · 17×11", w: "17", h: "11", folds: 1)
                        presetPill("Octavo · 18×12", w: "18", h: "12", folds: 2)
                        presetPill("Pocket Zine · 11×8.5", w: "11", h: "8.5", folds: 1)
                    }
                }
            }
            SoftDecimalField(title: "Sheet width (in)", text: $widthText)
            SoftDecimalField(title: "Sheet height (in)", text: $heightText)
            SoftChoice(title: "Folds", options: ["1 fold", "2 folds", "3 folds"], selection: $foldIndex)
            SoftWholeField(title: "Sheets in one signature", text: $sheetsText)
            SoftWholeField(title: "Signatures", text: $signaturesText)
            SoftDecimalField(title: "Paper thickness (in)", text: $caliperText)
            SoftDecimalField(title: "Board overhang (in)", text: $overhangText)
            SoftDecimalField(title: "Cloth turn-in (in)", text: $turnInText)
            SoftTextField(title: "Notes", text: $notes)
            SoftChoice(title: "Status", options: BookStatus.allCases.map(\.title), selection: $statusIndex)
            if let preview = livePreview {
                SoftCard {
                    Text("Preview")
                        .font(.headline)
                        .foregroundColor(AppTheme.ink)
                    Text(preview)
                        .foregroundColor(AppTheme.ink.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            SoftButton(title: "Save book", action: save)
        }
        .onAppear(perform: loadExisting)
        .alert(item: $notice) { item in
            Alert(title: Text(item.title), message: Text(item.message), dismissButton: .default(Text("OK")))
        }
    }

    private var livePreview: String? {
        guard let width = BindingMath.parseDecimal(widthText),
              let height = BindingMath.parseDecimal(heightText),
              let sheets = BindingMath.parseWhole(sheetsText),
              let signatures = BindingMath.parseWhole(signaturesText) else { return nil }
        let folds = foldIndex + 1
        let page = BindingMath.pageSize(width: width, height: height, folds: folds)
        let count = BindingMath.totalPages(folds: folds, perSignature: sheets, signatures: signatures)
        return "\(count) pages at \(BindingMath.inches(page.width)) × \(BindingMath.inches(page.height)) in."
    }

    private func loadExisting() {
        guard let existing else { return }
        name = existing.name
        widthText = BindingMath.inches(existing.sheetWidth)
        heightText = BindingMath.inches(existing.sheetHeight)
        foldIndex = min(2, max(0, existing.folds - 1))
        sheetsText = "\(existing.sheetsPerSignature)"
        signaturesText = "\(existing.signatureCount)"
        caliperText = BindingMath.inches(existing.caliper)
        overhangText = BindingMath.inches(existing.overhang)
        turnInText = BindingMath.inches(existing.turnIn)
        notes = existing.notes
        statusIndex = BookStatus.allCases.firstIndex(of: existing.status) ?? 0
    }

    private func presetPill(_ title: String, w: String, h: String, folds: Int) -> some View {
        Button(action: {
            AppHaptics.lightTap()
            widthText = w
            heightText = h
            foldIndex = folds
        }) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(widthText == w && heightText == h ? .white : AppTheme.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(widthText == w && heightText == h ? AppTheme.accent : AppTheme.inset))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func save() {
        guard let width = BindingMath.parseDecimal(widthText),
              let height = BindingMath.parseDecimal(heightText),
              let sheets = BindingMath.parseWhole(sheetsText),
              let signatures = BindingMath.parseWhole(signaturesText),
              let caliper = BindingMath.parseDecimal(caliperText),
              let overhang = BindingMath.parseDecimal(overhangText),
              let turnIn = BindingMath.parseDecimal(turnInText) else {
            notice = Notice(title: "Check the numbers", message: "Width, height, thickness, overhang, and turn-in need decimals. Sheet counts need whole numbers.")
            return
        }
        let folds = foldIndex + 1
        if let problem = store.validate(name: name, notes: notes, sheetWidth: width, sheetHeight: height, folds: folds, sheetsPerSignature: sheets, signatureCount: signatures, caliper: caliper, overhang: overhang, turnIn: turnIn) {
            notice = Notice(title: "Check the book", message: problem)
            return
        }
        let book = BoundBook(
            id: existing?.id ?? UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            sheetWidth: BindingMath.round4(width),
            sheetHeight: BindingMath.round4(height),
            folds: folds,
            sheetsPerSignature: sheets,
            signatureCount: signatures,
            caliper: BindingMath.round4(caliper),
            overhang: BindingMath.round4(overhang),
            turnIn: BindingMath.round4(turnIn),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            status: BookStatus.allCases[statusIndex],
            sortOrder: existing?.sortOrder ?? 0
        )
        if existing == nil {
            store.add(book)
        } else {
            store.update(book)
        }
        presentationMode.wrappedValue.dismiss()
    }
}
