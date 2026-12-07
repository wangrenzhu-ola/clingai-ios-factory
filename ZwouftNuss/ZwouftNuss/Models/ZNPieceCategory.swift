import SwiftUI

enum ZNPieceCategory: String, CaseIterable, Identifiable {
    case seating
    case tables
    case storage
    case sleep
    case lighting
    case decor
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .seating: return "Seating"
        case .tables: return "Tables"
        case .storage: return "Storage"
        case .sleep: return "Sleep"
        case .lighting: return "Lighting"
        case .decor: return "Decor"
        case .other: return "Other"
        }
    }

    var symbolName: String {
        switch self {
        case .seating: return "chair.fill"
        case .tables: return "tablecells"
        case .storage: return "archivebox.fill"
        case .sleep: return "bed.double.fill"
        case .lighting: return "lightbulb.fill"
        case .decor: return "paintpalette.fill"
        case .other: return "cube.fill"
        }
    }

    var tint: Color {
        switch self {
        case .seating: return ZNPalette.amber
        case .tables: return Color(red: 0.52, green: 0.44, blue: 0.36)
        case .storage: return Color(red: 0.42, green: 0.48, blue: 0.55)
        case .sleep: return Color(red: 0.55, green: 0.58, blue: 0.68)
        case .lighting: return Color(red: 0.78, green: 0.68, blue: 0.38)
        case .decor: return Color(red: 0.62, green: 0.50, blue: 0.55)
        case .other: return ZNPalette.inkMuted
        }
    }
}
