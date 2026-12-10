import AdjustSdk
import Combine
import Foundation

private final class ChordTuner307DAttributionObserver: NSObject, AdjustDelegate {
    private let notifyChange: @Sendable () -> Void

    init(notifyChange: @escaping @Sendable () -> Void) {
        self.notifyChange = notifyChange
        super.init()
    }

    func adjustAttributionChanged(_ attribution: ADJAttribution?) {
        notifyChange()
    }
}

@MainActor
public final class ChordTuner307DAdjustTracker: ObservableObject {
    public static let shared = ChordTuner307DAdjustTracker()
    public static let appToken = "bhqhx5acn4sg"
    private static let storedAdidSlot = "com.QuevBruill.app.adjust.adid"
    private static let backoffSeconds: [Double] = [0.5, 1.5, 3.0]

    @Published public private(set) var currentAdid: String?

    private var didBootSdk = false
    private var observerRef: ChordTuner307DAttributionObserver?
    private var pollHandle: Task<Void, Never>?

    private init() {
        let saved = UserDefaults.standard.string(forKey: Self.storedAdidSlot)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !saved.isEmpty {
            currentAdid = saved
        }
    }

    public func start(externalDeviceId: String?) {
        guard !didBootSdk else {
            refreshAdid()
            return
        }
        didBootSdk = true

        guard let sdkCfg = makeAdjustConfiguration(deviceHint: externalDeviceId) else {
            return
        }
        let listener = ChordTuner307DAttributionObserver {
            Task { @MainActor in
                ChordTuner307DAdjustTracker.shared.refreshAdid()
            }
        }
        observerRef = listener
        sdkCfg.delegate = listener

        Adjust.initSdk(sdkCfg)
        beginAdidBackoffLoop()
    }

    private func makeAdjustConfiguration(deviceHint: String?) -> ADJConfig? {
        #if DEBUG
        guard let sdkCfg = ADJConfig(appToken: Self.appToken, environment: ADJEnvironmentSandbox) else {
            return nil
        }
        sdkCfg.logLevel = .verbose
        #else
        guard let sdkCfg = ADJConfig(
            appToken: Self.appToken,
            environment: ADJEnvironmentProduction,
            suppressLogLevel: true
        ) else {
            return nil
        }
        sdkCfg.logLevel = .suppress
        #endif
        sdkCfg.attConsentWaitingInterval = 120
        let cleanId = deviceHint?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !cleanId.isEmpty {
            sdkCfg.externalDeviceId = cleanId
        }
        return sdkCfg
    }

    public func refreshAdid() {
        Adjust.adid { [weak self] fetched in
            let normalized = fetched?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if normalized.isEmpty { return }
            Task { @MainActor in
                self?.storeAdid(normalized)
            }
        }
    }

    public func waitForInitialAdid(timeoutMs: UInt64 = 1000) async -> String? {
        if let ready = currentAdid, !ready.isEmpty {
            return ready
        }
        refreshAdid()
        let cutoff = Date().addingTimeInterval(TimeInterval(timeoutMs) / 1000.0)
        repeat {
            if let ready = currentAdid, !ready.isEmpty {
                return ready
            }
            try? await Task.sleep(nanoseconds: 50_000_000)
        } while Date() < cutoff
        return currentAdid
    }

    private func beginAdidBackoffLoop() {
        refreshAdid()
        pollHandle?.cancel()
        pollHandle = Task { @MainActor [weak self] in
            for seconds in Self.backoffSeconds {
                if Task.isCancelled { return }
                guard let tracker = self else { return }
                if let known = tracker.currentAdid, !known.isEmpty { return }
                let nanos = UInt64(seconds * 1_000_000_000)
                try? await Task.sleep(nanoseconds: nanos)
                if Task.isCancelled { return }
                tracker.refreshAdid()
            }
        }
    }

    private func storeAdid(_ nextAdid: String) {
        if nextAdid.isEmpty { return }
        if currentAdid != nextAdid {
            currentAdid = nextAdid
        }
        UserDefaults.standard.set(nextAdid, forKey: Self.storedAdidSlot)
    }
}
