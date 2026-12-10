import SwiftUI

struct BinderyManualScreen: View {
    @EnvironmentObject private var store: BookStore
    @State private var confirmErase = false
    @State private var alertItem: BinderyAlertItem?

    var body: some View {
        FolioPageCanvas(title: "Manual", showsBack: true) {
            Text("Reference formulas used across Sheets, Boards, and your local bookbinding spec sheets.")
                .font(.subheadline)
                .foregroundColor(AppTheme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            BenchManualSection(
                heading: "Folds",
                bodyText: "A sheet folded once is a folio and holds 4 pages. Folded twice it holds 8. Folded three times it holds 16. Each fold halves whichever side is longer at that step. A 17 × 11 in sheet folded three times becomes a 4.25 × 5.5 in page. The grain of the paper is not rotated for you."
            )

            BenchManualSection(
                heading: "Signatures",
                bodyText: "Pages in one signature equal the pages on a sheet times the sheets nested in that signature. The number of signatures is the page count you want, divided by that figure, rounded up. Blank slots are the difference between the page slots you get and the pages you asked for."
            )

            BenchManualSection(
                heading: "Spine",
                bodyText: "Spine thickness is the number of sheets in the whole book times the thickness of one sheet. Thread, tape, and the swell of a kettle stitch are not included."
            )

            BenchManualSection(
                heading: "Boards and cloth",
                bodyText: "Board width is the page width plus the overhang once. Board height is the page height plus the overhang at the head and again at the tail. Cloth width is two board widths, plus the spine, plus a turn-in on both sides. Cloth height is the board height plus a turn-in at the head and the tail."
            )

            BenchManualSection(
                heading: "Sheets to buy",
                bodyText: "The sheets in the book are increased by the waste percent you type, then rounded up to a whole sheet. Ten percent on 12 sheets is 13.2, so you buy 14."
            )

            BenchManualSection(
                heading: "Saved books",
                bodyText: "Books are stored in Application Support/QuobiZen/books.json on this iPhone. The file uses format version 1. If the file is unreadable, the list starts empty. Erasing deletes every saved book."
            )

            IndustrialCard(cornerRadius: 18, padding: 15) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("LOCAL STORAGE")
                        .kerning(0.6)
                        .font(.caption2.weight(.bold))
                        .foregroundColor(AppTheme.yellow)
                    Text("Removing local books clears books.json on this device.")
                        .font(.footnote)
                        .foregroundColor(AppTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    FolioOutlineButton(title: "Erase all books") { confirmErase = true }
                    if let error = store.persistError {
                        BenchEmptyNotice(text: error)
                    }
                }
            }
        }
        .alert(isPresented: $confirmErase) {
            Alert(
                title: Text("Erase all books?"),
                message: Text("This deletes books.json on this iPhone."),
                primaryButton: .destructive(Text("Erase")) {
                    store.clearAll()
                    alertItem = BinderyAlertItem(title: "Books erased", message: "The local book file is empty.")
                },
                secondaryButton: .cancel()
            )
        }
        .alert(item: $alertItem) { item in
            Alert(title: Text(item.title), message: Text(item.message), dismissButton: .default(Text("OK")))
        }
    }
}
