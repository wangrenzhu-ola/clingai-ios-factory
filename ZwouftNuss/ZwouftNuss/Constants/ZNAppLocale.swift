import Foundation

enum ZNAppLocale {
    static let presentation = Locale(identifier: "en_US")

    static func shortDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = presentation
        f.dateStyle = .short
        f.timeStyle = .none
        return f.string(from: date)
    }

    static func mediumDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = presentation
        f.dateStyle = .medium
        f.timeStyle = .none
        return f.string(from: date)
    }
}
