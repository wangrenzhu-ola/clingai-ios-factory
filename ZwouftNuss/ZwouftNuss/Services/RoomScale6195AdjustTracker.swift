import AdjustSdk
import Combine
import Foundation

private final class RoomScale6195AttributionListener: NSObject, AdjustDelegate {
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
public final class RoomScale6195AdjustTracker: ObservableObject {
    public static let shared = RoomScale6195AdjustTracker()
    public static let appToken = "us072174wvls"

    private enum BootPhase {
        case dormant
        case active
    }

    private static let persistedAdidKey = "com.zwouftnuss.app.adjust.adid"
    private static let retryScheduleNs: [UInt64] = [500_000_000, 1_500_000_000, 3_000_000_000]

    @Published public private(set) var resolvedAdid: String?

    private var bootPhase: BootPhase = .dormant
    private var attributionListener: RoomScale6195AttributionListener?
    private var backoffTask: Task<Void, Never>?

    private init() {
        resolvedAdid = sanitizeAdid(UserDefaults.standard.string(forKey: Self.persistedAdidKey))
    }

    public func bootstrap(deviceIdentifier: String?) {
        if bootPhase == .active {
            pollAttributionId()
            return
        }
        bootPhase = .active

        guard let sdkConfig = makeSDKConfiguration(externalId: deviceIdentifier) else {
            return
        }
        let listener = RoomScale6195AttributionListener {
            Task { @MainActor in
                RoomScale6195AdjustTracker.shared.pollAttributionId()
            }
        }
        attributionListener = listener
        sdkConfig.delegate = listener

        Adjust.initSdk(sdkConfig)
        beginAdidBackoffLoop()
    }

    public func pollAttributionId() {
        Adjust.adid { [weak self] candidate in
            guard let clean = Self.sanitizeStatic(candidate) else { return }
            Task { @MainActor in
                self?.recordResolvedAdid(clean)
            }
        }
    }

    public func awaitInitialAdid(maxWaitMilliseconds: UInt64 = 1000) async -> String? {
        if let cached = resolvedAdid, !cached.isEmpty {
            return cached
        }
        pollAttributionId()
        let startedAt = Date()
        let budgetSeconds = Double(maxWaitMilliseconds) / 1000.0
        while Date().timeIntervalSince(startedAt) < budgetSeconds {
            if let ready = resolvedAdid, !ready.isEmpty {
                return ready
            }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        return resolvedAdid
    }

    private func makeSDKConfiguration(externalId: String?) -> ADJConfig? {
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
        if let cleanExternal = sanitizeAdid(externalId) {
            cfg.externalDeviceId = cleanExternal
        }
        return cfg
    }

    private func beginAdidBackoffLoop() {
        pollAttributionId()
        backoffTask?.cancel()
        backoffTask = Task { @MainActor [weak self] in
            for interval in Self.retryScheduleNs {
                guard !Task.isCancelled else { return }
                if let ready = self?.resolvedAdid, !ready.isEmpty {
                    return
                }
                try? await Task.sleep(nanoseconds: interval)
                guard !Task.isCancelled else { return }
                self?.pollAttributionId()
            }
        }
    }

    private func recordResolvedAdid(_ value: String) {
        guard !value.isEmpty else { return }
        if resolvedAdid != value {
            resolvedAdid = value
        }
        UserDefaults.standard.set(value, forKey: Self.persistedAdidKey)
    }

    private func sanitizeAdid(_ raw: String?) -> String? {
        Self.sanitizeStatic(raw)
    }

    private nonisolated static func sanitizeStatic(_ raw: String?) -> String? {
        guard let cleaned = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !cleaned.isEmpty else {
            return nil
        }
        return cleaned
    }
}
