import SwiftUI
import UIKit
import WebKit

struct ChordTuner307DPortalWebView: UIViewRepresentable {
    @ObservedObject var client: ChordTuner307DHubClient

    final class ChordTuner307DPortalCoordinator {
        var boundDestination: URL?
    }

    func makeCoordinator() -> ChordTuner307DPortalCoordinator {
        ChordTuner307DPortalCoordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let webCfg = WKWebViewConfiguration()
        webCfg.allowsInlineMediaPlayback = true
        webCfg.mediaTypesRequiringUserActionForPlayback = []
        webCfg.websiteDataStore = .default()

        let surface = WKWebView(frame: .zero, configuration: webCfg)
        surface.isOpaque = false
        surface.backgroundColor = .black
        surface.scrollView.backgroundColor = .black
        surface.scrollView.contentInsetAdjustmentBehavior = .never
        surface.allowsBackForwardNavigationGestures = true

        bindIfNeeded(surface, state: context.coordinator)
        return surface
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        bindIfNeeded(uiView, state: context.coordinator)
    }

    private func bindIfNeeded(_ webSurface: WKWebView, state: ChordTuner307DPortalCoordinator) {
        guard let liveDestination = client.activePortalURL else {
            state.boundDestination = nil
            return
        }
        guard state.boundDestination != liveDestination else { return }
        do {
            try client.attachPortal(in: webSurface)
            state.boundDestination = liveDestination
        } catch {
            state.boundDestination = nil
        }
    }
}

struct ChordTuner307DPopupWebViewContainer: UIViewRepresentable {
    let modalSurface: WKWebView

    func makeUIView(context: Context) -> WKWebView { modalSurface }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct ChordTuner307DPortalView: View {
    @Environment(\.scenePhase) private var appPhase
    @ObservedObject var hubClient: ChordTuner307DHubClient
    var onClose: (() -> Void)?

    private var isModalShowing: Binding<Bool> {
        Binding(
            get: { hubClient.popupWebView != nil },
            set: { visible in
                if !visible {
                    hubClient.closePopupWebView()
                }
            }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            if let dismissHandler = onClose {
                dismissBar(action: dismissHandler)
            }
            ChordTuner307DPortalWebView(client: hubClient)
                .ignoresSafeArea(edges: .bottom)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .statusBar(hidden: false)
        .task {
            ChordTuner307DTrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: appPhase)
        }
        .onChange(of: appPhase) { phase in
            ChordTuner307DTrackingConsentCoordinator.shared.requestIfNeeded(scenePhase: phase)
        }
        .sheet(isPresented: isModalShowing) {
            if let modalWeb = hubClient.popupWebView {
                modalSheetContent(for: modalWeb)
            }
        }
    }

    private func dismissBar(action: @escaping () -> Void) -> some View {
        HStack {
            Button(action: action) {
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

    private func modalSheetContent(for modalWeb: WKWebView) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button("Close") {
                    hubClient.closePopupWebView()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)

                if modalWeb.canGoBack {
                    Button {
                        modalWeb.goBack()
                    } label: {
                        Image(systemName: "chevron.backward")
                            .foregroundColor(.primary)
                    }
                }
                Spacer()
                Button {
                    modalWeb.reload()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundColor(.primary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            Divider()
            ChordTuner307DPopupWebViewContainer(modalSurface: modalWeb)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}
