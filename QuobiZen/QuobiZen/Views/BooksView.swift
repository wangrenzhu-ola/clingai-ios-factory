import SwiftUI
import UIKit

struct BooksView: View {
    @EnvironmentObject private var store: BookStore
    @State private var query = ""
    @State private var selectedStatus: BookStatus?
    @State private var copiedSummary = false

    private var filteredBooks: [BoundBook] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return store.books.filter { book in
            let matchesStatus = selectedStatus == nil || book.status == selectedStatus
            let matchesQuery = trimmed.isEmpty
                || book.name.lowercased().contains(trimmed)
                || book.notes.lowercased().contains(trimmed)
            return matchesStatus && matchesQuery
        }
    }

    var body: some View {
        PageScaffold(title: "Books", showsBack: false) {
            Text("Save the sheet, the folds, and how the signatures stack. Page size, page count, and spine thickness stay on this iPhone.")
                .foregroundColor(AppTheme.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
            AppLink(title: "New book", subtitle: "Sheet, folds, signatures, boards", symbol: "plus.circle", destination: BookEditorView(existing: nil))
            if let note = store.startupNote {
                EmptyHint(text: note)
            }
            if !store.books.isEmpty {
                SoftTextField(title: "Filter books", text: $query)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        statusChip(label: "All (\(store.books.count))", status: nil)
                        ForEach(BookStatus.allCases) { st in
                            let cnt = store.books.filter { $0.status == st }.count
                            statusChip(label: "\(st.title) (\(cnt))", status: st)
                        }
                    }
                }
                QuietButton(title: copiedSummary ? "Copied bindery spec sheet" : "Copy bindery spec sheet") {
                    UIPasteboard.general.string = specSummary(for: filteredBooks)
                    copiedSummary = true
                }
            }
            if store.books.isEmpty {
                EmptyHint(text: "No books yet. A new book starts from the full sheet, before any fold.")
            } else if filteredBooks.isEmpty {
                EmptyHint(text: "No books match the current filter.")
            } else {
                ForEach(filteredBooks) { book in
                    NavigationLink(destination: BookDetailView(bookID: book.id)) {
                        BookCardBody(book: book)
                    }
                    .isDetailLink(false)
                }
            }
            LimitNote()
        }
    }

    private func statusChip(label: String, status: BookStatus?) -> some View {
        let active = selectedStatus == status
        return Button(action: {
            AppHaptics.lightTap()
            selectedStatus = status
        }) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundColor(active ? .white : AppTheme.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(active ? AppTheme.accent : AppTheme.inset))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func specSummary(for list: [BoundBook]) -> String {
        list.map { book in
            let sheets = BindingMath.totalSheets(perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
            let pages = BindingMath.totalPages(folds: book.folds, perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
            let page = BindingMath.pageSize(width: book.sheetWidth, height: book.sheetHeight, folds: book.folds)
            let spine = BindingMath.spineInches(caliper: book.caliper, sheetCount: sheets)
            return "- \(book.name) [\(book.status.title)]: \(pages) pp @ \(BindingMath.inches(page.width))x\(BindingMath.inches(page.height)) in, spine \(BindingMath.inches(spine)) in"
        }.joined(separator: "\n")
    }
}

struct BookCardBody: View {
    let book: BoundBook

    var body: some View {
        let sheets = BindingMath.totalSheets(perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
        let pages = BindingMath.totalPages(folds: book.folds, perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
        let page = BindingMath.pageSize(width: book.sheetWidth, height: book.sheetHeight, folds: book.folds)
        return SoftCard {
            Text(book.name)
                .font(.title3.weight(.semibold))
                .foregroundColor(AppTheme.ink)
            Text("\(book.status.title) · \(book.folds) folds · \(sheets) sheets")
                .font(.subheadline)
                .foregroundColor(AppTheme.ink.opacity(0.7))
            Text("\(pages) pages · \(BindingMath.inches(page.width)) × \(BindingMath.inches(page.height)) in")
                .font(.headline)
                .foregroundColor(AppTheme.accent)
        }
    }
}
