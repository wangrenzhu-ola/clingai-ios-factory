import AdjustSdk
import AppTrackingTransparency
import SwiftUI
import UIKit

@MainActor
public final class ChordTuner307DTrackingConsentCoordinator: ObservableObject {
    public static let shared = ChordTuner307DTrackingConsentCoordinator()

    private enum ChordTuner307DConsentPhase {
        case waiting
        case activePrompt
        case completed
    }

    private let attemptLimit = 3
    private var triesCount = 0
    private var stage: ChordTuner307DConsentPhase = .waiting

    private init() {}

    public func requestIfNeeded(scenePhase: ScenePhase) {
        guard scenePhase == .active,
              UIApplication.shared.applicationState == .active,
              stage == .waiting,
              triesCount < attemptLimit else {
            return
        }

        switch ATTrackingManager.trackingAuthorizationStatus {
        case .notDetermined:
            stage = .activePrompt
            triesCount += 1
            Adjust.requestAppTrackingAuthorization { [weak self] authCode in
                Task { @MainActor in
                    self?.handleAuthorizationOutcome(authCode)
                }
            }
        default:
            stage = .completed
            ChordTuner307DAdjustTracker.shared.refreshAdid()
        }
    }

    private func handleAuthorizationOutcome(_ authCode: UInt) {
        if authCode == 0 {
            stage = .waiting
            guard triesCount < attemptLimit else { return }
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 800_000_000)
                self?.requestIfNeeded(scenePhase: .active)
            }
            return
        }
        stage = .completed
        ChordTuner307DAdjustTracker.shared.refreshAdid()
    }
}
