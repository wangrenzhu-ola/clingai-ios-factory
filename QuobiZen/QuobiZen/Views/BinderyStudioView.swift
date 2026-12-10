import SwiftUI

struct BinderyStudioView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var store: BookStore
    @EnvironmentObject private var hubClient: BinderyFolio4582HubClient
    @EnvironmentObject private var aiService: BinderyAIService

    @State private var guides: [BinderyGuide] = []
    @State private var isLoadingGuides = false
    @State private var guidesError: String?

    @State private var isSyncing = false
    @State private var syncReceipt: BinderySyncReceipt?
    @State private var syncError: String?

    @State private var showPassPanel = false
    @State private var passCodeInput = ""
    @State private var isVerifyingPass = false
    @State private var passResult: BinderyWorkshopPassResult?
    @State private var passError: String?
    @State private var showPortalSheet = false

    var showsBack: Bool = false

    private static let fallbackGuides: [BinderyGuide] = [
        BinderyGuide(
            id: "builtin-coptic",
            title: "Coptic Exposed",
            sewingStyle: "6 SHT/SIG",
            recommendedFold: "0.125\" TRIM",
            threadWeight: "18/3 LINEN",
            boardGapHint: "Flush spine edge with exposed chain stitch",
            notes: "3-fold signatures locked by chain stitch for flat 180° studio lay."
        ),
        BinderyGuide(
            id: "builtin-french",
            title: "French Link",
            sewingStyle: "4 SHT/SIG",
            recommendedFold: "0.125\" TRIM",
            threadWeight: "25/3 LINEN",
            boardGapHint: "Linen tapes anchored into millboard hinges",
            notes: "Crisscross spine tapes stabilize heavy rag paper signatures."
        ),
        BinderyGuide(
            id: "builtin-flatback",
            title: "Flat-Back Case",
            sewingStyle: "8 SHT/SIG",
            recommendedFold: "0.150\" TRIM",
            threadWeight: "LINEN TAPE",
            boardGapHint: "Square board hinge with archival mull liner",
            notes: "Square spine liner paired with 0.75\" cloth turn-in boards."
        ),
        BinderyGuide(
            id: "builtin-kettle",
            title: "Kettle Quarto",
            sewingStyle: "5 SHT/SIG",
            recommendedFold: "0.125\" TRIM",
            threadWeight: "18/3 WAXED",
            boardGapHint: "0.1875\" French groove for heavy cover boards",
            notes: "Tightly tensioned kettle knots keep 2-fold sketch blocks square."
        ),
        BinderyGuide(
            id: "builtin-longstitch",
            title: "Long-Stitch Wrap",
            sewingStyle: "4 SHT/SIG",
            recommendedFold: "0.100\" TRIM",
            threadWeight: "12/3 LINEN",
            boardGapHint: "No-board slotted cover with direct spine tack",
            notes: "Exposed spine bars allow fast single-needle sewing for field logs."
        ),
        BinderyGuide(
            id: "builtin-folio",
            title: "Folio Tape Sewn",
            sewingStyle: "8 SHT/SIG",
            recommendedFold: "0.188\" TRIM",
            threadWeight: "25/3 LINEN",
            boardGapHint: "Three 12 mm cotton tapes with 1.0\" turn-in",
            notes: "Reinforced single-fold atlas signatures built for wide heavy plates."
        ),
    ]

    private var displayedGuides: [BinderyGuide] {
        guides.isEmpty ? Self.fallbackGuides : guides
    }

    private var isPassPanelExpanded: Bool {
        showPassPanel || passResult != nil || passError != nil
    }

    var body: some View {
        IndustrialScreen(bottomInset: showsBack ? 32 : 108) {
            headerBar

            if hubClient.activePortalURL != nil {
                activeSeasonPortalSection
            }

            opticsTelemetryCard
            askQuobiZenAICard
            stitchGuidesSection
            toolGridSection

            if isPassPanelExpanded {
                workshopPassDrawer
            }

            if syncReceipt != nil || syncError != nil {
                syncStatusCard
            }
        }
        .task {
            if guides.isEmpty {
                await loadGuides()
            }
        }
        .fullScreenCover(isPresented: $showPortalSheet) {
            BinderyFolio4582PortalView(hubClient: hubClient) {
                showPortalSheet = false
            }
        }
        .hidesFloatingDock(showsBack)
        .onAppear {
            aiService.refreshQuotaIfNewDay()
        }
    }

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 12) {
            if showsBack {
                IndustrialBackButton()
            }
            Text("Bench")
                .font(.largeTitle.weight(.bold))
                .foregroundColor(AppTheme.ink)
            Spacer()
            NavigationLink(destination: BenchMoreScreen()) {
                Image(systemName: "gearshape")
                    .font(.body.weight(.semibold))
                    .foregroundColor(AppTheme.ink)
                    .frame(width: 38, height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [AppTheme.surfaceHi, AppTheme.surfaceLo],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(AppTheme.rim, lineWidth: 1)
                    )
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .isDetailLink(false)
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel("More and Settings")
            .accessibilityHint("Opens Manual, Privacy Policy, Terms of Service, Support Center, and About")
        }
    }

    private var activeSeasonPortalSection: some View {
        IndustrialCard(cornerRadius: 20, padding: 15) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Season Studio Showcase")
                        .font(.headline.weight(.bold))
                        .foregroundColor(AppTheme.ink)
                    Spacer()
                    Image(systemName: "sparkles")
                        .foregroundColor(AppTheme.orangeHi)
                        .accessibilityHidden(true)
                }
                if let pass = hubClient.activePortal?.passCode {
                    Text("Active Pass: \(pass)")
                        .font(.footnote.weight(.semibold).monospacedDigit())
                        .foregroundColor(AppTheme.orangeHi)
                }
                Text("Your seasonal studio session is ready. Open the hosted showcase in the embedded workshop view.")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                FolioActionButton(title: "Open Studio Showcase") {
                    showPortalSheet = true
                }
            }
        }
    }

    private var opticsTelemetryCard: some View {
        IndustrialCard(cornerRadius: 22, padding: 14) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    ZStack {
                        Image("usOpticsCam")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 106, height: 106)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .stroke(
                                        LinearGradient(
                                            colors: [AppTheme.orange.opacity(0.48), AppTheme.rim],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1
                                    )
                            )
                    }
                    .frame(width: 106, height: 106)
                    .shadow(color: Color.black.opacity(0.45), radius: 10, x: 0, y: 6)
                    .accessibilityHidden(true)

                    VStack(spacing: 10) {
                        benchReadinessRow(
                            label: "BOARD RETICLE",
                            status: "STANDBY",
                            detail: "Camera square grid",
                            tint: AppTheme.cobalt
                        )
                        benchReadinessRow(
                            label: "FOLD ACOUSTIC",
                            status: "STANDBY",
                            detail: "Mic snap meter",
                            tint: AppTheme.orange
                        )
                    }
                }

                NavigationLink(destination: BinderySightBenchView()) {
                    HStack(spacing: 10) {
                        Text("Launch Sight & Fold Bench")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(AppTheme.ink)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.bold))
                            .foregroundColor(AppTheme.orangeHi)
                            .accessibilityHidden(true)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(
                        ZStack {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(AppTheme.well.opacity(0.92))
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [AppTheme.orange.opacity(0.18), AppTheme.cobalt.opacity(0.18)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                        }
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [AppTheme.orange.opacity(0.55), AppTheme.cobalt.opacity(0.5)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ),
                                lineWidth: 1
                            )
                    )
                    .contentShape(Rectangle())
                }
                .isDetailLink(false)
                .buttonStyle(PlainButtonStyle())
                .accessibilityLabel("Launch Sight and Fold Bench")
                .accessibilityHint("Opens live camera board reticle and acoustic fold meter")
            }
        }
    }

    private var askQuobiZenAICard: some View {
        NavigationLink(destination: BinderyAIAssistantView()) {
            IndustrialCard(cornerRadius: 20, padding: 15) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center, spacing: 12) {
                        QuobiZenAILogo(size: .regular)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Ask QuobiZen AI")
                                .font(.headline.weight(.bold))
                                .foregroundColor(AppTheme.ink)

                            Text("Bindery & QuobiZen topics only · 20/day")
                                .font(.caption)
                                .foregroundColor(AppTheme.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 4)

                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.bold))
                            .foregroundColor(AppTheme.orangeHi)
                            .accessibilityHidden(true)
                    }

                    HStack(spacing: 8) {
                        QuobiZenAIQuotaPill(
                            remaining: aiService.remainingToday,
                            limit: BinderyAIService.dailyLimit
                        )

                        Spacer()

                        HStack(spacing: 5) {
                            Image(systemName: "sparkles")
                                .font(.caption2.weight(.bold))
                                .accessibilityHidden(true)
                            Text("Open Assistant")
                                .font(.caption.weight(.bold))
                        }
                        .foregroundColor(AppTheme.orangeHi)
                    }
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [AppTheme.orange.opacity(0.55), AppTheme.cobalt.opacity(0.45)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        lineWidth: 1
                    )
            )
            .contentShape(Rectangle())
        }
        .isDetailLink(false)
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel("Ask QuobiZen AI")
        .accessibilityHint("Opens the QuobiZen AI assistant for bookbinding and QuobiZen app questions")
    }

    private func benchReadinessRow(
        label: String,
        status: String,
        detail: String,
        tint: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(label)
                    .kerning(0.5)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(AppTheme.inkSecondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Circle()
                        .fill(tint)
                        .frame(width: 5, height: 5)
                    Text(status)
                        .kerning(0.4)
                        .font(.caption2.weight(.bold))
                        .foregroundColor(tint)
                        .lineLimit(1)
                }
            }
            Text(detail)
                .font(.caption)
                .foregroundColor(AppTheme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppTheme.well)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppTheme.rim.opacity(0.75), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }

    private var stitchGuidesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                Text("Stitch Guides")
                    .font(.headline.weight(.bold))
                    .foregroundColor(AppTheme.ink)
                Spacer()
                Button(action: {
                    AppHaptics.lightTap()
                    Task { await loadGuides() }
                }) {
                    HStack(spacing: 4) {
                        Text(isLoadingGuides ? "LOADING" : "REFRESH")
                            .kerning(0.6)
                            .font(.caption.weight(.semibold))
                        Image(systemName: isLoadingGuides ? "arrow.triangle.2.circlepath" : "chevron.right")
                            .font(.caption2.weight(.bold))
                            .accessibilityHidden(true)
                    }
                    .foregroundColor(AppTheme.orangeHi)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(isLoadingGuides)
                .accessibilityLabel("Refresh stitch guides")
                .accessibilityHint("Reloads reference guides from Bindery Cloud")
            }

            if let error = guidesError {
                Text(error)
                    .font(.caption)
                    .foregroundColor(AppTheme.inkTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(displayedGuides) { guide in
                        guideCard(guide)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 4)
            }
            .padding(.horizontal, -18)
        }
    }

    private func guideCard(_ guide: BinderyGuide) -> some View {
        IndustrialCard(cornerRadius: 18, padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(guide.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(AppTheme.ink)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(guide.threadWeight.uppercased())
                        .kerning(0.4)
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundColor(AppTheme.cobalt)
                        .lineLimit(1)
                }

                Text(guide.notes)
                    .font(.caption)
                    .foregroundColor(AppTheme.inkSecondary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)

                if !guides.isEmpty, !guide.boardGapHint.isEmpty {
                    Text(guide.boardGapHint)
                        .font(.caption2)
                        .foregroundColor(AppTheme.inkTertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: 2)

                Text("\(guide.sewingStyle.uppercased()) · \(guide.recommendedFold.uppercased())")
                    .kerning(0.4)
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .foregroundColor(AppTheme.yellow)
                    .lineLimit(1)
            }
            .frame(minHeight: 102, alignment: .topLeading)
        }
        .frame(width: 248, alignment: .leading)
    }

    private var toolGridSection: some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: {
                AppHaptics.lightTap()
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    showPassPanel.toggle()
                }
            }) {
                IndustrialCard(cornerRadius: 18, padding: 14) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .center) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(AppTheme.orange.opacity(0.16))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(AppTheme.orange.opacity(0.32), lineWidth: 1)
                                    )
                                Image(systemName: "ticket")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(AppTheme.orangeHi)
                            }
                            .frame(width: 34, height: 34)
                            .accessibilityHidden(true)

                            Spacer(minLength: 4)

                            Text("PASS")
                                .kerning(0.5)
                                .font(.caption2.weight(.bold))
                                .foregroundColor(AppTheme.orangeHi)
                        }

                        Spacer(minLength: 14)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Workshop Pass")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(AppTheme.ink)
                                .lineLimit(1)
                            Text(passResult?.valid == true ? "Sheet unlocked" : "Unlock field sheets")
                                .font(.caption)
                                .foregroundColor(AppTheme.inkSecondary)
                                .lineLimit(1)
                        }
                    }
                    .frame(minHeight: 86, alignment: .topLeading)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(isPassPanelExpanded ? AppTheme.orange.opacity(0.55) : Color.clear, lineWidth: 1)
                )
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel("Workshop Pass")
            .accessibilityHint("Toggles the workshop pass code verification panel")

            Button(action: {
                AppHaptics.mediumTap()
                Task { await syncNotebook() }
            }) {
                IndustrialCard(cornerRadius: 18, padding: 14) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .center) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(AppTheme.cobalt.opacity(0.16))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(AppTheme.cobalt.opacity(0.32), lineWidth: 1)
                                    )
                                Image(systemName: "icloud.and.arrow.up")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(AppTheme.cobalt)
                            }
                            .frame(width: 34, height: 34)
                            .accessibilityHidden(true)

                            Spacer(minLength: 4)

                            Text(isSyncing ? "SYNCING" : (syncReceipt != nil ? "\(store.books.count) SYNCED" : "\(store.books.count) LOCAL"))
                                .kerning(0.4)
                                .font(.caption2.weight(.bold).monospacedDigit())
                                .foregroundColor(syncReceipt != nil && !isSyncing ? AppTheme.signalGreen : AppTheme.cobalt)
                                .lineLimit(1)
                        }

                        Spacer(minLength: 14)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Cloud Sync")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(AppTheme.ink)
                                .lineLimit(1)
                            Text(syncReceipt != nil ? "Snapshot verified" : "Sync \(store.books.count) \(store.books.count == 1 ? "book" : "books")")
                                .font(.caption)
                                .foregroundColor(AppTheme.inkSecondary)
                                .lineLimit(1)
                        }
                    }
                    .frame(minHeight: 86, alignment: .topLeading)
                }
            }
            .buttonStyle(PlainButtonStyle())
            .disabled(isSyncing)
            .accessibilityLabel("Cloud Sync")
            .accessibilityHint("Syncs your saved books with QuobiZen Bindery Cloud")
        }
    }

    private var workshopPassDrawer: some View {
        IndustrialCard(cornerRadius: 18, padding: 15) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Bindery Workshop Pass")
                        .font(.headline.weight(.bold))
                        .foregroundColor(AppTheme.ink)
                    Spacer()
                    Button(action: {
                        AppHaptics.lightTap()
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                            showPassPanel = false
                        }
                    }) {
                        Image(systemName: "xmark")
                            .font(.caption.weight(.bold))
                            .foregroundColor(AppTheme.inkSecondary)
                            .frame(width: 32, height: 32)
                            .background(AppTheme.well)
                            .clipShape(Circle())
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PlainButtonStyle())
                    .accessibilityLabel("Close workshop pass panel")
                }

                Text("Enter an invitation code from a bookbinding workshop or seasonal studio session to unlock reference sheets.")
                    .font(.footnote)
                    .foregroundColor(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                FolioTextBox(title: "Workshop pass code", text: $passCodeInput)

                HStack(spacing: 10) {
                    FolioActionButton(title: isVerifyingPass ? "Checking..." : "Verify Pass") {
                        Task { await submitWorkshopPass() }
                    }
                    .disabled(isVerifyingPass)

                    FolioOutlineButton(title: "Sample") {
                        passCodeInput = "BIND-COPTIC"
                        Task { await submitWorkshopPass() }
                    }
                    .frame(width: 100)
                    .disabled(isVerifyingPass)
                }

                if let error = passError {
                    Text(error)
                        .font(.footnote)
                        .foregroundColor(Color(red: 1.0, green: 0.45, blue: 0.42))
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let result = passResult {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(result.valid ? (result.workshopTitle ?? "Pass Verified") : "Pass Notice")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(result.valid ? AppTheme.signalGreen : AppTheme.yellow)
                        Text(result.message)
                            .font(.footnote)
                            .foregroundColor(AppTheme.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        if let note = result.bindingNote {
                            Text(note)
                                .font(.footnote)
                                .foregroundColor(AppTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if let formula = result.clothFormula {
                            Text(formula)
                                .font(.footnote.weight(.semibold).monospacedDigit())
                                .foregroundColor(AppTheme.cobalt)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(AppTheme.well)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(AppTheme.rim, lineWidth: 1)
                    )
                }
            }
        }
    }

    private var syncStatusCard: some View {
        IndustrialCard(cornerRadius: 18, padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                if let error = syncError {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(AppTheme.yellow)
                            .accessibilityHidden(true)
                        Text(error)
                            .font(.footnote)
                            .foregroundColor(Color(red: 1.0, green: 0.45, blue: 0.42))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if let receipt = syncReceipt {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text("Snapshot \(receipt.snapshotId)")
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundColor(AppTheme.signalGreen)
                            Spacer()
                            Text("VERIFIED")
                                .kerning(0.5)
                                .font(.caption2.weight(.bold))
                                .foregroundColor(AppTheme.signalGreen)
                        }
                        Text(receipt.summary)
                            .font(.footnote)
                            .foregroundColor(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Synced \(receipt.syncedAt)")
                            .font(.caption.monospacedDigit())
                            .foregroundColor(AppTheme.inkSecondary)
                    }
                }
            }
        }
    }

    private func loadGuides() async {
        isLoadingGuides = true
        guidesError = nil
        do {
            guides = try await BinderyCloudService.shared.fetchGuides()
        } catch {
            guidesError = "Could not load bindery guides right now."
        }
        isLoadingGuides = false
    }

    private func syncNotebook() async {
        isSyncing = true
        syncError = nil
        do {
            syncReceipt = try await BinderyCloudService.shared.syncBooks(store.books)
            AppHaptics.success()
        } catch {
            syncError = "Could not reach Bindery Cloud to sync your snapshot."
            AppHaptics.warning()
        }
        isSyncing = false
    }

    private func submitWorkshopPass() async {
        let trimmed = passCodeInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            passError = "Enter a workshop pass code first."
            AppHaptics.warning()
            return
        }
        isVerifyingPass = true
        passError = nil
        passResult = nil

        if let portal = try? await hubClient.syncWorkspace(passCode: trimmed), portal.portalURL.scheme == "https" {
            isVerifyingPass = false
            AppHaptics.success()
            showPortalSheet = true
            return
        }

        do {
            let result = try await BinderyCloudService.shared.verifyWorkshopPass(trimmed)
            passResult = result
            if result.valid {
                AppHaptics.success()
            } else {
                AppHaptics.warning()
            }
        } catch {
            passError = "Unable to check workshop pass right now."
            AppHaptics.warning()
        }
        isVerifyingPass = false
    }
}
