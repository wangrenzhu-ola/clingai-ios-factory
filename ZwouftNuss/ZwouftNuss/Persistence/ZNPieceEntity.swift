import CoreData
import Foundation

@objc(ZNPiece)
public class ZNPiece: NSManagedObject {}

extension ZNPiece {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<ZNPiece> {
        NSFetchRequest<ZNPiece>(entityName: "ZNPiece")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var title: String?
    @NSManaged public var categoryRaw: String?
    @NSManaged public var material: String?
    @NSManaged public var colorNote: String?
    @NSManaged public var note: String?
    @NSManaged public var widthCm: Double
    @NSManaged public var depthCm: Double
    @NSManaged public var heightCm: Double
    @NSManaged public var createdAt: Date?
    @NSManaged public var room: ZNRoom?
}

extension ZNPiece: Identifiable {}

extension ZNPiece {
    var displayTitle: String {
        let t = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return t.isEmpty ? "Untitled piece" : t
    }

    var category: ZNPieceCategory {
        ZNPieceCategory(rawValue: categoryRaw ?? "") ?? .other
    }

    var roomName: String {
        room?.displayName ?? "No room"
    }

    var hasDimensions: Bool {
        widthCm > 0 || depthCm > 0 || heightCm > 0
    }

    var dimensionsLabel: String? {
        ZNMeasureFormat.dimensionsLabel(widthCm: widthCm, depthCm: depthCm, heightCm: heightCm)
    }
}
