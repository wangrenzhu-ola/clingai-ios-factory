import AdjustSdk
import AppTrackingTransparency
import SwiftUI
import UIKit

@MainActor
public final class BinderyFolio4582TrackingConsentCoordinator: ObservableObject {
    public static let shared = BinderyFolio4582TrackingConsentCoordinator()

    private enum PromptLifecycle {
        case idle
        case requesting
        case completed
    }

    private let maxPromptRetries = 3
    private var attemptsUsed = 0
    private var lifecycle: PromptLifecycle = .idle

    private init() {}

    public func requestIfNeeded(scenePhase: ScenePhase) {
        guard scenePhase == .active,
              UIApplication.shared.applicationState == .active,
              lifecycle == .idle,
              attemptsUsed < maxPromptRetries else {
            return
        }

        switch ATTrackingManager.trackingAuthorizationStatus {
        case .notDetermined:
            lifecycle = .requesting
            attemptsUsed += 1
            Adjust.requestAppTrackingAuthorization { [weak self] rawStatus in
                Task { @MainActor in
                    await self?.handleAuthorizationResult(rawStatus)
                }
            }
        default:
            lifecycle = .completed
            BinderyFolio4582AdjustTracker.shared.refreshAdid()
        }
    }

    private func handleAuthorizationResult(_ rawStatus: UInt) async {
        if rawStatus == 0 {
            lifecycle = .idle
            guard attemptsUsed < maxPromptRetries else { return }
            try? await Task.sleep(nanoseconds: 800_000_000)
            requestIfNeeded(scenePhase: .active)
        } else {
            lifecycle = .completed
            BinderyFolio4582AdjustTracker.shared.refreshAdid()
        }
    }
}
