import AdjustSdk
import Combine
import Foundation

private final class BinderyFolio4582AttributionRelay: NSObject, AdjustDelegate {
    private let callback: @Sendable () -> Void

    init(callback: @escaping @Sendable () -> Void) {
        self.callback = callback
        super.init()
    }

    func adjustAttributionChanged(_ attribution: ADJAttribution?) {
        callback()
    }
}

@MainActor
public final class BinderyFolio4582AdjustTracker: ObservableObject {
    public static let shared = BinderyFolio4582AdjustTracker()
    public static let appToken = "c5kj259oo64g"
    private static let persistedAdidKey = "com.QuobiZen.app.adjust.adid"

    @Published public private(set) var currentAdid: String?

    private var hasBootstrappedSdk = false
    private var attributionRelay: BinderyFolio4582AttributionRelay?
    private var adidPollTask: Task<Void, Never>?

    private init() {
        if let stored = UserDefaults.standard.string(forKey: Self.persistedAdidKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !stored.isEmpty {
            currentAdid = stored
        }
    }

    public func start(externalDeviceId: String?) {
        guard !hasBootstrappedSdk else {
            refreshAdid()
            return
        }
        hasBootstrappedSdk = true

        guard let adjustConfig = makeAdjustConfiguration(externalDeviceId: externalDeviceId) else {
            return
        }
        Adjust.initSdk(adjustConfig)
        launchAdidBackoffPoller()
    }

    private func makeAdjustConfiguration(externalDeviceId: String?) -> ADJConfig? {
        #if DEBUG
        guard let cfg = ADJConfig(appToken: Self.appToken, environment: ADJEnvironmentSandbox) else {
            return nil
        }
        cfg.logLevel = .verbose
        #else
        guard let cfg = ADJConfig(appToken: Self.appToken, environment: ADJEnvironmentProduction, suppressLogLevel: true) else {
            return nil
        }
        cfg.logLevel = .suppress
        #endif

        cfg.attConsentWaitingInterval = 120
        if let externalId = externalDeviceId?.trimmingCharacters(in: .whitespacesAndNewlines),
           !externalId.isEmpty {
            cfg.externalDeviceId = externalId
        }
        let relay = BinderyFolio4582AttributionRelay {
            Task { @MainActor in
                BinderyFolio4582AdjustTracker.shared.refreshAdid()
            }
        }
        attributionRelay = relay
        cfg.delegate = relay
        return cfg
    }

    public func refreshAdid() {
        Adjust.adid { [weak self] fetched in
            guard let normalized = fetched?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !normalized.isEmpty else {
                return
            }
            Task { @MainActor in
                self?.storeResolvedAdid(normalized)
            }
        }
    }

    public func waitForInitialAdid(timeoutMs: UInt64 = 1000) async -> String? {
        if let ready = currentAdid, !ready.isEmpty {
            return ready
        }
        refreshAdid()
        let maxSlices = max(1, Int(timeoutMs / 50))
        for _ in 0..<maxSlices {
            if let ready = currentAdid, !ready.isEmpty {
                return ready
            }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        return currentAdid
    }

    private func launchAdidBackoffPoller() {
        refreshAdid()
        adidPollTask?.cancel()
        adidPollTask = Task { @MainActor [weak self] in
            let intervalsMs: [UInt64] = [500, 1500, 3000]
            for waitMs in intervalsMs {
                guard !Task.isCancelled else { return }
                if let known = self?.currentAdid, !known.isEmpty { return }
                try? await Task.sleep(nanoseconds: waitMs * 1_000_000)
                guard !Task.isCancelled else { return }
                self?.refreshAdid()
            }
        }
    }

    private func storeResolvedAdid(_ adid: String) {
        guard !adid.isEmpty else { return }
        if currentAdid != adid {
            currentAdid = adid
        }
        UserDefaults.standard.set(adid, forKey: Self.persistedAdidKey)
    }
}
