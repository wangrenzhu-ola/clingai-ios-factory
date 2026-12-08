import AdjustSdk
import AppTrackingTransparency
import SwiftUI
import UIKit

@MainActor
public final class TimberCut1286TrackingConsentCoordinator: ObservableObject {
    public static let shared = TimberCut1286TrackingConsentCoordinator()

    private let maxConsentAttempts = 3
    private var consentAttempts = 0
    private var consentSettled = false
    private var consentInFlight = false

    private init() {}

    public func requestIfNeeded(scenePhase: ScenePhase) {
        guard scenePhase == .active, UIApplication.shared.applicationState == .active else {
            return
        }
        guard !consentSettled, !consentInFlight, consentAttempts < maxConsentAttempts else {
            return
        }
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else {
            consentSettled = true
            TimberCut1286AdjustTracker.shared.refreshAdid()
            return
        }

        consentInFlight = true
        consentAttempts += 1
        Adjust.requestAppTrackingAuthorization { [weak self] status in
            Task { @MainActor in
                guard let self else { return }
                self.consentInFlight = false
                if status == 0 {
                    if self.consentAttempts < self.maxConsentAttempts {
                        try? await Task.sleep(nanoseconds: 800_000_000)
                        self.requestIfNeeded(scenePhase: .active)
                    }
                } else {
                    self.consentSettled = true
                    TimberCut1286AdjustTracker.shared.refreshAdid()
                }
            }
        }
    }
}
