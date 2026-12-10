import SwiftUI

struct BinderyAIAssistantView: View {
    var contextBook: BoundBook? = nil

    @EnvironmentObject private var aiService: BinderyAIService
    @EnvironmentObject private var store: BookStore
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selectedBookID: UUID?
    @State private var didInitializeContext = false
    @State private var draftQuestion = ""
    @State private var showCloudAIDisclosureSheet = false
    @State private var pendingQuestion: String?
    @FocusState private var isInputFocused: Bool

    private static let quickPrompts: [String] = [
        "Will 3 folds crack my spine?",
        "Ideal thread & sewing for this book?",
        "How to check paper grain direction?",
        "How do I calculate case cloth turn-in?"
    ]

    private var activeBook: BoundBook? {
        guard let selectedBookID else { return nil }
        if let live = store.books.first(where: { $0.id == selectedBookID }) {
            return live
        }
        if let contextBook, contextBook.id == selectedBookID {
            return contextBook
        }
        return nil
    }

    private var trimmedDraft: String {
        draftQuestion.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSend: Bool {
        !trimmedDraft.isEmpty && !aiService.isBusy && !aiService.isQuotaExhausted
    }

    var body: some View {
        ZStack {
            CarbonBackdrop()

            VStack(spacing: 0) {
                headerBar
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 10)

                Rectangle()
                    .fill(AppTheme.rim)
                    .frame(height: 1)

                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 14) {
                            scopeBannerCard

                            bookContextSection

                            quickPromptsSection

                            if let error = aiService.lastError, !error.isEmpty {
                                errorNoticeCard(error)
                            }

                            if aiService.messages.isEmpty && !aiService.isBusy {
                                emptyConversationCard
                            } else {
                                ForEach(aiService.messages) { message in
                                    messageThreadView(message)
                                        .id(message.id)
                                }
                            }

                            if aiService.isBusy {
                                busyIndicatorCard
                                    .id("ai-busy-indicator")
                            }

                            Color.clear
                                .frame(height: 8)
                                .id("ai-bottom-anchor")
                        }
                        .frame(maxWidth: horizontalSizeClass == .regular ? 720 : .infinity, alignment: .leading)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.horizontal, 18)
                        .padding(.top, 14)
                        .padding(.bottom, 18)
                    }
                    .appScrollDismissesKeyboard()
                    .onChange(of: aiService.messages.count) { _ in
                        scrollToBottom(proxy)
                    }
                    .onChange(of: aiService.isBusy) { busy in
                        if busy {
                            scrollToBottom(proxy)
                        }
                    }
                }

                composerBar
            }
        }
        .appHiddenNavigationBar()
        .hidesFloatingDock()
        .onAppear {
            aiService.refreshQuotaIfNewDay()
            if !didInitializeContext {
                didInitializeContext = true
                selectedBookID = contextBook?.id
            }
        }
        .sheet(isPresented: $showCloudAIDisclosureSheet) {
            AIConsentDisclosureSheet(
                onAllow: {
                    aiService.grantAIConsent()
                    showCloudAIDisclosureSheet = false
                    if let question = pendingQuestion {
                        pendingQuestion = nil
                        let book = activeBook
                        Task {
                            await aiService.ask(question: question, contextBook: book)
                        }
                    }
                },
                onDecline: {
                    showCloudAIDisclosureSheet = false
                    if let question = pendingQuestion {
                        pendingQuestion = nil
                        let book = activeBook
                        Task {
                            await aiService.ask(question: question, contextBook: book)
                        }
                    }
                }
            )
        }
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            IndustrialBackButton()

            HStack(spacing: 8) {
                QuobiZenAILogo(size: .compact)

                Text("QuobiZen AI")
                    .font(.headline.weight(.bold))
                    .foregroundColor(AppTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            Spacer(minLength: 4)

            QuobiZenAIQuotaPill(
                remaining: aiService.remainingToday,
                limit: BinderyAIService.dailyLimit
            )

            if !aiService.messages.isEmpty {
                IndustrialIconButton(
                    symbol: "trash",
                    tint: AppTheme.inkSecondary,
                    accessibilityLabel: "Clear conversation"
                ) {
                    aiService.clearHistory()
                }
                .disabled(aiService.isBusy)
            }
        }
    }

    private var scopeBannerCard: some View {
        IndustrialCard(cornerRadius: 18, padding: 14) {
            HStack(alignment: .top, spacing: 12) {
                QuobiZenAILogo(size: .regular)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Ask QuobiZen AI")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(AppTheme.ink)

                    Text("Bookbinding & QuobiZen app topics only · 20 queries/day")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(AppTheme.orangeHi)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("Ask about folds, paper grain, signatures, sewing thread, cover boards, or cloth turn-in.")
                        .font(.caption)
                        .foregroundColor(AppTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 8) {
                        Text(aiService.hasValidAIConsent ? "Cloud AI: Enabled" : "Mode: Offline Local Rules")
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(aiService.hasValidAIConsent ? AppTheme.signalGreen : AppTheme.cobalt)

                        if !aiService.hasValidAIConsent {
                            Button(action: {
                                AppHaptics.lightTap()
                                pendingQuestion = nil
                                showCloudAIDisclosureSheet = true
                            }) {
                                Text("Review Disclosure")
                                    .font(.caption2.weight(.bold))
                                    .foregroundColor(AppTheme.orangeHi)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 2)
                }
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [AppTheme.orange.opacity(0.45), AppTheme.cobalt.opacity(0.35)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }

    @ViewBuilder
    private var bookContextSection: some View {
        if let book = activeBook {
            let page = BindingMath.pageSize(width: book.sheetWidth, height: book.sheetHeight, folds: book.folds)
            let sheets = BindingMath.totalSheets(perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
            let spine = BindingMath.spineInches(caliper: book.caliper, sheetCount: sheets)

            HStack(spacing: 10) {
                Image(systemName: "book.closed.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(AppTheme.cobalt)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("CONTEXT · \(book.name)")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.ink)
                        .lineLimit(1)

                    Text("\(BindingMath.inches(page.width))×\(BindingMath.inches(page.height))\" · \(book.folds)F · \(BookCoverArt.spineText(spine))\" spine")
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundColor(AppTheme.cobalt)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Button(action: {
                    AppHaptics.lightTap()
                    selectedBookID = nil
                }) {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.inkSecondary)
                        .frame(width: 28, height: 28)
                        .background(AppTheme.surfaceHi)
                        .clipShape(Circle())
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove book context")
            }
            .padding(.leading, 12)
            .padding(.trailing, 4)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.well)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AppTheme.cobalt.opacity(0.45), lineWidth: 1)
            )
        } else if !store.books.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("ATTACH BOOK SPEC (OPTIONAL)")
                    .font(.caption2.weight(.bold))
                    .foregroundColor(AppTheme.inkTertiary)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.books) { book in
                            let sheets = BindingMath.totalSheets(perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
                            let spine = BindingMath.spineInches(caliper: book.caliper, sheetCount: sheets)

                            Button(action: {
                                AppHaptics.lightTap()
                                selectedBookID = book.id
                            }) {
                                HStack(spacing: 6) {
                                    Image(systemName: "book.closed")
                                        .font(.caption.weight(.semibold))
                                        .foregroundColor(AppTheme.orangeHi)
                                        .accessibilityHidden(true)

                                    Text(book.name)
                                        .font(.caption.weight(.semibold))
                                        .foregroundColor(AppTheme.ink)
                                        .lineLimit(1)

                                    Text("\(book.folds)F · \(BookCoverArt.spineText(spine))\"")
                                        .font(.caption2.weight(.medium).monospacedDigit())
                                        .foregroundColor(AppTheme.inkSecondary)
                                        .lineLimit(1)
                                }
                                .padding(.horizontal, 12)
                                .frame(minHeight: 44)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(AppTheme.surfaceHi)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(AppTheme.rim, lineWidth: 1)
                                )
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Attach \(book.name) specs")
                        }
                    }
                    .padding(.horizontal, 18)
                }
                .padding(.horizontal, -18)
            }
        }
    }

    private var quickPromptsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("QUICK BINDERY QUESTIONS")
                .font(.caption2.weight(.bold))
                .foregroundColor(AppTheme.inkTertiary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Self.quickPrompts, id: \.self) { prompt in
                        Button(action: {
                            AppHaptics.lightTap()
                            draftQuestion = prompt
                            submitQuestion()
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "sparkles")
                                    .font(.caption2.weight(.bold))
                                    .foregroundColor(aiService.isQuotaExhausted ? AppTheme.inkTertiary : AppTheme.orangeHi)
                                    .accessibilityHidden(true)

                                Text(prompt)
                                    .font(.caption.weight(.semibold))
                                    .foregroundColor(aiService.isQuotaExhausted ? AppTheme.inkTertiary : AppTheme.ink)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(AppTheme.surfaceHi)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(
                                        aiService.isQuotaExhausted ? AppTheme.rim : AppTheme.orange.opacity(0.35),
                                        lineWidth: 1
                                    )
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(aiService.isBusy || aiService.isQuotaExhausted)
                        .opacity(aiService.isBusy || aiService.isQuotaExhausted ? 0.55 : 1)
                    }
                }
                .padding(.horizontal, 18)
            }
            .padding(.horizontal, -18)
        }
    }

    private func errorNoticeCard(_ message: String) -> some View {
        IndustrialCard(cornerRadius: 14, padding: 12) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(AppTheme.yellow)
                    .accessibilityHidden(true)

                Text(message)
                    .font(.footnote)
                    .foregroundColor(Color(red: 1.0, green: 0.45, blue: 0.42))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var emptyConversationCard: some View {
        IndustrialCard(cornerRadius: 18, padding: 15) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Bench Assistant Ready")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(AppTheme.ink)

                Text("Pick a quick question above or type your own question about folding, sewing, grain direction, or QuobiZen sizing calculators.")
                    .font(.footnote)
                    .foregroundColor(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func messageThreadView(_ message: BinderyAIMessage) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Capsule()
                    .fill(AppTheme.orange)
                    .frame(width: 3, height: 18)
                    .accessibilityHidden(true)

                Text(message.question)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.well)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AppTheme.rim, lineWidth: 1)
            )

            IndustrialCard(cornerRadius: 18, padding: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 6) {
                        QuobiZenAIGeneratedBadge(
                            isAIGenerated: message.isAIGenerated,
                            modelName: message.modelName
                        )

                        if !message.isInScope {
                            HStack(spacing: 5) {
                                Image(systemName: "scope")
                                    .font(.caption2.weight(.bold))
                                    .accessibilityHidden(true)
                                Text("Bindery Scope Only · Not counted")
                                    .font(.caption2.weight(.bold))
                            }
                            .foregroundColor(AppTheme.yellow)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(AppTheme.yellow.opacity(0.16))
                            )
                            .overlay(
                                Capsule()
                                    .stroke(AppTheme.yellow.opacity(0.45), lineWidth: 1)
                            )
                        }
                    }

                    Text(message.answer)
                        .font(.subheadline)
                        .foregroundColor(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)

                    Rectangle()
                        .fill(AppTheme.rim)
                        .frame(height: 1)

                    Text("AI-generated guidance · Verify final cuts with QuobiZen calculators")
                        .font(.caption2)
                        .foregroundColor(AppTheme.inkTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var busyIndicatorCard: some View {
        IndustrialCard(cornerRadius: 16, padding: 14) {
            HStack(spacing: 10) {
                ProgressView()
                    .tint(AppTheme.orangeHi)
                Text("QuobiZen AI is checking your bindery question...")
                    .font(.footnote.weight(.medium))
                    .foregroundColor(AppTheme.inkSecondary)
            }
        }
    }

    private var composerBar: some View {
        let fieldShape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let sendShape = RoundedRectangle(cornerRadius: 14, style: .continuous)

        return VStack(alignment: .leading, spacing: 8) {
            if aiService.isQuotaExhausted {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(Color(red: 1.0, green: 0.45, blue: 0.42))
                        .accessibilityHidden(true)

                    Text("Daily limit reached (20/20) · Resets tomorrow")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(Color(red: 1.0, green: 0.45, blue: 0.42))
                }
            }

            HStack(spacing: 10) {
                TextField(
                    aiService.isQuotaExhausted
                        ? "Daily limit reached (20/20)"
                        : "Ask about folds, grain, sewing, or cloth...",
                    text: $draftQuestion
                )
                .font(.subheadline)
                .foregroundColor(AppTheme.ink)
                .tint(AppTheme.orange)
                .focused($isInputFocused)
                .submitLabel(.send)
                .onSubmit {
                    submitQuestion()
                }
                .disabled(aiService.isBusy || aiService.isQuotaExhausted)
                .padding(.horizontal, 13)
                .frame(minHeight: 44)
                .background(AppTheme.well)
                .clipShape(fieldShape)
                .overlay(fieldShape.stroke(isInputFocused ? AppTheme.orange.opacity(0.6) : AppTheme.rim, lineWidth: 1))

                Button(action: submitQuestion) {
                    Group {
                        if aiService.isBusy {
                            ProgressView()
                                .tint(AppTheme.canvas)
                        } else {
                            Image(systemName: "sparkles")
                                .font(.callout.weight(.bold))
                                .foregroundColor(canSend ? AppTheme.canvas : AppTheme.inkTertiary)
                        }
                    }
                    .frame(width: 46, height: 44)
                    .background(
                        Group {
                            if canSend {
                                LinearGradient(
                                    colors: [AppTheme.orangeHi, AppTheme.orange],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            } else {
                                AppTheme.surfaceHi
                            }
                        }
                    )
                    .clipShape(sendShape)
                    .overlay(
                        sendShape.stroke(canSend ? Color.white.opacity(0.24) : AppTheme.rim, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .disabled(!canSend)
                .accessibilityLabel("Send question to QuobiZen AI")
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background(
            AppTheme.surfaceLo
                .overlay(
                    Rectangle()
                        .fill(AppTheme.rim)
                        .frame(height: 1),
                    alignment: .top
                )
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func submitQuestion() {
        let question = trimmedDraft
        guard !question.isEmpty, !aiService.isBusy, !aiService.isQuotaExhausted else { return }
        AppHaptics.mediumTap()
        isInputFocused = false
        BinderyKeyboard.dismiss()
        draftQuestion = ""
        let book = activeBook
        if BinderyAIScopeGuard.isInScope(question, hasContextBook: book != nil), !aiService.hasValidAIConsent {
            pendingQuestion = question
            showCloudAIDisclosureSheet = true
            return
        }
        Task {
            await aiService.ask(question: question, contextBook: book)
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        if reduceMotion {
            proxy.scrollTo("ai-bottom-anchor", anchor: .bottom)
        } else {
            withAnimation(.easeOut(duration: 0.22)) {
                proxy.scrollTo("ai-bottom-anchor", anchor: .bottom)
            }
        }
    }
}
