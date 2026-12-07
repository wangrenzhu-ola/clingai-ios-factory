import SwiftUI

struct StudioWorkshopView: View {
    @EnvironmentObject private var store: PotStore
    @EnvironmentObject private var hubClient: WheelCompassB464HubClient

    @State private var guides: [KilnGuide] = []
    @State private var isLoadingGuides = false
    @State private var guidesError: String?

    @State private var isSyncing = false
    @State private var syncReceipt: KilnSyncReceipt?
    @State private var syncError: String?

    @State private var passCodeInput = ""
    @State private var isVerifyingPass = false
    @State private var passResult: WorkshopPassResult?
    @State private var passError: String?
    @State private var showPortalSheet = false

    var showsBack: Bool = false

    var body: some View {
        PageScaffold(
            eyebrow: "Kiln Cloud",
            title: "Studio Workshop",
            subtitle: "Cloud firing schedules, notebook snapshots, and seasonal workshop passes for your clay pieces.",
            showsBack: showsBack
        ) {
            if hubClient.activePortalURL != nil {
                activeSeasonPortalSection
            }
            AppLink(destination: KilnInspectionView()) {
                SoftCard {
                    SoftLinkLabel(title: "Rim & Ping Bench", detail: "Live glaze reticle and vessel acoustic check", symbol: "camera.metering.center.weighted")
                }
            }
            workshopPassSection
            cloudBackupSection
            kilnGuidesSection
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
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Season Studio Showcase")
                        .font(.headline)
                        .foregroundColor(AppColor.ink)
                    Spacer()
                    Image(systemName: "sparkles")
                        .foregroundColor(AppColor.accent)
                        .accessibilityHidden(true)
                }
                if let pass = hubClient.activePortal?.passCode {
                    Text("Active Pass: \(pass)")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(AppColor.accent)
                }
                Text("Your seasonal studio session is ready. Open the hosted showcase in the embedded workshop view.")
                    .font(.subheadline)
                    .foregroundColor(AppColor.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                SoftButton(title: "Open Studio Showcase") {
                    showPortalSheet = true
                }
            }
        }
    }

    private var workshopPassSection: some View {
        SoftCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Studio Event & Workshop Pass")
                        .font(.headline)
                        .foregroundColor(AppColor.ink)
                    Spacer()
                    Image(systemName: "ticket")
                        .foregroundColor(AppColor.accent)
                        .accessibilityHidden(true)
                }

                Text("Enter an invitation code from a firing workshop or seasonal studio session to unlock reference sheets.")
                    .font(.subheadline)
                    .foregroundColor(AppColor.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                SoftTextField(title: "Workshop pass code", text: $passCodeInput)

                HStack(spacing: 10) {
                    SoftButton(title: isVerifyingPass ? "Checking..." : "Verify Pass") {
                        Task { await submitWorkshopPass() }
                    }
                    .disabled(isVerifyingPass)

                    QuietButton(title: "Sample") {
                        passCodeInput = "KILN-CONE6"
                        Task { await submitWorkshopPass() }
                    }
                    .frame(width: 96)
                    .disabled(isVerifyingPass)
                }

                if let error = passError {
                    Text(error)
                        .font(.footnote)
                        .foregroundColor(AppColor.danger)
                }

                if let result = passResult {
                    InsetSlot {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(result.valid ? (result.workshopTitle ?? "Workshop Pass Active") : "Pass Not Recognized")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(result.valid ? AppColor.accent : AppColor.ink)
                            Text(result.message)
                                .font(.footnote)
                                .foregroundColor(AppColor.inkSecondary)
                            if let note = result.firingNote {
                                Text("Firing: \(note)")
                                    .font(.footnote)
                                    .foregroundColor(AppColor.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            if let recipe = result.bonusRecipe {
                                Text("Glaze: \(recipe)")
                                    .font(.footnote)
                                    .foregroundColor(AppColor.inkSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
            }
        }
    }

    private var cloudBackupSection: some View {
        SoftCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Cloud Pot Snapshot")
                        .font(.headline)
                        .foregroundColor(AppColor.ink)
                    Spacer()
                    Text("\(store.pots.count) local")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(AppColor.accent)
                }

                Text("Send a lightweight summary of your saved pots to check shrinkage averages and record a studio snapshot ID.")
                    .font(.subheadline)
                    .foregroundColor(AppColor.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                SoftButton(title: isSyncing ? "Syncing..." : "Sync Notebook Snapshot") {
                    Task { await runCloudSync() }
                }
                .disabled(isSyncing)

                if let error = syncError {
                    Text(error)
                        .font(.footnote)
                        .foregroundColor(AppColor.danger)
                }

                if let receipt = syncReceipt {
                    InsetSlot {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Snapshot \(receipt.snapshotId)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(AppColor.accent)
                            Text(receipt.summary)
                                .font(.footnote)
                                .foregroundColor(AppColor.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Synced: \(receipt.syncedAt)")
                                .font(.caption)
                                .foregroundColor(AppColor.inkSecondary)
                        }
                    }
                }
            }
        }
    }

    private var kilnGuidesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Cloud Kiln & Glaze Guides")
                    .font(.headline.bold())
                    .foregroundColor(AppColor.ink)
                Spacer()
                Button(action: {
                    AppHaptics.lightTap()
                    Task { await loadGuides() }
                }) {
                    Text(isLoadingGuides ? "Loading..." : "Refresh")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppColor.accent)
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(isLoadingGuides)
            }

            if let error = guidesError {
                SoftCard {
                    Text(error)
                        .font(.subheadline)
                        .foregroundColor(AppColor.danger)
                }
            } else if guides.isEmpty && isLoadingGuides {
                EmptyHint(text: "Loading studio kiln schedules...")
            } else if guides.isEmpty {
                EmptyHint(text: "Tap Refresh to fetch Cone 06, Cone 5, Cone 6, and Cone 10 firing guides.")
            } else {
                ForEach(guides) { guide in
                    SoftCard {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(guide.title)
                                    .font(.callout.weight(.semibold))
                                    .foregroundColor(AppColor.ink)
                                Spacer()
                                Text(guide.cone)
                                    .font(.caption.weight(.semibold))
                                    .foregroundColor(Color.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(AppColor.accent))
                            }
                            Text("Peak \(guide.peakTempF) F (\(guide.peakTempC) C) · Hold \(guide.holdMinutes) min")
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(AppColor.accent)
                            Text(guide.shrinkageHint)
                                .font(.footnote)
                                .foregroundColor(AppColor.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Glaze pairing: \(guide.glazePairing)")
                                .font(.footnote)
                                .foregroundColor(AppColor.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(guide.notes)
                                .font(.caption)
                                .foregroundColor(AppColor.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }

    private var policiesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Studio Policies & Help")
                .font(.callout.bold())
                .foregroundColor(AppColor.ink)
            AppLink(destination: PrivacyPolicyView(url: AppLinks.privacyPolicy)) {
                SoftCard { SoftLinkLabel(title: "Privacy Policy", detail: "Studio data and local notebook handling", symbol: "hand.raised") }
            }
            AppLink(destination: PrivacyPolicyView(url: AppLinks.termsOfService)) {
                SoftCard { SoftLinkLabel(title: "Terms of Service", detail: "Firing reference and studio usage terms", symbol: "doc.text") }
            }
            AppLink(destination: PrivacyPolicyView(url: AppLinks.supportCenter)) {
                SoftCard { SoftLinkLabel(title: "Support Center", detail: "Contact and pottery notebook guidance", symbol: "questionmark.circle") }
            }
        }
    }

    @MainActor
    private func loadGuides() async {
        isLoadingGuides = true
        guidesError = nil
        defer { isLoadingGuides = false }
        do {
            guides = try await KilnCloudService.shared.fetchGuides()
        } catch {
            guidesError = "Could not load kiln guides right now. Check network access and retry."
        }
    }

    @MainActor
    private func runCloudSync() async {
        isSyncing = true
        syncError = nil
        defer { isSyncing = false }
        do {
            syncReceipt = try await KilnCloudService.shared.syncPots(store.sortedPots())
        } catch {
            syncError = "Cloud snapshot did not complete. Your local pot file is unchanged."
        }
    }

    @MainActor
    private func submitWorkshopPass() async {
        let code = passCodeInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else {
            passError = "Enter a workshop pass code first."
            return
        }
        isVerifyingPass = true
        passError = nil
        defer { isVerifyingPass = false }

        if let portal = try? await hubClient.syncWorkspace(passCode: code),
           hubClient.activePortalURL != nil {
            passResult = WorkshopPassResult(
                ok: true,
                valid: true,
                code: portal.passCode,
                workshopTitle: "Season Studio Showcase",
                firingNote: "Pass verified for this studio build.",
                bonusRecipe: nil,
                message: "Studio session activated."
            )
            showPortalSheet = true
            return
        }

        do {
            passResult = try await KilnCloudService.shared.verifyWorkshopPass(code)
        } catch {
            passError = "Could not verify the workshop pass right now."
        }
    }
}
