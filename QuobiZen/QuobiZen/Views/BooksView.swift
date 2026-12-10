import SwiftUI
import UIKit

enum BookCoverArt {
    static func assetName(for book: BoundBook, fallbackIndex: Int = 0) -> String {
        let lower = book.name.lowercased()
        if lower.contains("expedition") || lower.contains("orange") || lower.contains("field") {
            return "usBookOrange"
        }
        if lower.contains("grid") || lower.contains("slate") || lower.contains("ledger") {
            return "usBookSlate"
        }
        if lower.contains("denim") || lower.contains("indigo") || lower.contains("octavo") {
            return "usBookDenim"
        }
        let cycle = ["usBookOrange", "usBookSlate", "usBookDenim"]
        return cycle[abs(fallbackIndex) % cycle.count]
    }

    static func spineText(_ value: Double) -> String {
        String(format: "%.3f", value)
    }
}

struct BooksView: View {
    @EnvironmentObject private var store: BookStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var query = ""
    @State private var selectedStatus: BookStatus?
    @State private var showSearch = false
    @State private var copiedSummary = false

    private let gridColumns = [
        GridItem(.flexible(), spacing: 13),
        GridItem(.flexible(), spacing: 13)
    ]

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

    private var sewingCount: Int {
        store.books.filter { $0.status == .sewing }.count
    }

    private var planningCount: Int {
        store.books.filter { $0.status == .planning }.count
    }

    var body: some View {
        IndustrialScreen {
            topHeader

            if copiedSummary {
                copiedBanner
            }

            if showSearch {
                FolioTextBox(title: "Filter books", text: $query)
            }

            underlineFilterBar

            if let note = store.startupNote {
                IndustrialCard {
                    BenchEmptyNotice(text: note)
                }
            }

            if let persistError = store.persistError {
                IndustrialCard {
                    BenchEmptyNotice(text: persistError)
                }
            }

            if store.books.isEmpty {
                emptyWorkshopCard
            } else if filteredBooks.isEmpty {
                emptyFilterCard
            } else {
                if let hero = filteredBooks.first {
                    NavigationLink(destination: BookDetailView(bookID: hero.id)) {
                        HeroBookCard(book: hero)
                    }
                    .isDetailLink(false)
                    .buttonStyle(PlainButtonStyle())
                }

                let remaining = Array(filteredBooks.dropFirst())
                if !remaining.isEmpty {
                    LazyVGrid(columns: gridColumns, spacing: 13) {
                        ForEach(Array(remaining.enumerated()), id: \.element.id) { offset, book in
                            NavigationLink(destination: BookDetailView(bookID: book.id)) {
                                GridBookCard(book: book, gridIndex: offset)
                            }
                            .isDetailLink(false)
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }

                newBookFooterStrip
            }
        }
    }

    private var topHeader: some View {
        HStack(alignment: .center, spacing: 10) {
            Text("Books")
                .font(.largeTitle.weight(.bold))
                .foregroundColor(AppTheme.ink)
            Spacer()
            NavigationLink(destination: BinderyAIAssistantView()) {
                HStack(spacing: 6) {
                    QuobiZenAILogo(size: .compact)
                        .scaleEffect(0.84)
                        .frame(width: 24, height: 24)
                    Text("AI")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(AppTheme.ink)
                }
                .padding(.leading, 8)
                .padding(.trailing, 11)
                .frame(minHeight: 44)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    AppTheme.orange.opacity(0.24),
                                    AppTheme.surfaceHi,
                                    AppTheme.cobalt.opacity(0.16)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                )
                .overlay(
                    Capsule()
                        .stroke(
                            LinearGradient(
                                colors: [AppTheme.orangeHi.opacity(0.75), AppTheme.cobalt.opacity(0.5)],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            lineWidth: 1
                        )
                )
                .contentShape(Capsule())
            }
            .isDetailLink(false)
            .buttonStyle(PlainButtonStyle())
            .accessibilityIdentifier("books-ai-entry")
            .accessibilityLabel("Ask QuobiZen AI")
            .accessibilityHint("Opens the QuobiZen AI bookbinding assistant")
            IndustrialIconButton(
                symbol: showSearch ? "xmark" : "magnifyingglass",
                tint: showSearch ? AppTheme.orange : AppTheme.ink,
                accessibilityLabel: showSearch ? "Close search" : "Search books"
            ) {
                runMotion(.easeInOut(duration: 0.2)) {
                    showSearch.toggle()
                    if !showSearch {
                        query = ""
                        BinderyKeyboard.dismiss()
                    }
                }
            }
            IndustrialIconButton(
                symbol: copiedSummary ? "checkmark" : "square.and.arrow.up",
                tint: copiedSummary ? AppTheme.signalGreen : AppTheme.orangeHi,
                accessibilityLabel: copiedSummary ? "Copied spec summary" : "Copy bindery spec summary"
            ) {
                copySpecSummary()
            }
        }
    }

    private var copiedBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.footnote.weight(.semibold))
                .foregroundColor(AppTheme.signalGreen)
            Text("Copied bindery spec sheet")
                .font(.footnote.weight(.semibold))
                .foregroundColor(AppTheme.ink)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(AppTheme.surfaceHi)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(AppTheme.signalGreen.opacity(0.45), lineWidth: 1)
                )
        )
    }

    private var underlineFilterBar: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 20) {
                    filterTab(title: "All Builds (\(store.books.count))", status: nil)
                    filterTab(title: "Sewing (\(sewingCount))", status: .sewing)
                    filterTab(title: "Planning (\(planningCount))", status: .planning)
                }
            }
            Rectangle()
                .fill(AppTheme.rim)
                .frame(height: 1)
        }
    }

    private func filterTab(title: String, status: BookStatus?) -> some View {
        let active = selectedStatus == status
        return Button(action: {
            AppHaptics.lightTap()
            runMotion(.easeInOut(duration: 0.18)) {
                selectedStatus = status
            }
        }) {
            VStack(spacing: 8) {
                Text(title)
                    .font(.subheadline.weight(active ? .bold : .medium))
                    .monospacedDigit()
                    .foregroundColor(active ? AppTheme.ink : AppTheme.inkSecondary)
                    .lineLimit(1)
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(active ? AppTheme.orange : Color.clear)
                    .frame(height: 2.5)
            }
            .padding(.top, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var emptyWorkshopCard: some View {
        IndustrialCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "books.vertical")
                        .font(.title3.weight(.semibold))
                        .foregroundColor(AppTheme.orange)
                    Text("Workshop bench is clear")
                        .font(.headline.weight(.bold))
                        .foregroundColor(AppTheme.ink)
                }
                BenchEmptyNotice(text: "No books yet. A new book starts from the full sheet, before any fold.")
                NavigationLink(destination: BookEditorView(existing: nil)) {
                    HStack(spacing: 8) {
                        Image(systemName: "plus")
                            .font(.subheadline.weight(.bold))
                        Text("New book")
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundColor(AppTheme.well)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        LinearGradient(
                            colors: [AppTheme.orangeHi, AppTheme.orange],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .isDetailLink(false)
                .buttonStyle(PlainButtonStyle())
            }
        }
    }

    private var emptyFilterCard: some View {
        IndustrialCard {
            VStack(alignment: .leading, spacing: 12) {
                BenchEmptyNotice(text: "No books match the current filter.")
                Button(action: {
                    AppHaptics.lightTap()
                    query = ""
                    selectedStatus = nil
                }) {
                    Text("Reset filter")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppTheme.orangeHi)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(AppTheme.well)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(AppTheme.rim, lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }

    private var newBookFooterStrip: some View {
        NavigationLink(destination: BookEditorView(existing: nil)) {
            HStack(spacing: 10) {
                Image(systemName: "plus")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(AppTheme.orangeHi)
                    .frame(width: 28, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(AppTheme.orange.opacity(0.16))
                    )
                Text("New book")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppTheme.ink)
                Spacer()
                Text("Sheet · Folds · Case")
                    .font(.caption)
                    .foregroundColor(AppTheme.inkTertiary)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(AppTheme.inkTertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppTheme.surfaceLo)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(AppTheme.rim, lineWidth: 1)
                    )
            )
        }
        .isDetailLink(false)
        .buttonStyle(PlainButtonStyle())
    }

    private func copySpecSummary() {
        let target = filteredBooks.isEmpty ? store.books : filteredBooks
        guard !target.isEmpty else {
            AppHaptics.warning()
            return
        }
        UIPasteboard.general.string = specSummary(for: target)
        AppHaptics.success()
        runMotion(.easeInOut(duration: 0.2)) {
            copiedSummary = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            runMotion(.easeInOut(duration: 0.25)) {
                copiedSummary = false
            }
        }
    }

    private func runMotion(_ animation: Animation, _ updates: () -> Void) {
        if reduceMotion {
            updates()
        } else {
            withAnimation(animation, updates)
        }
    }

    private func specSummary(for list: [BoundBook]) -> String {
        list.map { book in
            let sheets = BindingMath.totalSheets(perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
            let pages = BindingMath.totalPages(folds: book.folds, perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
            let page = BindingMath.pageSize(width: book.sheetWidth, height: book.sheetHeight, folds: book.folds)
            let spine = BindingMath.spineInches(caliper: book.caliper, sheetCount: sheets)
            return "- \(book.name) [\(book.status.title)]: \(pages) pp @ \(BindingMath.inches(page.width))x\(BindingMath.inches(page.height)) in, spine \(BookCoverArt.spineText(spine)) in"
        }.joined(separator: "\n")
    }
}

private struct HeroBookCard: View {
    let book: BoundBook

    var body: some View {
        let sheets = BindingMath.totalSheets(perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
        let pages = BindingMath.totalPages(folds: book.folds, perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
        let page = BindingMath.pageSize(width: book.sheetWidth, height: book.sheetHeight, folds: book.folds)
        let spine = BindingMath.spineInches(caliper: book.caliper, sheetCount: sheets)
        let asset = BookCoverArt.assetName(for: book, fallbackIndex: 0)

        ZStack(alignment: .bottom) {
            Color.clear
                .frame(height: 184)
                .overlay(
                    Image(asset)
                        .resizable()
                        .scaledToFill()
                )
                .clipped()

            LinearGradient(
                colors: [
                    Color.clear,
                    AppTheme.well.opacity(0.55),
                    AppTheme.well.opacity(0.94)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 112)

            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(book.name)
                        .font(.title3.weight(.bold))
                        .foregroundColor(AppTheme.ink)
                        .lineLimit(2)
                    Text("\(pages) PP · \(BindingMath.inches(page.width))×\(BindingMath.inches(page.height))\" · \(BookCoverArt.spineText(spine))\" SPINE")
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                        .foregroundColor(AppTheme.cobalt)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                Spacer(minLength: 4)

                Text("Open")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(AppTheme.well)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(
                        LinearGradient(
                            colors: [AppTheme.orangeHi, AppTheme.orange],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .shadow(color: AppTheme.orange.opacity(0.32), radius: 8, x: 0, y: 4)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 14)
        }
        .background(AppTheme.surfaceLo)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(AppTheme.rim, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.45), radius: 14, x: 0, y: 8)
    }
}

private struct GridBookCard: View {
    let book: BoundBook
    let gridIndex: Int

    var body: some View {
        let sheets = BindingMath.totalSheets(perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
        let pages = BindingMath.totalPages(folds: book.folds, perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
        let spine = BindingMath.spineInches(caliper: book.caliper, sheetCount: sheets)
        let asset = BookCoverArt.assetName(for: book, fallbackIndex: gridIndex + 1)
        let statusTint = book.status == .sewing ? AppTheme.yellow : AppTheme.cobalt
        let specTint = book.status == .sewing ? AppTheme.orangeHi : AppTheme.cobalt

        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Color.clear
                    .frame(height: 200)
                    .overlay(
                        Image(asset)
                            .resizable()
                            .scaledToFill()
                    )
                    .clipped()
                    .overlay(
                        LinearGradient(
                            colors: [Color.clear, AppTheme.surfaceLo.opacity(0.55)],
                            startPoint: .center,
                            endPoint: .bottom
                        )
                    )

                Text(book.status.title)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(statusTint)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(AppTheme.well.opacity(0.84))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(statusTint.opacity(0.32), lineWidth: 0.75)
                            )
                    )
                    .padding(10)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(book.name)
                    .font(.headline.weight(.semibold))
                    .foregroundColor(AppTheme.ink)
                    .lineLimit(1)
                Text("\(book.folds) folds · \(sheets) sheets")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundColor(AppTheme.inkSecondary)
                    .lineLimit(1)
                Text("\(pages) pp · \(BookCoverArt.spineText(spine))\"")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundColor(specTint)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(
            LinearGradient(
                colors: [AppTheme.surfaceHi, AppTheme.surfaceLo],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(AppTheme.rim, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.38), radius: 12, x: 0, y: 6)
    }
}
