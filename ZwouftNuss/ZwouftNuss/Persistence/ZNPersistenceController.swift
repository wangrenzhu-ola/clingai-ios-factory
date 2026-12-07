import CoreData
import Foundation

final class ZNPersistenceController {
    static let shared = ZNPersistenceController()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "ZwouftNuss", managedObjectModel: Self.programmaticModel())
        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores { _, error in
            if let error { fatalError("Core Data load error \(error)") }
        }
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        container.viewContext.automaticallyMergesChangesFromParent = true
    }

    private static func programmaticModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        let room = NSEntityDescription()
        room.name = "ZNRoom"
        room.managedObjectClassName = "ZNRoom"

        let piece = NSEntityDescription()
        piece.name = "ZNPiece"
        piece.managedObjectClassName = "ZNPiece"

        let attrs: [(NSEntityDescription, String, NSAttributeType, Any?, Bool)] = [
            (room, "id", .UUIDAttributeType, nil, false),
            (room, "name", .stringAttributeType, "", false),
            (room, "sortOrder", .integer16AttributeType, 0, false),
            (room, "note", .stringAttributeType, nil, true),
            (piece, "id", .UUIDAttributeType, nil, false),
            (piece, "title", .stringAttributeType, "", false),
            (piece, "categoryRaw", .stringAttributeType, ZNPieceCategory.other.rawValue, false),
            (piece, "material", .stringAttributeType, nil, true),
            (piece, "colorNote", .stringAttributeType, nil, true),
            (piece, "note", .stringAttributeType, nil, true),
            (piece, "widthCm", .doubleAttributeType, 0.0, false),
            (piece, "depthCm", .doubleAttributeType, 0.0, false),
            (piece, "heightCm", .doubleAttributeType, 0.0, false),
            (piece, "createdAt", .dateAttributeType, Date(), false),
        ]

        for (entity, name, type, defaultValue, optional) in attrs {
            let a = NSAttributeDescription()
            a.name = name
            a.attributeType = type
            a.isOptional = optional
            if let defaultValue { a.defaultValue = defaultValue }
            entity.properties.append(a)
        }

        let roomToPieces = NSRelationshipDescription()
        roomToPieces.name = "pieces"
        roomToPieces.destinationEntity = piece
        roomToPieces.minCount = 0
        roomToPieces.maxCount = 0
        roomToPieces.deleteRule = .cascadeDeleteRule

        let pieceToRoom = NSRelationshipDescription()
        pieceToRoom.name = "room"
        pieceToRoom.destinationEntity = room
        pieceToRoom.minCount = 0
        pieceToRoom.maxCount = 1
        pieceToRoom.deleteRule = .nullifyDeleteRule

        roomToPieces.inverseRelationship = pieceToRoom
        pieceToRoom.inverseRelationship = roomToPieces

        room.properties.append(roomToPieces)
        piece.properties.append(pieceToRoom)

        model.entities = [room, piece]
        return model
    }
}
