import SwiftUI

struct BookDetailView: View {
    @EnvironmentObject private var store: BookStore
    let bookID: UUID
    @State private var confirmDelete = false
    @Environment(\.presentationMode) private var presentationMode

    private var book: BoundBook? {
        store.books.first { $0.id == bookID }
    }

    var body: some View {
        PageScaffold(title: book?.name ?? "Book", showsBack: true) {
            if let book {
                let page = BindingMath.pageSize(width: book.sheetWidth, height: book.sheetHeight, folds: book.folds)
                let perSheet = BindingMath.pagesPerSheet(folds: book.folds)
                let sheets = BindingMath.totalSheets(perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
                let pages = BindingMath.totalPages(folds: book.folds, perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
                let spine = BindingMath.spineInches(caliper: book.caliper, sheetCount: sheets)
                let board = BindingMath.boardSize(pageWidth: page.width, pageHeight: page.height, overhang: book.overhang)
                let cloth = BindingMath.caseSize(boardWidth: board.width, boardHeight: board.height, spine: spine, turnIn: book.turnIn)
                Text(book.status.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppTheme.accent)
                SoftCard {
                    Text("Page")
                        .font(.headline)
                        .foregroundColor(AppTheme.ink)
                    Text("\(book.folds) folds on a \(BindingMath.inches(book.sheetWidth)) × \(BindingMath.inches(book.sheetHeight)) in sheet make \(perSheet) pages. The page is \(BindingMath.inches(page.width)) × \(BindingMath.inches(page.height)) in.")
                        .foregroundColor(AppTheme.ink.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)
                }
                SoftCard {
                    Text("Signatures")
                        .font(.headline)
                        .foregroundColor(AppTheme.ink)
                    Text("\(book.sheetsPerSignature) sheets × \(book.signatureCount) signatures = \(sheets) sheets. \(sheets) × \(perSheet) = \(pages) pages.")
                        .foregroundColor(AppTheme.ink.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)
                }
                SoftCard {
                    Text("Spine and boards")
                        .font(.headline)
                        .foregroundColor(AppTheme.ink)
                    Text("Spine \(BindingMath.inches(spine)) in. Each board is \(BindingMath.inches(board.width)) × \(BindingMath.inches(board.height)) in. The cloth is \(BindingMath.inches(cloth.width)) × \(BindingMath.inches(cloth.height)) in.")
                        .foregroundColor(AppTheme.ink.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !book.notes.isEmpty {
                    SoftCard {
                        Text("Notes")
                            .font(.headline)
                            .foregroundColor(AppTheme.ink)
                        Text(book.notes)
                            .foregroundColor(AppTheme.ink.opacity(0.82))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                AppLink(title: "Edit book", subtitle: "Change the sheet or the fold count", symbol: "pencil", destination: BookEditorView(existing: book))
                QuietButton(title: "Delete book") { confirmDelete = true }
            } else {
                EmptyHint(text: "This book is no longer on this iPhone.")
            }
        }
        .alert(isPresented: $confirmDelete) {
            Alert(
                title: Text("Delete this book?"),
                message: Text("This removes the saved sheet and cover numbers from this iPhone."),
                primaryButton: .destructive(Text("Delete")) {
                    if let book { store.delete(book) }
                    presentationMode.wrappedValue.dismiss()
                },
                secondaryButton: .cancel()
            )
        }
    }
}
