import Foundation

enum BookStatus: String, Codable, CaseIterable, Identifiable {
    case planning
    case sewing

    var id: String { rawValue }

    var title: String {
        switch self {
        case .planning: return "Planning"
        case .sewing: return "Sewing"
        }
    }
}

struct BoundBook: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var sheetWidth: Double
    var sheetHeight: Double
    var folds: Int
    var sheetsPerSignature: Int
    var signatureCount: Int
    var caliper: Double
    var overhang: Double
    var turnIn: Double
    var notes: String
    var status: BookStatus
    var sortOrder: Int
}

struct BinderyAlertItem: Identifiable {
    let id: UUID
    let title: String
    let message: String

    init(title: String, message: String) {
        self.id = UUID()
        self.title = title
        self.message = message
    }
}
