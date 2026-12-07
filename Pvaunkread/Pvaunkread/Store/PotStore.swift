import Combine
import Foundation

final class PotStore: ObservableObject {
    @Published var pots: [PotPiece] = []
    @Published var startupNote: String?
    @Published var persistError: String?

    private let fileURL: URL

    init() {
        fileURL = PotStore.storageURL()
        load()
    }

    func pot(id: UUID) -> PotPiece? {
        pots.first { $0.id == id }
    }

    func sortedPots() -> [PotPiece] {
        pots.sorted { $0.sortOrder < $1.sortOrder }
    }

    func upsert(_ pot: PotPiece) -> String? {
        var clean = pot
        clean.name = clean.name.trimmingCharacters(in: .whitespacesAndNewlines)
        clean.notes = clean.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.name.isEmpty {
            return "Name the pot so you can tell pieces apart."
        }
        if clean.name.count > 40 {
            return "Keep the name to 40 characters."
        }
        if clean.notes.count > 240 {
            return "Keep the note to 240 characters."
        }
        if clean.wetAcross < 0.5 || clean.wetAcross > 40 || clean.wetHeight < 0.5 || clean.wetHeight > 40 {
            return "Wet width and height must be between 0.5 and 40 inches."
        }
        if clean.shrinkPercent < 1 || clean.shrinkPercent > 25 {
            return "Shrinkage must be between 1 and 25 percent."
        }
        clean.wetAcross = round2(clean.wetAcross)
        clean.wetHeight = round2(clean.wetHeight)
        clean.shrinkPercent = round2(clean.shrinkPercent)
        if let index = pots.firstIndex(where: { $0.id == clean.id }) {
            var copy = pots
            copy[index] = clean
            pots = copy
        } else {
            clean.sortOrder = (pots.map(\.sortOrder).max() ?? -1) + 1
            pots.append(clean)
        }
        save()
        return nil
    }

    func delete(id: UUID) {
        pots.removeAll { $0.id == id }
        save()
    }

    func clearAll() {
        pots = []
        startupNote = nil
        save()
    }

    private func round2(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            pots = []
            save()
            return
        }
        do {
            let data = try Data(contentsOf: fileURL)
            let snapshot = try JSONDecoder().decode(PotSnapshot.self, from: data)
            guard snapshot.formatVersion == 1 else {
                startupNote = "This pot file used an unknown format, so it was reset to empty."
                pots = []
                save()
                return
            }
            pots = snapshot.pots.sorted { $0.sortOrder < $1.sortOrder }
        } catch {
            startupNote = "The local pot file could not be read. Starting empty."
            pots = []
            save()
        }
    }

    private func save() {
        let snapshot = PotSnapshot(formatVersion: 1, pots: pots)
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(snapshot)
            try data.write(to: fileURL, options: [.atomic])
            persistError = nil
        } catch {
            persistError = "Could not save the pot file on this iPhone. Try again."
        }
    }

    private static func storageURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let folder = base.appendingPathComponent("Pvaunkread", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("pots.json")
    }
}

struct PotSnapshot: Codable {
    var formatVersion: Int
    var pots: [PotPiece]
}
