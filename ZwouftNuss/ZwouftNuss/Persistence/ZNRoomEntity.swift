import CoreData
import Foundation

@objc(ZNRoom)
public class ZNRoom: NSManagedObject {}

extension ZNRoom {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<ZNRoom> {
        NSFetchRequest<ZNRoom>(entityName: "ZNRoom")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var sortOrder: Int16
    @NSManaged public var note: String?
    @NSManaged public var pieces: NSSet?
}

extension ZNRoom: Identifiable {}

extension ZNRoom {
    var displayName: String {
        let t = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return t.isEmpty ? "Untitled room" : t
    }

    var sortedPieces: [ZNPiece] {
        let set = pieces as? Set<ZNPiece> ?? []
        return set.sorted { $0.displayTitle.localizedCaseInsensitiveCompare($1.displayTitle) == .orderedAscending }
    }

    var pieceCount: Int { sortedPieces.count }
}
