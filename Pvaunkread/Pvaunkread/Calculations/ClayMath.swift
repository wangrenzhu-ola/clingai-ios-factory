import Foundation

enum ClayMath {
    static func trim(_ value: Double) -> String {
        let rounded = (value * 1000).rounded() / 1000
        if abs(rounded - rounded.rounded()) < 0.0001 {
            return String(format: "%.0f", rounded)
        }
        if abs(rounded * 10 - (rounded * 10).rounded()) < 0.001 {
            return String(format: "%.1f", rounded)
        }
        if abs(rounded * 100 - (rounded * 100).rounded()) < 0.001 {
            return String(format: "%.2f", rounded)
        }
        return String(format: "%.3f", rounded)
    }

    static func parseDecimal(_ text: String) -> Double? {
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard !cleaned.isEmpty, let value = Double(cleaned), value.isFinite else {
            return nil
        }
        return value
    }

    static func parseWhole(_ text: String) -> Int? {
        guard let value = parseDecimal(text) else { return nil }
        let rounded = Int(value.rounded())
        guard abs(value - Double(rounded)) < 0.001 else { return nil }
        return rounded
    }

    static func fired(wet: Double, shrinkPercent: Double) -> Double {
        wet * (1 - shrinkPercent / 100)
    }

    static func wet(fired target: Double, shrinkPercent: Double) -> Double? {
        let keep = 1 - shrinkPercent / 100
        guard keep > 0 else { return nil }
        return target / keep
    }

    static func shrinkPercent(wet: Double, fired: Double) -> Double? {
        guard wet > 0, fired > 0, fired < wet else { return nil }
        return (wet - fired) / wet * 100
    }

    static func slabPounds(length: Double, width: Double, thickness: Double, density: Double) -> Double {
        length * width * thickness * density
    }

    static func wallPounds(outsideDiameter: Double, height: Double, thickness: Double, density: Double) -> Double? {
        let mean = outsideDiameter - thickness
        guard mean > 0 else { return nil }
        let volume = Double.pi * mean * height * thickness
        return volume * density
    }
}
