import Foundation

enum TuneStatus: String, Codable, CaseIterable, Identifiable, Hashable {
    case learning = "Learning"
    case ready = "Ready"

    var id: String { rawValue }
}

struct TunePiece: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var bpm: Double
    var beatsPerBar: Int
    var bars: Int
    var notes: String
    var status: TuneStatus
    var sortOrder: Int
}

struct QBNotice: Identifiable {
    let id = UUID()
    let message: String
}
