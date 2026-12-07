import Foundation

enum ZNAppPreferences {
    private static let metricKey = "zn.usesMetric"

    static var usesMetricUnits: Bool {
        get {
            if UserDefaults.standard.object(forKey: metricKey) == nil { return true }
            return UserDefaults.standard.bool(forKey: metricKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: metricKey) }
    }
}
