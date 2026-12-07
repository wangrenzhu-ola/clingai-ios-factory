import SwiftUI

struct ManualView: View {
    @EnvironmentObject private var store: BookStore
    @State private var confirmErase = false
    @State private var notice: Notice?

    var body: some View {
        PageScaffold(title: "Manual", showsBack: true) {
            ManualBlock(heading: "Folds", bodyText: "A sheet folded once is a folio and holds 4 pages. Folded twice it holds 8. Folded three times it holds 16. Each fold halves whichever side is longer at that step. A 17 × 11 in sheet folded three times becomes a 4.25 × 5.5 in page. The grain of the paper is not rotated for you.")
            ManualBlock(heading: "Signatures", bodyText: "Pages in one signature equal the pages on a sheet times the sheets nested in that signature. The number of signatures is the page count you want, divided by that figure, rounded up. Blank slots are the difference between the page slots you get and the pages you asked for.")
            ManualBlock(heading: "Spine", bodyText: "Spine thickness is the number of sheets in the whole book times the thickness of one sheet. Thread, tape, and the swell of a kettle stitch are not included.")
            ManualBlock(heading: "Boards and cloth", bodyText: "Board width is the page width plus the overhang once. Board height is the page height plus the overhang at the head and again at the tail. Cloth width is two board widths, plus the spine, plus a turn-in on both sides. Cloth height is the board height plus a turn-in at the head and the tail.")
            ManualBlock(heading: "Sheets to buy", bodyText: "The sheets in the book are increased by the waste percent you type, then rounded up to a whole sheet. Ten percent on 12 sheets is 13.2, so you buy 14.")
            ManualBlock(heading: "Saved books", bodyText: "Books are stored in Application Support/QuobiZen/books.json on this iPhone. The file uses format version 1. If the file is unreadable, the list starts empty. Erasing deletes every saved book.")
            QuietButton(title: "Erase all books") { confirmErase = true }
            if let error = store.persistError {
                EmptyHint(text: error)
            }
        }
        .alert(isPresented: $confirmErase) {
            Alert(
                title: Text("Erase all books?"),
                message: Text("This deletes books.json on this iPhone."),
                primaryButton: .destructive(Text("Erase")) {
                    store.clearAll()
                    notice = Notice(title: "Books erased", message: "The local book file is empty.")
                },
                secondaryButton: .cancel()
            )
        }
        .alert(item: $notice) { item in
            Alert(title: Text(item.title), message: Text(item.message), dismissButton: .default(Text("OK")))
        }
    }
}
