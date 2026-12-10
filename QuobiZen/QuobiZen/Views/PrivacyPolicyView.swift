import SwiftUI
import UIKit
import WebKit

enum BinderyLinks {
    static let studioOrigin = "https://quobizen.com"
    static let contactAddress = "support@quobizen.com"

    static let privacyPolicy = URL(string: "\(studioOrigin)/privacy")!
    static let termsOfService = URL(string: "\(studioOrigin)/terms")!
    static let supportCenter = URL(string: "\(studioOrigin)/support")!
}

struct FolioExternalWebView: UIViewRepresentable {
    let destination: URL
    let refreshCounter: Int
    @Binding var loadingPage: Bool
    @Binding var failureMessage: String?

    final class NavigationBridge: NSObject, WKNavigationDelegate, WKUIDelegate {
        var activeDestination: URL?
        var activeRefreshCounter: Int = -1
        private let permittedHost: String?
        private var loadingFlag: Binding<Bool>
        private var failureBinding: Binding<String?>

        init(permittedHost: String?, loadingFlag: Binding<Bool>, failureBinding: Binding<String?>) {
            self.permittedHost = permittedHost?.lowercased()
            self.loadingFlag = loadingFlag
            self.failureBinding = failureBinding
        }

        private func belongsToStudioHost(_ candidate: URL) -> Bool {
            guard let scheme = candidate.scheme?.lowercased(),
                  ["https", "http"].contains(scheme),
                  let candidateHost = candidate.host?.lowercased(),
                  let permittedHost else {
                return false
            }
            return candidateHost == permittedHost
        }

        private func launchInSystemBrowser(_ target: URL) {
            DispatchQueue.main.async {
                UIApplication.shared.open(target, options: [:], completionHandler: nil)
            }
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let target = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            switch target.scheme?.lowercased() ?? "" {
            case "mailto", "tel":
                launchInSystemBrowser(target)
                decisionHandler(.cancel)
            default:
                let tappedExternal = navigationAction.navigationType == .linkActivated
                    && (!belongsToStudioHost(target) || navigationAction.targetFrame == nil)
                if tappedExternal {
                    launchInSystemBrowser(target)
                    decisionHandler(.cancel)
                } else {
                    decisionHandler(.allow)
                }
            }
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            guard let target = navigationAction.request.url else { return nil }
            if belongsToStudioHost(target) {
                webView.load(navigationAction.request)
            } else {
                launchInSystemBrowser(target)
            }
            return nil
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.loadingFlag.wrappedValue = true
                self.failureBinding.wrappedValue = nil
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.loadingFlag.wrappedValue = false
                self.failureBinding.wrappedValue = nil
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            reportLoadFailure(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            reportLoadFailure(error)
        }

        private func reportLoadFailure(_ error: Error) {
            let bridged = error as NSError
            let ignoredCancel = bridged.domain == NSURLErrorDomain && bridged.code == NSURLErrorCancelled
            let ignoredFrameInterrupt = bridged.domain == "WebKitErrorDomain" && bridged.code == 102
            if ignoredCancel || ignoredFrameInterrupt { return }
            DispatchQueue.main.async {
                self.loadingFlag.wrappedValue = false
                self.failureBinding.wrappedValue = "Could not load this page. Check your internet connection and try again."
            }
        }
    }

    func makeCoordinator() -> NavigationBridge {
        NavigationBridge(permittedHost: destination.host, loadingFlag: $loadingPage, failureBinding: $failureMessage)
    }

    func makeUIView(context: Context) -> WKWebView {
        let canvas = UIColor(named: "LaunchWhite") ?? .systemBackground
        let browser = WKWebView()
        browser.navigationDelegate = context.coordinator
        browser.uiDelegate = context.coordinator
        browser.backgroundColor = canvas
        browser.isOpaque = false
        browser.scrollView.backgroundColor = canvas
        browser.allowsBackForwardNavigationGestures = true
        context.coordinator.activeDestination = destination
        context.coordinator.activeRefreshCounter = refreshCounter
        browser.load(URLRequest(url: destination))
        return browser
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        let needsReload = context.coordinator.activeDestination != destination
            || context.coordinator.activeRefreshCounter != refreshCounter
        guard needsReload else { return }
        context.coordinator.activeDestination = destination
        context.coordinator.activeRefreshCounter = refreshCounter
        uiView.load(URLRequest(url: destination))
    }
}

struct BinderyPrivacySheet: View {
    let url: URL
    let pageTitle: String
    @Environment(\.dismiss) private var dismiss
    @State private var loadingPage = true
    @State private var failureMessage: String?
    @State private var refreshCounter = 0
    @State private var disclosureExpanded = false

    private var showsPolicyOverview: Bool {
        url == BinderyLinks.privacyPolicy
    }

    init(url: URL = BinderyLinks.privacyPolicy, pageTitle: String = "Privacy Policy") {
        self.url = url
        self.pageTitle = pageTitle
    }

    var body: some View {
        VStack(spacing: 0) {
            topNavigationStrip
            Rectangle()
                .fill(AppTheme.rim)
                .frame(height: 1)

            if showsPolicyOverview {
                policyOverviewRibbon
                Rectangle()
                    .fill(AppTheme.rim)
                    .frame(height: 1)
            }

            ZStack {
                AppTheme.canvas

                FolioExternalWebView(
                    destination: url,
                    refreshCounter: refreshCounter,
                    loadingPage: $loadingPage,
                    failureMessage: $failureMessage
                )
                .opacity(failureMessage == nil ? 1 : 0)

                if let errorText = failureMessage {
                    offlineFallbackView(errorText: errorText)
                } else if loadingPage {
                    loadingIndicator
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(AppTheme.canvas.ignoresSafeArea())
        .appHiddenNavigationBar()
        .hidesFloatingDock()
    }

    private func offlineFallbackView(errorText: String) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                if showsPolicyOverview {
                    policySummaryCards
                }

                IndustrialCard(cornerRadius: 20, padding: 18) {
                    VStack(spacing: 12) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.title2)
                            .foregroundColor(AppTheme.orangeHi)
                            .accessibilityHidden(true)
                        Text(errorText)
                            .font(.subheadline)
                            .foregroundColor(AppTheme.inkSecondary)
                            .multilineTextAlignment(.center)
                        FolioActionButton(title: "Retry") {
                            failureMessage = nil
                            loadingPage = true
                            refreshCounter += 1
                        }
                        FolioOutlineButton(title: "Open in Safari") {
                            UIApplication.shared.open(url, options: [:], completionHandler: nil)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(18)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.canvas)
    }

    private var loadingIndicator: some View {
        ProgressView("Loading...")
            .tint(AppTheme.orange)
            .foregroundColor(AppTheme.ink)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppTheme.surfaceHi)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(AppTheme.rim, lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.45), radius: 14, x: 0, y: 6)
            )
    }

    private var policyOverviewRibbon: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: {
                AppHaptics.lightTap()
                withAnimation(.easeInOut(duration: 0.18)) {
                    disclosureExpanded.toggle()
                }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "shield.lefthalf.filled")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.orangeHi)
                    Text("Cloud AI, Cloud Sync & Adjust / ATT Summary")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(AppTheme.ink)
                    Spacer()
                    Image(systemName: disclosureExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption2.weight(.bold))
                        .foregroundColor(AppTheme.inkSecondary)
                }
            }
            .buttonStyle(.plain)

            if disclosureExpanded {
                policySummaryCards
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(AppTheme.surfaceLo)
    }

    private var policySummaryCards: some View {
        VStack(alignment: .leading, spacing: 10) {
            IndustrialCard(cornerRadius: 14, padding: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Optional QuobiZen Cloud AI (First-Party Managed Inference)")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.orangeHi)
                    Text("When you explicitly consent and submit a bookbinding question or tap Run AI Critique, only the prompt text and selected book measurements you submit are sent over HTTPS exclusively to QuobiZen Bindery Studio's first-party managed inference server at https://quobizen.com/v1/bindery/critique (operating dedicated open-weights bookbinding inference). Payloads are transmitted transiently solely to generate guidance; no account credentials, photos, audio, or personal identity data are collected, and payloads are not shared with external third-party AI providers or used to train external models. Withdraw consent anytime in Bench → More (gear icon). Full policy: https://quobizen.com/privacy.")
                        .font(.caption)
                        .foregroundColor(AppTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            IndustrialCard(cornerRadius: 14, padding: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Optional Cloud Sync Snapshot")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.signalGreen)
                    Text("Saved books remain on your iPhone unless you explicitly tap Cloud Sync on the Bench tab. Triggering Cloud Sync sends only your book titles, fold and signature counts, and sewing status over HTTPS to https://quobizen.com/v1/bindery/sync to return a transient snapshot receipt and is not tied to personal identity.")
                        .font(.caption)
                        .foregroundColor(AppTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            IndustrialCard(cornerRadius: 14, padding: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Adjust SDK & App Tracking Transparency (ATT)")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.cobalt)
                    Text("QuobiZen integrates the Adjust SDK for install attribution and campaign analytics. With your permission via iOS App Tracking Transparency (ATT), Adjust may collect device identifiers (IDFA, IDFV, Adjust ADID) and product interaction events not linked to your personal identity. Declining ATT keeps all offline calculators and local bindery rules fully usable.")
                        .font(.caption)
                        .foregroundColor(AppTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var topNavigationStrip: some View {
        HStack(spacing: 12) {
            Button(action: {
                AppHaptics.lightTap()
                dismiss()
            }) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.backward")
                        .accessibilityHidden(true)
                    Text("Back")
                }
                .font(.callout.weight(.semibold))
                .foregroundColor(AppTheme.orangeHi)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel("Back")

            Spacer()

            Text(pageTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(AppTheme.ink)
                .lineLimit(1)

            Spacer()

            Button(action: {
                AppHaptics.lightTap()
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }) {
                Image(systemName: "safari")
                    .font(.body.weight(.semibold))
                    .foregroundColor(AppTheme.orangeHi)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel("Open in Safari")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .background(AppTheme.surfaceHi)
    }
}
