import SwiftUI
import UIKit
import WebKit

struct ChordTuner307DPortalWebView: UIViewRepresentable {
    @ObservedObject var hubClient: ChordTuner307DHubClient

    final class Coordinator {
        var attachedURL: URL?
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.backgroundColor = .black
        webView.isOpaque = false
        webView.scrollView.backgroundColor = .black
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = true
        if let targetURL = hubClient.activePortalURL {
            do {
                try hubClient.attachPortal(in: webView)
                context.coordinator.attachedURL = targetURL
            } catch {
                context.coordinator.attachedURL = nil
            }
        }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        guard let targetURL = hubClient.activePortalURL else {
            context.coordinator.attachedURL = nil
            return
        }
        if context.coordinator.attachedURL != targetURL {
            do {
                try hubClient.attachPortal(in: uiView)
                context.coordinator.attachedURL = targetURL
            } catch {
                context.coordinator.attachedURL = nil
            }
        }
    }
}

struct ChordTuner307DPopupWebViewContainer: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView {
        webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct ChordTuner307DPortalView: View {
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject var hubClient: ChordTuner307DHubClient
    var onClose: (() -> Void)?

    private var popupPresented: Binding<Bool> {
        Binding(
            get: { hubClient.popupWebView != nil },
            set: { shown in
                if !shown {
                    hubClient.closePopupWebView()
                }
            }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            if let onClose = onClose {
                HStack {
                    Button(action: onClose) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.backward")
                                .accessibilityHidden(true)
                            Text("Studio")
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
            ChordTuner307DPortalWebView(hubClient: hubClient)
                .ignoresSafeArea(edges: .bottom)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .statusBar(hidden: false)
        .task {
            ChordTuner307DTrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: scenePhase)
        }
        .onChange(of: scenePhase) { newPhase in
            ChordTuner307DTrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: newPhase)
        }
        .sheet(isPresented: popupPresented) {
            if let popup = hubClient.popupWebView {
                VStack(spacing: 0) {
                    HStack(spacing: 12) {
                        Button(action: { hubClient.closePopupWebView() }) {
                            Text("Close")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.primary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                        }
                        if popup.canGoBack {
                            Button(action: { popup.goBack() }) {
                                Image(systemName: "chevron.backward")
                                    .foregroundColor(.primary)
                            }
                        }
                        Spacer()
                        Button(action: { popup.reload() }) {
                            Image(systemName: "arrow.clockwise")
                                .foregroundColor(.primary)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    Divider()
                    ChordTuner307DPopupWebViewContainer(webView: popup)
                        .ignoresSafeArea(edges: .bottom)
                }
            }
        }
    }
}
