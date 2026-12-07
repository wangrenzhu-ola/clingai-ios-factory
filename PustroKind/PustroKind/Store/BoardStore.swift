import Combine
import Foundation

final class BoardStore: ObservableObject {
    @Published var boards: [BoardPiece] = []
    @Published var startupNote: String?
    @Published var persistError: String?

    private let fileURL: URL

    init() {
        fileURL = BoardStore.storageURL()
        load()
    }

    func board(id: UUID) -> BoardPiece? {
        boards.first { $0.id == id }
    }

    func sortedBoards() -> [BoardPiece] {
        boards.sorted { $0.sortOrder < $1.sortOrder }
    }

    func upsert(_ board: BoardPiece) -> String? {
        var clean = board
        clean.name = clean.name.trimmingCharacters(in: .whitespacesAndNewlines)
        clean.notes = clean.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.name.isEmpty {
            return "Name the board so you can tell the pieces apart."
        }
        if clean.name.count > 40 {
            return "Keep the name to 40 characters."
        }
        if clean.notes.count > 240 {
            return "Keep the note to 240 characters."
        }
        if clean.thicknessIn < 0.25 || clean.thicknessIn > 12 {
            return "Thickness must be between 0.25 and 12 inches."
        }
        if clean.widthIn < 0.5 || clean.widthIn > 24 {
            return "Width must be between 0.5 and 24 inches."
        }
        if clean.lengthFt < 0.5 || clean.lengthFt > 20 {
            return "Length must be between 0.5 and 20 feet."
        }
        if clean.count < 1 || clean.count > 100 {
            return "Count must be between 1 and 100."
        }
        clean.thicknessIn = round2(clean.thicknessIn)
        clean.widthIn = round2(clean.widthIn)
        clean.lengthFt = round2(clean.lengthFt)
        if let index = boards.firstIndex(where: { $0.id == clean.id }) {
            var copy = boards
            copy[index] = clean
            boards = copy
        } else {
            clean.sortOrder = (boards.map(\.sortOrder).max() ?? -1) + 1
            boards.append(clean)
        }
        save()
        return nil
    }

    func delete(id: UUID) {
        boards.removeAll { $0.id == id }
        save()
    }

    func clearAll() {
        boards = []
        startupNote = nil
        save()
    }

    private func round2(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            boards = []
            save()
            return
        }
        do {
            let data = try Data(contentsOf: fileURL)
            let snapshot = try JSONDecoder().decode(BoardSnapshot.self, from: data)
            guard snapshot.formatVersion == 1 else {
                startupNote = "This board file used an unknown format, so it was reset to empty."
                boards = []
                save()
                return
            }
            boards = snapshot.boards.sorted { $0.sortOrder < $1.sortOrder }
        } catch {
            startupNote = "The local board file could not be read. Starting empty."
            boards = []
            save()
        }
    }

    private func save() {
        let snapshot = BoardSnapshot(formatVersion: 1, boards: boards)
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(snapshot)
            try data.write(to: fileURL, options: [.atomic])
            persistError = nil
        } catch {
            persistError = "Could not save the board file on this iPhone. Try again."
        }
    }

    private static func storageURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let folder = base.appendingPathComponent("TrioGyalt", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("boards.json")
    }
}

struct BoardSnapshot: Codable {
    var formatVersion: Int
    var boards: [BoardPiece]
}
