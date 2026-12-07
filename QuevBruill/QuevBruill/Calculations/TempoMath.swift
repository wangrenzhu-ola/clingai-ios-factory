import Foundation

enum TempoMath {
    static func trim(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        if abs(rounded - rounded.rounded()) < 0.05 {
            return String(format: "%.0f", rounded)
        }
        return String(format: "%.1f", rounded)
    }

    static func clock(_ seconds: Double) -> String {
        let tenth = (seconds * 10).rounded() / 10
        if tenth < 60 {
            if abs(tenth - tenth.rounded()) < 0.05 {
                return "\(Int(tenth.rounded())) sec"
            }
            return String(format: "%.1f sec", tenth)
        }
        let total = Int(tenth.rounded())
        let minutes = total / 60
        let remain = total % 60
        if remain == 0 {
            return "\(minutes) min"
        }
        return "\(minutes) min \(remain) sec"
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

    static func beatSeconds(bpm: Double) -> Double {
        60 / bpm
    }

    static func chartSeconds(bpm: Double, beatsPerBar: Int, bars: Int) -> Double {
        beatSeconds(bpm: bpm) * Double(beatsPerBar) * Double(bars)
    }

    static func milliseconds(bpm: Double, beats: Double) -> Double {
        beatSeconds(bpm: bpm) * beats * 1000
    }
}
