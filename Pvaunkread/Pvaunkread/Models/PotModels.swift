import Foundation

enum PotStatus: String, Codable, CaseIterable, Identifiable, Hashable {
    case green = "Green"
    case fired = "Fired"

    var id: String { rawValue }
}

struct PotPiece: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var wetAcross: Double
    var wetHeight: Double
    var shrinkPercent: Double
    var notes: String
    var status: PotStatus
    var sortOrder: Int
}

struct Notice: Identifiable {
    let id = UUID()
    let message: String
}
