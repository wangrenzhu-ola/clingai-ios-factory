import SwiftUI
import UIKit
import WebKit

private struct RoomScale6195WebStage: UIViewRepresentable {
    @ObservedObject var client: RoomScale6195HubClient

    final class StageTracker {
        var loadedDestination: URL?
    }

    func makeCoordinator() -> StageTracker {
        StageTracker()
    }

    func makeUIView(context: Context) -> WKWebView {
        let browser = buildPortalWebView()
        synchronizeBinding(for: browser, tracker: context.coordinator)
        return browser
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        synchronizeBinding(for: uiView, tracker: context.coordinator)
    }

    private func buildPortalWebView() -> WKWebView {
        let prefs = WKWebViewConfiguration()
        prefs.allowsInlineMediaPlayback = true
        prefs.mediaTypesRequiringUserActionForPlayback = []
        prefs.websiteDataStore = .default()
        let browser = WKWebView(frame: .zero, configuration: prefs)
        browser.backgroundColor = .black
        browser.isOpaque = false
        browser.scrollView.backgroundColor = .black
        browser.scrollView.contentInsetAdjustmentBehavior = .never
        browser.allowsBackForwardNavigationGestures = true
        return browser
    }

    private func synchronizeBinding(for browser: WKWebView, tracker: StageTracker) {
        guard let desired = client.activeDestinationURL else {
            tracker.loadedDestination = nil
            return
        }
        guard tracker.loadedDestination != desired else { return }
        if (try? client.bindPortalBrowser(browser)) != nil {
            tracker.loadedDestination = desired
        } else {
            tracker.loadedDestination = nil
        }
    }
}

private struct RoomScale6195OverlayCanvas: UIViewRepresentable {
    let browser: WKWebView

    func makeUIView(context: Context) -> WKWebView {
        browser
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

private struct RoomScale6195OverlayModalView: View {
    let browser: WKWebView
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button(action: onDismiss) {
                    Text("Close")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                }
                if browser.canGoBack {
                    Button { browser.goBack() } label: {
                        Image(systemName: "chevron.backward")
                            .foregroundColor(.primary)
                    }
                }
                Spacer()
                Button { browser.reload() } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundColor(.primary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            Divider()
            RoomScale6195OverlayCanvas(browser: browser)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

struct RoomScale6195PortalView: View {
    @Environment(\.scenePhase) private var currentPhase
    @ObservedObject var client: RoomScale6195HubClient
    var dismissHandler: (() -> Void)?

    private var overlaySheetBinding: Binding<Bool> {
        Binding(
            get: { client.overlayWebView != nil },
            set: { isOpen in
                if !isOpen {
                    client.dismissOverlayBrowser()
                }
            }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            if let dismissHandler {
                portalReturnHeader(action: dismissHandler)
            }
            RoomScale6195WebStage(client: client)
                .ignoresSafeArea(edges: .bottom)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .statusBar(hidden: false)
        .task {
            RoomScale6195TrackingConsentCoordinator.shared.evaluateTrackingPrompt(phase: currentPhase)
        }
        .onChange(of: currentPhase) { updatedPhase in
            RoomScale6195TrackingConsentCoordinator.shared.evaluateTrackingPrompt(phase: updatedPhase)
        }
        .sheet(isPresented: overlaySheetBinding) {
            if let activeOverlay = client.overlayWebView {
                RoomScale6195OverlayModalView(browser: activeOverlay) {
                    client.dismissOverlayBrowser()
                }
            }
        }
    }

    private func portalReturnHeader(action: @escaping () -> Void) -> some View {
        HStack {
            Button(action: action) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.backward")
                        .accessibilityHidden(true)
                    Text("Rooms")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.black)
    }
}
