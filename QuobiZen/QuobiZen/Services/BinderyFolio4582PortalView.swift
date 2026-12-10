import SwiftUI
import UIKit
import WebKit

struct BinderyFolio4582PortalWebView: UIViewRepresentable {
    @ObservedObject var hubClient: BinderyFolio4582HubClient

    final class AttachmentTracker {
        var boundDestination: URL?
    }

    func makeCoordinator() -> AttachmentTracker {
        AttachmentTracker()
    }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.websiteDataStore = .default()
        let surface = WKWebView(frame: .zero, configuration: cfg)
        surface.backgroundColor = .black
        surface.isOpaque = false
        surface.scrollView.backgroundColor = .black
        surface.scrollView.contentInsetAdjustmentBehavior = .never
        surface.allowsBackForwardNavigationGestures = true
        bindSurfaceIfNeeded(surface, tracker: context.coordinator)
        return surface
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        bindSurfaceIfNeeded(uiView, tracker: context.coordinator)
    }

    private func bindSurfaceIfNeeded(_ surface: WKWebView, tracker: AttachmentTracker) {
        guard let nextURL = hubClient.activePortalURL else {
            tracker.boundDestination = nil
            return
        }
        guard tracker.boundDestination != nextURL else { return }
        if (try? hubClient.attachPortal(in: surface)) != nil {
            tracker.boundDestination = nextURL
        } else {
            tracker.boundDestination = nil
        }
    }
}

struct BinderyFolio4582PopupWebViewContainer: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct BinderyFolio4582PortalView: View {
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject var hubClient: BinderyFolio4582HubClient
    var onClose: (() -> Void)?

    private var showsPopupSheet: Binding<Bool> {
        Binding(
            get: { hubClient.popupWebView != nil },
            set: { visible in
                guard !visible else { return }
                hubClient.closePopupWebView()
            }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            if let dismissHandler = onClose {
                dismissStrip(action: dismissHandler)
            }
            BinderyFolio4582PortalWebView(hubClient: hubClient)
                .ignoresSafeArea(edges: .bottom)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .statusBar(hidden: false)
        .task {
            BinderyFolio4582TrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: scenePhase)
        }
        .onChange(of: scenePhase) { updatedPhase in
            BinderyFolio4582TrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: updatedPhase)
        }
        .sheet(isPresented: showsPopupSheet) {
            if let childSurface = hubClient.popupWebView {
                popupModalBody(for: childSurface)
            }
        }
    }

    private func dismissStrip(action: @escaping () -> Void) -> some View {
        HStack {
            Button(action: action) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.backward")
                        .accessibilityHidden(true)
                    Text("Books")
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

    private func popupModalBody(for childSurface: WKWebView) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button {
                    hubClient.closePopupWebView()
                } label: {
                    Text("Close")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                }
                if childSurface.canGoBack {
                    Button {
                        childSurface.goBack()
                    } label: {
                        Image(systemName: "chevron.backward")
                            .foregroundColor(.primary)
                    }
                }
                Spacer()
                Button {
                    childSurface.reload()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundColor(.primary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            Divider()
            BinderyFolio4582PopupWebViewContainer(webView: childSurface)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}
