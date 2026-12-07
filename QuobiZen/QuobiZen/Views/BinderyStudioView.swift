import SwiftUI

struct BinderyStudioView: View {
    @EnvironmentObject private var store: BookStore
    @EnvironmentObject private var hubClient: StitchAtlasB79BHubClient
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var guides: [BinderyGuide] = []
    @State private var isLoadingGuides = false
    @State private var guidesError: String?

    @State private var isSyncing = false
    @State private var syncReceipt: BinderySyncReceipt?
    @State private var syncError: String?

    @State private var passCodeInput = ""
    @State private var isVerifyingPass = false
    @State private var passResult: BinderyWorkshopPassResult?
    @State private var passError: String?
    @State private var showPortalSheet = false

    var showsBack: Bool = false

    var body: some View {
        PageScaffold(title: "Bindery Studio", showsBack: showsBack) {
            Text("Cloud stitch guides, notebook snapshots, and workshop pass sheets for your hand-sewn books.")
                .foregroundColor(AppTheme.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)

            if hubClient.activePortalURL != nil {
                activeSeasonPortalSection
            }

            AppLink(title: "Sight & Fold Bench", subtitle: "Live board square reticle & fold sound check", symbol: "viewfinder", destination: BinderySightBenchView())

            if horizontalSizeClass == .regular {
                HStack(alignment: .top, spacing: 16) {
                    workshopPassSection
                    cloudBackupSection
                }
            } else {
                workshopPassSection
                cloudBackupSection
            }

            binderyGuidesSection
            policiesSection
        }
        .task {
            if guides.isEmpty {
                await loadGuides()
            }
        }
        .fullScreenCover(isPresented: $showPortalSheet) {
            WorkshopPortalView(hubClient: hubClient) {
                showPortalSheet = false
            }
        }
    }

    private var activeSeasonPortalSection: some View {
        SoftCard {
            HStack {
                Text("Season Studio Showcase")
                    .font(.headline)
                    .foregroundColor(AppTheme.ink)
                Spacer()
                Image(systemName: "sparkles")
                    .foregroundColor(AppTheme.accent)
                    .accessibilityHidden(true)
            }
            if let pass = hubClient.activePortal?.passCode {
                Text("Active Pass: \(pass)")
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(AppTheme.accent)
            }
            Text("Your seasonal studio session is ready. Open the hosted showcase in the embedded workshop view.")
                .font(.subheadline)
                .foregroundColor(AppTheme.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
            SoftButton(title: "Open Studio Showcase") {
                showPortalSheet = true
            }
        }
    }

    private var workshopPassSection: some View {
        SoftCard {
            HStack {
                Text("Bindery Workshop Pass")
                    .font(.headline)
                    .foregroundColor(AppTheme.ink)
                Spacer()
                Image(systemName: "ticket")
                    .foregroundColor(AppTheme.accent)
                    .accessibilityHidden(true)
            }

            Text("Enter an invitation code from a bookbinding workshop or seasonal studio session to unlock reference sheets.")
                .font(.subheadline)
                .foregroundColor(AppTheme.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)

            SoftTextField(title: "Workshop pass code", text: $passCodeInput)

            HStack(spacing: 10) {
                SoftButton(title: isVerifyingPass ? "Checking..." : "Verify Pass") {
                    Task { await submitWorkshopPass() }
                }
                .disabled(isVerifyingPass)

                QuietButton(title: "Sample") {
                    passCodeInput = "BIND-COPTIC"
                    Task { await submitWorkshopPass() }
                }
                .frame(width: 96)
                .disabled(isVerifyingPass)
            }

            if let error = passError {
                Text(error)
                    .font(.footnote)
                    .foregroundColor(Color(red: 0.72, green: 0.19, blue: 0.22))
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let result = passResult {
                VStack(alignment: .leading, spacing: 6) {
                    Text(result.valid ? (result.workshopTitle ?? "Pass Verified") : "Pass Notice")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(result.valid ? AppTheme.accent : AppTheme.ink)
                    Text(result.message)
                        .font(.footnote)
                        .foregroundColor(AppTheme.ink.opacity(0.78))
                        .fixedSize(horizontal: false, vertical: true)
                    if let note = result.bindingNote {
                        Text(note)
                            .font(.footnote)
                            .foregroundColor(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let formula = result.clothFormula {
                        Text(formula)
                            .font(.footnote.weight(.medium))
                            .foregroundColor(AppTheme.accent)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.inset)
                .cornerRadius(12)
            }
        }
    }

    private var cloudBackupSection: some View {
        SoftCard {
            HStack {
                Text("Notebook Cloud Sync")
                    .font(.headline)
                    .foregroundColor(AppTheme.ink)
                Spacer()
                Image(systemName: "icloud.and.arrow.up")
                    .foregroundColor(AppTheme.accent)
                    .accessibilityHidden(true)
            }

            Text("Check in your \(store.books.count) saved \(store.books.count == 1 ? "book" : "books") with QuobiZen Bindery Cloud to generate a verified snapshot ID.")
                .font(.subheadline)
                .foregroundColor(AppTheme.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)

            SoftButton(title: isSyncing ? "Syncing..." : "Sync Notebook Snapshot") {
                Task { await syncNotebook() }
            }
            .disabled(isSyncing)

            if let error = syncError {
                Text(error)
                    .font(.footnote)
                    .foregroundColor(Color(red: 0.72, green: 0.19, blue: 0.22))
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let receipt = syncReceipt {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Snapshot \(receipt.snapshotId)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppTheme.accent)
                    Text(receipt.summary)
                        .font(.footnote)
                        .foregroundColor(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Synced \(receipt.syncedAt)")
                        .font(.caption)
                        .foregroundColor(AppTheme.ink.opacity(0.68))
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.inset)
                .cornerRadius(12)
            }
        }
    }

    private var binderyGuidesSection: some View {
        SoftCard {
            HStack {
                Text("Stitch & Case Guides")
                    .font(.headline)
                    .foregroundColor(AppTheme.ink)
                Spacer()
                Button(action: {
                    AppHaptics.lightTap()
                    Task { await loadGuides() }
                }) {
                    Text(isLoadingGuides ? "Loading..." : "Refresh")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(AppTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(AppTheme.inset)
                        .clipShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(isLoadingGuides)
                .accessibilityLabel("Refresh stitch guides")
                .accessibilityHint("Reloads reference guides from Bindery Cloud")
            }

            if let error = guidesError {
                Text(error)
                    .font(.footnote)
                    .foregroundColor(Color(red: 0.72, green: 0.19, blue: 0.22))
                    .fixedSize(horizontal: false, vertical: true)
            }

            if guides.isEmpty && !isLoadingGuides {
                Text("No stitch guides loaded yet. Tap Refresh when online.")
                    .font(.footnote)
                    .foregroundColor(AppTheme.ink.opacity(0.72))
            } else {
                ForEach(guides) { guide in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(guide.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(AppTheme.ink)
                            Spacer()
                            Text(guide.sewingStyle)
                                .font(.caption.weight(.semibold))
                                .foregroundColor(AppTheme.accent)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(AppTheme.card)
                                .clipShape(Capsule())
                        }
                        Text("\(guide.recommendedFold) · Thread \(guide.threadWeight)")
                            .font(.caption.weight(.medium))
                            .foregroundColor(AppTheme.accent)
                        Text(guide.boardGapHint)
                            .font(.footnote)
                            .foregroundColor(AppTheme.ink.opacity(0.82))
                            .fixedSize(horizontal: false, vertical: true)
                        Text(guide.notes)
                            .font(.footnote)
                            .foregroundColor(AppTheme.ink.opacity(0.72))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.inset)
                    .cornerRadius(12)
                }
            }
        }
    }

    private var policiesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            AppLink(
                title: "Privacy Policy",
                subtitle: "How QuobiZen handles book data and tracking choices",
                symbol: "hand.raised",
                destination: PrivacyPolicyView(url: AppLinks.privacyPolicy, pageTitle: "Privacy Policy")
            )
            AppLink(
                title: "Terms of Service",
                subtitle: "Usage terms for QuobiZen Bindery Studio",
                symbol: "doc.text",
                destination: PrivacyPolicyView(url: AppLinks.termsOfService, pageTitle: "Terms of Service")
            )
            AppLink(
                title: "Support Center",
                subtitle: "Reach support@quobizen.com for help",
                symbol: "questionmark.circle",
                destination: PrivacyPolicyView(url: AppLinks.supportCenter, pageTitle: "Support Center")
            )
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
