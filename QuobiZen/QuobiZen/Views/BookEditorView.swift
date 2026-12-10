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
    @State private var alertItem: BinderyAlertItem?

    var body: some View {
        IndustrialScreen(bottomInset: 48) {
            topHeader

            Text("One fold makes a folio of 4 pages. Two folds make 8. Three folds make 16. Each fold halves the longer side of the sheet.")
                .font(.footnote)
                .foregroundColor(AppTheme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            IndustrialCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("BUILD & SHEET PRESETS")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(AppTheme.orangeHi)

                    FolioTextBox(title: "Name", text: $name)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Classic sheet presets")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.inkSecondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                presetPill("Quarto · 17×11", w: "17", h: "11", folds: 1)
                                presetPill("Octavo · 18×12", w: "18", h: "12", folds: 2)
                                presetPill("Pocket Zine · 11×8.5", w: "11", h: "8.5", folds: 1)
                                presetPill("Folio Atlas · 19×13", w: "19", h: "13", folds: 0)
                                presetPill("Full Rag · 22×15", w: "22", h: "15", folds: 2)
                            }
                        }
                    }
                }
            }

            IndustrialCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("SHEET & SIGNATURES")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(AppTheme.signalGreen)

                    FolioDecimalInput(title: "Sheet width (in)", text: $widthText)
                    FolioDecimalInput(title: "Sheet height (in)", text: $heightText)
                    FolioOptionPicker(title: "Folds", options: ["1 fold", "2 folds", "3 folds"], selection: $foldIndex)
                    FolioWholeInput(title: "Sheets in one signature", text: $sheetsText)
                    FolioWholeInput(title: "Signatures", text: $signaturesText)
                    FolioDecimalInput(title: "Paper thickness (in)", text: $caliperText)
                }
            }

            IndustrialCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("CASE & WORKSHOP STATUS")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(AppTheme.yellow)

                    FolioDecimalInput(title: "Board overhang (in)", text: $overhangText)
                    FolioDecimalInput(title: "Cloth turn-in (in)", text: $turnInText)
                    FolioTextBox(title: "Notes", text: $notes)
                    FolioOptionPicker(title: "Status", options: BookStatus.allCases.map(\.title), selection: $statusIndex)
                }
            }

            if let preview = livePreview {
                IndustrialCard {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Image(systemName: "ruler")
                                .font(.footnote.weight(.bold))
                                .foregroundColor(AppTheme.cobalt)
                            Text("LIVE SPEC PREVIEW")
                                .font(.caption2.weight(.bold))
                                .foregroundColor(AppTheme.cobalt)
                        }
                        Text(preview)
                            .font(.headline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundColor(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            FolioActionButton(title: "Save book", action: save)
        }
        .onAppear(perform: loadExisting)
        .alert(item: $alertItem) { item in
            Alert(title: Text(item.title), message: Text(item.message), dismissButton: .default(Text("OK")))
        }
        .hidesFloatingDock()
    }

    private var topHeader: some View {
        ZStack {
            Text(existing == nil ? "New book" : "Edit book")
                .font(.headline.weight(.semibold))
                .foregroundColor(AppTheme.ink)
            HStack {
                IndustrialBackButton()
                Spacer()
            }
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
        let active = widthText == w && heightText == h
        return Button(action: {
            AppHaptics.lightTap()
            widthText = w
            heightText = h
            foldIndex = folds
        }) {
            Text(title)
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundColor(active ? AppTheme.well : AppTheme.inkSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(
                            active
                                ? LinearGradient(
                                    colors: [AppTheme.orangeHi, AppTheme.orange],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                : LinearGradient(
                                    colors: [AppTheme.well, AppTheme.well],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                        )
                        .overlay(
                            Capsule()
                                .stroke(active ? Color.clear : AppTheme.rim, lineWidth: 1)
                        )
                )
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
            alertItem = BinderyAlertItem(title: "Check the numbers", message: "Width, height, thickness, overhang, and turn-in need decimals. Sheet counts need whole numbers.")
            return
        }
        let folds = foldIndex + 1
        if let problem = store.validate(name: name, notes: notes, sheetWidth: width, sheetHeight: height, folds: folds, sheetsPerSignature: sheets, signatureCount: signatures, caliper: caliper, overhang: overhang, turnIn: turnIn) {
            alertItem = BinderyAlertItem(title: "Check the book", message: problem)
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
