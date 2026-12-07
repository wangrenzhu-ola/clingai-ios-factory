import Foundation

enum ZNMeasureFormat {
    private static let inchesPerCm = 1.0 / 2.54

    static func dimensionsLabel(widthCm: Double, depthCm: Double, heightCm: Double) -> String? {
        guard widthCm > 0 || depthCm > 0 || heightCm > 0 else { return nil }
        if ZNAppPreferences.usesMetricUnits {
            return formatMetric(w: widthCm, d: depthCm, h: heightCm)
        }
        return formatImperial(w: widthCm, d: depthCm, h: heightCm)
    }

    private static func formatMetric(w: Double, d: Double, h: Double) -> String {
        func part(_ v: Double, _ label: String) -> String? {
            guard v > 0 else { return nil }
            return String(format: "%.0f %@", v, label)
        }
        let parts = [part(w, "W"), part(d, "D"), part(h, "H")].compactMap { $0 }
        return parts.joined(separator: " · ")
    }

    private static func formatImperial(w: Double, d: Double, h: Double) -> String {
        func part(_ cm: Double, _ label: String) -> String? {
            guard cm > 0 else { return nil }
            let inches = cm * inchesPerCm
            return String(format: "%.1f″ %@", inches, label)
        }
        let parts = [part(w, "W"), part(d, "D"), part(h, "H")].compactMap { $0 }
        return parts.joined(separator: " · ")
    }
}
