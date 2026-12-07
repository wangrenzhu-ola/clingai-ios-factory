import Foundation

enum BoardState: String, Codable, CaseIterable, Identifiable, Hashable {
    case rough = "Rough"
    case surfaced = "Surfaced"

    var id: String { rawValue }
}

struct BoardPiece: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var thicknessIn: Double
    var widthIn: Double
    var lengthFt: Double
    var count: Int
    var notes: String
    var state: BoardState
    var sortOrder: Int
}

struct Notice: Identifiable {
    let id = UUID()
    let message: String
}
