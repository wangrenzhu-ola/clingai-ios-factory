import Foundation

enum LumberMath {
    static func trim(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        if abs(rounded - rounded.rounded()) < 0.001 {
            return String(format: "%.0f", rounded)
        }
        if abs(rounded * 10 - (rounded * 10).rounded()) < 0.001 {
            return String(format: "%.1f", rounded)
        }
        return String(format: "%.2f", rounded)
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

    static func boardFeet(thicknessIn: Double, widthIn: Double, lengthFt: Double, count: Int) -> Double {
        thicknessIn * widthIn * lengthFt / 12 * Double(count)
    }

    static func dressedInches(_ nominal: Double) -> Double? {
        let nearest = nominal.rounded()
        guard abs(nominal - nearest) < 0.001 else { return nil }
        let n = Int(nearest)
        switch n {
        case 1:
            return 0.75
        case 2, 3, 4, 5, 6, 7:
            return Double(n) - 0.5
        case 8...24:
            return Double(n) - 0.75
        default:
            return nil
        }
    }

    static func sheets(projectLength: Double, projectWidth: Double, sheetLength: Double, sheetWidth: Double) -> (count: Int, leftover: Double)? {
        let project = projectLength * projectWidth
        let sheet = sheetLength * sheetWidth
        guard project > 0, sheet > 0 else { return nil }
        let count = Int((project / sheet).rounded(.up))
        let needed = max(count, 1)
        return (needed, Double(needed) * sheet - project)
    }
}
