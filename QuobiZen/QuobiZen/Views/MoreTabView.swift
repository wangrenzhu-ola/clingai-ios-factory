import SwiftUI

struct BenchMoreScreen: View {
    @EnvironmentObject private var aiService: BinderyAIService
    @State private var showCloudAIDisclosureSheet = false

    var body: some View {
        FolioPageCanvas(title: "More", showsBack: true) {
            Text("Manage optional cloud AI data sharing, view the manual and legal policies, and inspect what this binding notebook calculates. Saved books stay on this iPhone unless you explicitly use Cloud Sync or Cloud AI.")
                .font(.subheadline)
                .foregroundColor(AppTheme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            sectionHeader("AI DATA SHARING & PRIVACY")
            IndustrialCard(cornerRadius: 18, padding: 15) {
                VStack(alignment: .leading, spacing: 10) {
                    Toggle(
                        isOn: Binding(
                            get: { aiService.hasValidAIConsent },
                            set: { enabled in
                                if enabled {
                                    showCloudAIDisclosureSheet = true
                                } else {
                                    aiService.revokeAIConsent()
                                }
                            }
                        )
                    ) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Cloud AI Data Sharing")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(AppTheme.ink)
                            Text(
                                aiService.hasValidAIConsent
                                    ? "Enabled · Only submitted prompts and book specs go to QuobiZen's first-party server at quobizen.com."
                                    : "Off · All bindery checks run locally with offline rules."
                            )
                            .font(.caption)
                            .foregroundColor(AppTheme.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .tint(AppTheme.orange)
                    .accessibilityIdentifier("settings-ai-sharing-toggle")

                    if aiService.hasValidAIConsent {
                        Button(action: {
                            AppHaptics.lightTap()
                            aiService.revokeAIConsent()
                        }) {
                            Text("Withdraw Cloud AI Consent")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(AppTheme.orangeHi)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button(action: {
                            AppHaptics.lightTap()
                            showCloudAIDisclosureSheet = true
                        }) {
                            Text("Review Cloud AI Disclosure")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(AppTheme.cobalt)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            sectionHeader("REFERENCE")
            VStack(spacing: 10) {
                BinderyLink(
                    title: "Manual",
                    subtitle: "Folds, spine, boards, and erasing the file",
                    symbol: "text.book.closed",
                    destination: BinderyManualScreen()
                )
            }

            sectionHeader("POLICIES & ABOUT")
            VStack(spacing: 10) {
                BinderyLink(
                    title: "Privacy Policy",
                    subtitle: "First-party Cloud AI, Cloud Sync, and Adjust / ATT attribution",
                    symbol: "hand.raised",
                    destination: BinderyPrivacySheet(url: BinderyLinks.privacyPolicy, pageTitle: "Privacy Policy")
                )
                BinderyLink(
                    title: "Terms of Service",
                    subtitle: "Opens the QuobiZen terms of use",
                    symbol: "doc.text",
                    destination: BinderyPrivacySheet(url: BinderyLinks.termsOfService, pageTitle: "Terms of Service")
                )
                BinderyLink(
                    title: "Support Center",
                    subtitle: "Help and contact at support@quobizen.com",
                    symbol: "questionmark.circle",
                    destination: BinderyPrivacySheet(url: BinderyLinks.supportCenter, pageTitle: "Support Center")
                )
                BinderyLink(
                    title: "About",
                    subtitle: "What QuobiZen does and does not do",
                    symbol: "info.circle",
                    destination: AboutView()
                )
            }
        }
        .onAppear {
            aiService.refreshAIConsentState()
        }
        .sheet(isPresented: $showCloudAIDisclosureSheet) {
            AIConsentDisclosureSheet(
                onAllow: {
                    aiService.grantAIConsent()
                    showCloudAIDisclosureSheet = false
                },
                onDecline: {
                    showCloudAIDisclosureSheet = false
                }
            )
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .kerning(0.7)
            .font(.caption.weight(.bold))
            .foregroundColor(AppTheme.inkTertiary)
            .padding(.top, 4)
    }
}
