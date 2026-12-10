import SwiftUI
import UIKit

struct AIConsentDisclosureSheet: View {
    let onAllow: () -> Void
    let onDecline: () -> Void

    var body: some View {
        ZStack {
            CarbonBackdrop()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        QuobiZenAILogo(size: .regular)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Cloud AI Data Disclosure")
                                .font(.title3.weight(.bold))
                                .foregroundColor(AppTheme.ink)
                            Text("Optional cloud AI processing for hand bookbinding")
                                .font(.caption)
                                .foregroundColor(AppTheme.inkSecondary)
                        }
                    }
                    .padding(.top, 8)

                    IndustrialCard(cornerRadius: 18, padding: 15) {
                        VStack(alignment: .leading, spacing: 12) {
                            disclosureRow(
                                symbol: "doc.text",
                                tint: AppTheme.orangeHi,
                                heading: "What data is sent",
                                detail: "Only your bookbinding prompt and the selected book spec measurements (sheet dimensions, folds, signature counts, paper caliper, overhang, cloth turn-in, and project notes) when you ask a question or run a critique."
                            )

                            Divider().overlay(AppTheme.rim)

                            disclosureRow(
                                symbol: "network",
                                tint: AppTheme.cobalt,
                                heading: "Where it is processed",
                                detail: "Sent over HTTPS exclusively to QuobiZen Bindery Studio's first-party managed inference server at https://quobizen.com/v1/bindery/critique (operating dedicated open-weights bookbinding inference). Only the prompt text and selected book measurements you submit are transmitted transiently to generate guidance; payloads are not shared with external third-party AI providers or used to train external models."
                            )

                            Divider().overlay(AppTheme.rim)

                            disclosureRow(
                                symbol: "hand.raised.fill",
                                tint: AppTheme.signalGreen,
                                heading: "What is never sent",
                                detail: "No account credentials, photos, camera frames, microphone audio recordings, or personal identity data are collected or transmitted."
                            )

                            Divider().overlay(AppTheme.rim)

                            disclosureRow(
                                symbol: "slider.horizontal.3",
                                tint: AppTheme.yellow,
                                heading: "Withdraw anytime",
                                detail: "You can turn off cloud AI data sharing at any time in Bench → More (gear icon). Declining keeps all offline calculators and local bindery rules fully working."
                            )
                        }
                    }

                    Button(action: {
                        AppHaptics.lightTap()
                        UIApplication.shared.open(BinderyLinks.privacyPolicy, options: [:], completionHandler: nil)
                    }) {
                        HStack(spacing: 8) {
                            Image(systemName: "safari")
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(AppTheme.cobalt)
                            Text("Read Privacy Policy (https://quobizen.com/privacy)")
                                .font(.footnote.weight(.semibold))
                                .foregroundColor(AppTheme.cobalt)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption.weight(.bold))
                                .foregroundColor(AppTheme.cobalt)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(AppTheme.well)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(AppTheme.rim, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)

                    VStack(spacing: 10) {
                        FolioActionButton(title: "Allow Cloud AI") {
                            onAllow()
                        }
                        .accessibilityIdentifier("ai-consent-allow")

                        FolioOutlineButton(title: "Stay Offline (Local Rules)") {
                            onDecline()
                        }
                        .accessibilityIdentifier("ai-consent-decline")
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func disclosureRow(
        symbol: String,
        tint: Color,
        heading: String,
        detail: String
    ) -> some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(tint)
                .frame(width: 28, height: 28)
                .background(AppTheme.well)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(AppTheme.rim, lineWidth: 1)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(heading)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(AppTheme.ink)
                Text(detail)
                    .font(.footnote)
                    .foregroundColor(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
