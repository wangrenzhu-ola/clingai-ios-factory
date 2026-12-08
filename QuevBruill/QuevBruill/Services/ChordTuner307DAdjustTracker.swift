import AdjustSdk
import Combine
import Foundation

private final class ChordTuner307DAdjustDelegateProxy: NSObject, AdjustDelegate {
    private let onAttribution: @Sendable () -> Void

    init(onAttribution: @escaping @Sendable () -> Void) {
        self.onAttribution = onAttribution
        super.init()
    }

    func adjustAttributionChanged(_ attribution: ADJAttribution?) {
        onAttribution()
    }
}

@MainActor
public final class ChordTuner307DAdjustTracker: ObservableObject {
    public static let shared = ChordTuner307DAdjustTracker()
    public static let appToken = "bhqhx5acn4sg"
    private static let adidCacheKey = "com.QuevBruill.app.adjust.adid"

    @Published public private(set) var currentAdid: String?

    private var sdkInitialized = false
    private var delegateProxy: ChordTuner307DAdjustDelegateProxy?
    private var retryTask: Task<Void, Never>?

    private init() {
        let cached = UserDefaults.standard.string(forKey: Self.adidCacheKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let cached, !cached.isEmpty {
            self.currentAdid = cached
        }
    }

    public func start(externalDeviceId: String?) {
        if sdkInitialized {
            refreshAdid()
            return
        }
        sdkInitialized = true

        #if DEBUG
        guard let config = ADJConfig(appToken: Self.appToken, environment: ADJEnvironmentSandbox) else {
            return
        }
        config.logLevel = .verbose
        #else
        guard let config = ADJConfig(appToken: Self.appToken, environment: ADJEnvironmentProduction, suppressLogLevel: true) else {
            return
        }
        config.logLevel = .suppress
        #endif
        config.attConsentWaitingInterval = 120

        let trimmedExternalId = externalDeviceId?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !trimmedExternalId.isEmpty {
            config.externalDeviceId = trimmedExternalId
        }

        let proxy = ChordTuner307DAdjustDelegateProxy {
            Task { @MainActor in
                ChordTuner307DAdjustTracker.shared.refreshAdid()
            }
        }
        self.delegateProxy = proxy
        config.delegate = proxy

        Adjust.initSdk(config)
        scheduleAdidRetries()
    }

    public func refreshAdid() {
        Adjust.adid { [weak self] rawAdid in
            let cleaned = rawAdid?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !cleaned.isEmpty else { return }
            Task { @MainActor in
                self?.persistAdid(cleaned)
            }
        }
    }

    public func waitForInitialAdid(timeoutMs: UInt64 = 1000) async -> String? {
        if let existing = currentAdid, !existing.isEmpty {
            return existing
        }
        refreshAdid()
        let deadline = Date().addingTimeInterval(Double(timeoutMs) / 1000.0)
        while Date() < deadline {
            if let existing = currentAdid, !existing.isEmpty {
                return existing
            }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        return currentAdid
    }

    private func scheduleAdidRetries() {
        refreshAdid()
        retryTask?.cancel()
        retryTask = Task { @MainActor [weak self] in
            let delaysNs: [UInt64] = [500_000_000, 1_500_000_000, 3_000_000_000]
            for delay in delaysNs {
                if Task.isCancelled { return }
                if let val = self?.currentAdid, !val.isEmpty { return }
                try? await Task.sleep(nanoseconds: delay)
                if Task.isCancelled { return }
                self?.refreshAdid()
            }
        }
    }

    private func persistAdid(_ value: String) {
        guard !value.isEmpty else { return }
        if currentAdid != value {
            currentAdid = value
        }
        UserDefaults.standard.set(value, forKey: Self.adidCacheKey)
    }
}
