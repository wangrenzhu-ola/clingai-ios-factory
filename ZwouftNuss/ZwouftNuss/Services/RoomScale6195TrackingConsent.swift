import AdjustSdk
import AppTrackingTransparency
import SwiftUI
import UIKit

@MainActor
public final class RoomScale6195TrackingConsentCoordinator: ObservableObject {
    public static let shared = RoomScale6195TrackingConsentCoordinator()

    private enum PromptState {
        case waiting(attempts: Int)
        case prompting(attempts: Int)
        case completed
    }

    private static let retryLimit = 3
    private static let retryDelayNs: UInt64 = 800_000_000

    private var promptState: PromptState = .waiting(attempts: 0)

    private init() {}

    public func evaluateTrackingPrompt(phase: ScenePhase) {
        guard phase == .active, UIApplication.shared.applicationState == .active else {
            return
        }
        guard case .waiting(let priorAttempts) = promptState, priorAttempts < Self.retryLimit else {
            return
        }
        if ATTrackingManager.trackingAuthorizationStatus != .notDetermined {
            promptState = .completed
            RoomScale6195AdjustTracker.shared.pollAttributionId()
            return
        }

        let currentTry = priorAttempts + 1
        promptState = .prompting(attempts: currentTry)
        Adjust.requestAppTrackingAuthorization { [weak self] outcome in
            Task { @MainActor in
                self?.handleAuthorizationOutcome(outcome, attemptCount: currentTry)
            }
        }
    }

    private func handleAuthorizationOutcome(_ outcome: UInt, attemptCount: Int) {
        if outcome != 0 {
            promptState = .completed
            RoomScale6195AdjustTracker.shared.pollAttributionId()
            return
        }
        promptState = .waiting(attempts: attemptCount)
        guard attemptCount < Self.retryLimit else { return }
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: Self.retryDelayNs)
            self?.evaluateTrackingPrompt(phase: .active)
        }
    }
}
