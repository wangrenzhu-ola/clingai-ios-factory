import SwiftUI
import UIKit

struct BookDetailView: View {
    @EnvironmentObject private var store: BookStore
    @EnvironmentObject private var aiService: BinderyAIService
    let bookID: UUID
    @State private var confirmDelete = false
    @State private var copiedSpec = false
    @State private var critiqueResult: BinderyAICritiqueResult?
    @State private var isRunningCritique = false
    @State private var appliedPatchForResultID: UUID?
    @State private var showCloudAIDisclosureSheet = false
    @State private var pendingCritiqueBook: BoundBook?
    @Environment(\.presentationMode) private var presentationMode
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var bookIndex: Int {
        store.books.firstIndex { $0.id == bookID } ?? 0
    }

    private var book: BoundBook? {
        store.books.first { $0.id == bookID }
    }

    private let matrixColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        IndustrialScreen {
            topNavigationBar

            if let book {
                let page = BindingMath.pageSize(width: book.sheetWidth, height: book.sheetHeight, folds: book.folds)
                let perSheet = BindingMath.pagesPerSheet(folds: book.folds)
                let sheets = BindingMath.totalSheets(perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
                let pages = BindingMath.totalPages(folds: book.folds, perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
                let spine = BindingMath.spineInches(caliper: book.caliper, sheetCount: sheets)
                let board = BindingMath.boardSize(pageWidth: page.width, pageHeight: page.height, overhang: book.overhang)
                let cloth = BindingMath.caseSize(boardWidth: board.width, boardHeight: board.height, spine: spine, turnIn: book.turnIn)

                heroSpecCard(book: book, page: page, pages: pages, spine: spine)

                LazyVGrid(columns: matrixColumns, spacing: 12) {
                    specMatrixTile(
                        label: "SHEET & FOLDS",
                        accent: AppTheme.signalGreen,
                        value: "\(BindingMath.inches(book.sheetWidth)) × \(BindingMath.inches(book.sheetHeight))\"",
                        detail: "\(book.folds) folds · \(perSheet) pp/sht"
                    )
                    specMatrixTile(
                        label: "SIGNATURES",
                        accent: AppTheme.cobalt,
                        value: "\(book.signatureCount) × \(book.sheetsPerSignature) sht",
                        detail: "\(sheets) sheets · \(pages) pp"
                    )
                    specMatrixTile(
                        label: "COVER BOARDS",
                        accent: AppTheme.orange,
                        value: "\(BindingMath.inches(board.width)) × \(BindingMath.inches(board.height))\"",
                        detail: "×2 · \(BindingMath.inches(book.overhang))\" overhang"
                    )
                    specMatrixTile(
                        label: "CASE CLOTH",
                        accent: AppTheme.yellow,
                        value: "\(BindingMath.inches(cloth.width)) × \(BindingMath.inches(cloth.height))\"",
                        detail: "\(BindingMath.inches(book.turnIn))\" turn-in · \(BindingMath.inches(book.caliper))\""
                    )
                }

                aiBenchCritiqueCard(book: book)

                if !book.notes.isEmpty {
                    IndustrialCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("BINDERY NOTES")
                                .font(.caption2.weight(.bold))
                                .foregroundColor(AppTheme.inkTertiary)
                            Text(book.notes)
                                .font(.subheadline)
                                .foregroundColor(AppTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                VStack(spacing: 10) {
                    FolioActionButton(title: copiedSpec ? "Copied Spec Sheet" : "Copy Spec Sheet") {
                        copySpecSheet(
                            book: book,
                            page: page,
                            perSheet: perSheet,
                            sheets: sheets,
                            pages: pages,
                            spine: spine,
                            board: board,
                            cloth: cloth
                        )
                    }
                    FolioOutlineButton(title: "Delete") {
                        confirmDelete = true
                    }
                }
            } else {
                IndustrialCard {
                    BenchEmptyNotice(text: "This book is no longer on this iPhone.")
                }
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
        .hidesFloatingDock()
        .onAppear {
            aiService.refreshQuotaIfNewDay()
        }
        .sheet(isPresented: $showCloudAIDisclosureSheet) {
            AIConsentDisclosureSheet(
                onAllow: {
                    aiService.grantAIConsent()
                    showCloudAIDisclosureSheet = false
                    if let target = pendingCritiqueBook {
                        pendingCritiqueBook = nil
                        executeCritique(for: target)
                    }
                },
                onDecline: {
                    showCloudAIDisclosureSheet = false
                    if let target = pendingCritiqueBook {
                        pendingCritiqueBook = nil
                        executeCritique(for: target)
                    }
                }
            )
        }
    }

    private var topNavigationBar: some View {
        ZStack {
            Text("Spec Sheet")
                .font(.headline.weight(.semibold))
                .foregroundColor(AppTheme.ink)

            HStack {
                IndustrialBackButton()
                Spacer()
                if let book {
                    NavigationLink(destination: BookEditorView(existing: book)) {
                        HStack(spacing: 5) {
                            Image(systemName: "pencil")
                                .font(.caption.weight(.bold))
                            Text("Edit")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundColor(AppTheme.orangeHi)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(AppTheme.surfaceHi)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(AppTheme.rim, lineWidth: 1)
                                )
                        )
                    }
                    .isDetailLink(false)
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
    }

    private func heroSpecCard(
        book: BoundBook,
        page: (width: Double, height: Double),
        pages: Int,
        spine: Double
    ) -> some View {
        let statusColor = book.status == .sewing ? AppTheme.yellow : AppTheme.cobalt
        let coverAsset = BookCoverArt.assetName(for: book, fallbackIndex: bookIndex)

        return IndustrialCard(cornerRadius: 22, padding: 15) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 14) {
                    Color.clear
                        .frame(width: 86, height: 108)
                        .overlay(
                            Image(coverAsset)
                                .resizable()
                                .scaledToFill()
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(AppTheme.rim, lineWidth: 1)
                        )

                    VStack(alignment: .leading, spacing: 6) {
                        Text(book.status.title.uppercased())
                            .font(.caption2.weight(.bold))
                            .foregroundColor(statusColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(statusColor.opacity(0.14))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .stroke(statusColor.opacity(0.35), lineWidth: 0.75)
                                    )
                            )

                        Text(book.name)
                            .font(.title3.weight(.bold))
                            .foregroundColor(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)

                        Text("Full sheet \(BindingMath.inches(book.sheetWidth)) × \(BindingMath.inches(book.sheetHeight)) in · \(book.folds)F")
                            .font(.footnote)
                            .monospacedDigit()
                            .foregroundColor(AppTheme.inkSecondary)
                    }

                    Spacer(minLength: 0)
                }

                Rectangle()
                    .fill(AppTheme.rim)
                    .frame(height: 1)

                HStack(spacing: 9) {
                    kpiCell(title: "Total Pages", value: "\(pages)", tint: AppTheme.cobalt)
                    kpiCell(
                        title: "Trim (in)",
                        value: "\(BindingMath.inches(page.width))×\(BindingMath.inches(page.height))",
                        tint: AppTheme.ink
                    )
                    kpiCell(title: "Spine", value: "\(BookCoverArt.spineText(spine))\"", tint: AppTheme.yellow)
                }
            }
        }
    }

    private func kpiCell(title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundColor(AppTheme.inkTertiary)
                .lineLimit(1)
            Text(value)
                .font(.headline.weight(.bold))
                .monospacedDigit()
                .foregroundColor(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(AppTheme.well)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(AppTheme.rim, lineWidth: 0.75)
                )
        )
    }

    private func specMatrixTile(label: String, accent: Color, value: String, detail: String) -> some View {
        IndustrialCard(cornerRadius: 18, padding: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(label)
                    .font(.caption2.weight(.bold))
                    .foregroundColor(accent)
                    .lineLimit(1)

                Text(value)
                    .font(.headline.weight(.bold))
                    .monospacedDigit()
                    .foregroundColor(AppTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text(detail)
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundColor(AppTheme.inkSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private func aiBenchCritiqueCard(book: BoundBook) -> some View {
        let primaryShape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let secondaryShape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let canRunCritique = !isRunningCritique && !aiService.isBusy && !aiService.isQuotaExhausted

        return IndustrialCard(cornerRadius: 20, padding: 15) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 8) {
                    QuobiZenAILogo(size: .compact)

                    Text("AI Bench Critique")
                        .font(.headline.weight(.bold))
                        .foregroundColor(AppTheme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    Spacer(minLength: 4)

                    QuobiZenAIQuotaPill(
                        remaining: aiService.remainingToday,
                        limit: BinderyAIService.dailyLimit
                    )
                }

                Text("Ask AI to audit folds, swell, board square, and cloth turn-in before cutting.")
                    .font(.footnote)
                    .foregroundColor(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 9) {
                    Button(action: {
                        runCritique(for: book)
                    }) {
                        HStack(spacing: 8) {
                            if isRunningCritique {
                                ProgressView()
                                    .tint(AppTheme.canvas)
                            } else {
                                Image(systemName: "sparkles")
                                    .font(.subheadline.weight(.bold))
                                    .accessibilityHidden(true)
                            }

                            Text(isRunningCritique ? "Auditing Specs..." : "Run AI Critique")
                                .font(.callout.weight(.bold))
                        }
                        .foregroundColor(canRunCritique ? AppTheme.canvas : AppTheme.inkTertiary)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .padding(.horizontal, 14)
                        .background(
                            Group {
                                if canRunCritique {
                                    LinearGradient(
                                        colors: [AppTheme.orangeHi, AppTheme.orange],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                } else {
                                    AppTheme.well
                                }
                            }
                        )
                        .clipShape(primaryShape)
                        .overlay(
                            primaryShape.stroke(
                                canRunCritique ? Color.white.opacity(0.24) : AppTheme.rim,
                                lineWidth: 1
                            )
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                    .disabled(!canRunCritique)

                    NavigationLink(destination: BinderyAIAssistantView(contextBook: book)) {
                        HStack(spacing: 8) {
                            Image(systemName: "bubble.left.and.bubble.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(AppTheme.orangeHi)
                                .accessibilityHidden(true)

                            Text("Ask QuobiZen AI")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(AppTheme.ink)

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundColor(AppTheme.inkTertiary)
                                .accessibilityHidden(true)
                        }
                        .padding(.horizontal, 14)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(AppTheme.well)
                        .clipShape(secondaryShape)
                        .overlay(secondaryShape.stroke(AppTheme.rim, lineWidth: 1))
                        .contentShape(Rectangle())
                    }
                    .isDetailLink(false)
                    .buttonStyle(PlainButtonStyle())
                }

                if aiService.isQuotaExhausted {
                    Text("Daily limit reached (20/20) · Resets tomorrow")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(Color(red: 1.0, green: 0.45, blue: 0.42))
                }

                if let result = critiqueResult {
                    Rectangle()
                        .fill(AppTheme.rim)
                        .frame(height: 1)

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .center, spacing: 8) {
                            QuobiZenAIGeneratedBadge(
                                isAIGenerated: result.isAIGenerated,
                                modelName: result.modelName
                            )

                            Spacer(minLength: 4)

                            verdictPill(result.verdict)
                        }

                        Text(result.summary)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)

                        if !result.findings.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                ForEach(Array(result.findings.enumerated()), id: \.offset) { _, finding in
                                    HStack(alignment: .top, spacing: 7) {
                                        Circle()
                                            .fill(verdictColor(result.verdict))
                                            .frame(width: 5, height: 5)
                                            .padding(.top, 6)
                                            .accessibilityHidden(true)

                                        Text(finding)
                                            .font(.footnote)
                                            .foregroundColor(AppTheme.inkSecondary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                        }

                        if appliedPatchForResultID == result.id {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundColor(AppTheme.signalGreen)
                                    .accessibilityHidden(true)

                                Text("AI patch applied to \(book.name)")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundColor(AppTheme.signalGreen)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(AppTheme.signalGreen.opacity(0.14))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(AppTheme.signalGreen.opacity(0.45), lineWidth: 1)
                            )
                        } else if let patch = result.patch, patch.hasChanges {
                            let summaryLines = patch.summaryLines(relativeTo: book)
                            if !summaryLines.isEmpty {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("SUGGESTED SPEC PATCH")
                                        .font(.caption2.weight(.bold))
                                        .foregroundColor(AppTheme.orangeHi)

                                    ForEach(Array(summaryLines.enumerated()), id: \.offset) { _, line in
                                        Text("• \(line)")
                                            .font(.footnote.weight(.medium).monospacedDigit())
                                            .foregroundColor(AppTheme.ink)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }

                                    Button(action: {
                                        applyCritiquePatch(patch, to: book, resultID: result.id)
                                    }) {
                                        HStack(spacing: 6) {
                                            Image(systemName: "wand.and.stars")
                                                .font(.footnote.weight(.bold))
                                                .accessibilityHidden(true)
                                            Text("Apply AI Patch")
                                                .font(.subheadline.weight(.bold))
                                        }
                                        .foregroundColor(AppTheme.canvas)
                                        .frame(maxWidth: .infinity, minHeight: 44)
                                        .background(
                                            LinearGradient(
                                                colors: [AppTheme.signalGreen, AppTheme.cobalt],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(AppTheme.well)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(AppTheme.orange.opacity(0.42), lineWidth: 1)
                                )
                            }
                        }

                        Text("AI-generated guidance · Verify final cuts with QuobiZen calculators")
                            .font(.caption2)
                            .foregroundColor(AppTheme.inkTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [AppTheme.orange.opacity(0.42), AppTheme.cobalt.opacity(0.32)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }

    private func verdictColor(_ verdict: String) -> Color {
        switch verdict.uppercased() {
        case "READY":
            return AppTheme.signalGreen
        case "ADJUST":
            return AppTheme.yellow
        default:
            return AppTheme.orange
        }
    }

    private func verdictPill(_ verdict: String) -> some View {
        let tint = verdictColor(verdict)
        return Text(verdict.uppercased())
            .font(.caption2.weight(.bold))
            .foregroundColor(tint)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(tint.opacity(0.16))
            )
            .overlay(
                Capsule()
                    .stroke(tint.opacity(0.45), lineWidth: 1)
            )
    }

    private func runCritique(for book: BoundBook) {
        guard !isRunningCritique, !aiService.isBusy, !aiService.isQuotaExhausted else { return }
        AppHaptics.mediumTap()
        if !aiService.hasValidAIConsent {
            pendingCritiqueBook = book
            showCloudAIDisclosureSheet = true
            return
        }
        executeCritique(for: book)
    }

    private func executeCritique(for book: BoundBook) {
        guard !isRunningCritique, !aiService.isBusy else { return }
        isRunningCritique = true
        appliedPatchForResultID = nil
        Task {
            let result = await aiService.critique(book: book)
            if reduceMotion {
                critiqueResult = result
            } else {
                withAnimation(.easeInOut(duration: 0.2)) {
                    critiqueResult = result
                }
            }
            isRunningCritique = false
        }
    }

    private func applyCritiquePatch(_ patch: BinderyAIPatch, to book: BoundBook, resultID: UUID) {
        store.update(patch.applied(to: book))
        AppHaptics.success()
        if reduceMotion {
            appliedPatchForResultID = resultID
        } else {
            withAnimation(.easeInOut(duration: 0.2)) {
                appliedPatchForResultID = resultID
            }
        }
    }

    private func copySpecSheet(
        book: BoundBook,
        page: (width: Double, height: Double),
        perSheet: Int,
        sheets: Int,
        pages: Int,
        spine: Double,
        board: (width: Double, height: Double),
        cloth: (width: Double, height: Double)
    ) {
        var lines = [
            "\(book.name) [\(book.status.title)]",
            "Sheet & Folds: \(BindingMath.inches(book.sheetWidth)) x \(BindingMath.inches(book.sheetHeight)) in, \(book.folds) folds (\(perSheet) pp/sheet)",
            "Trim Size: \(BindingMath.inches(page.width)) x \(BindingMath.inches(page.height)) in",
            "Signatures: \(book.signatureCount) x \(book.sheetsPerSignature) sheets = \(sheets) sheets (\(pages) pages)",
            "Spine: \(BookCoverArt.spineText(spine)) in (\(BindingMath.inches(book.caliper)) in caliper)",
            "Cover Boards (x2): \(BindingMath.inches(board.width)) x \(BindingMath.inches(board.height)) in (\(BindingMath.inches(book.overhang)) in overhang)",
            "Case Cloth: \(BindingMath.inches(cloth.width)) x \(BindingMath.inches(cloth.height)) in (\(BindingMath.inches(book.turnIn)) in turn-in)"
        ]
        if !book.notes.isEmpty {
            lines.append("Notes: \(book.notes)")
        }
        UIPasteboard.general.string = lines.joined(separator: "\n")
        AppHaptics.success()
        if reduceMotion {
            copiedSpec = true
        } else {
            withAnimation(.easeInOut(duration: 0.2)) {
                copiedSpec = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            if reduceMotion {
                copiedSpec = false
            } else {
                withAnimation(.easeInOut(duration: 0.25)) {
                    copiedSpec = false
                }
            }
        }
    }
}
