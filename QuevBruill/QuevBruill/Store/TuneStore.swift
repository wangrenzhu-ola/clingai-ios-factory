import Combine
import Foundation

final class TuneStore: ObservableObject {
    @Published var tunes: [TunePiece] = []
    @Published var startupNote: String?
    @Published var persistError: String?

    private let fileURL: URL

    init() {
        fileURL = TuneStore.storageURL()
        load()
    }

    func tune(id: UUID) -> TunePiece? {
        tunes.first { $0.id == id }
    }

    func sortedTunes() -> [TunePiece] {
        tunes.sorted { $0.sortOrder < $1.sortOrder }
    }

    func upsert(_ tune: TunePiece) -> String? {
        var clean = tune
        clean.name = clean.name.trimmingCharacters(in: .whitespacesAndNewlines)
        clean.notes = clean.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.name.isEmpty {
            return "Name the tune so you can tell pieces apart."
        }
        if clean.name.count > 40 {
            return "Keep the name to 40 characters."
        }
        if clean.notes.count > 240 {
            return "Keep the note to 240 characters."
        }
        if clean.bpm < 30 || clean.bpm > 240 {
            return "Tempo must be between 30 and 240 beats per minute."
        }
        if clean.beatsPerBar < 2 || clean.beatsPerBar > 12 {
            return "Beats per bar must be between 2 and 12."
        }
        if clean.bars < 1 || clean.bars > 500 {
            return "Bar count must be between 1 and 500."
        }
        clean.bpm = (clean.bpm * 10).rounded() / 10
        if let index = tunes.firstIndex(where: { $0.id == clean.id }) {
            var copy = tunes
            copy[index] = clean
            tunes = copy
        } else {
            clean.sortOrder = (tunes.map(\.sortOrder).max() ?? -1) + 1
            tunes.append(clean)
        }
        save()
        return nil
    }

    func delete(id: UUID) {
        tunes.removeAll { $0.id == id }
        save()
    }

    func clearAll() {
        tunes = []
        startupNote = nil
        save()
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            tunes = []
            save()
            return
        }
        do {
            let data = try Data(contentsOf: fileURL)
            let snapshot = try JSONDecoder().decode(TuneSnapshot.self, from: data)
            guard snapshot.formatVersion == 1 else {
                startupNote = "This tune file used an unknown format, so it was reset to empty."
                tunes = []
                save()
                return
            }
            tunes = snapshot.tunes.sorted { $0.sortOrder < $1.sortOrder }
        } catch {
            startupNote = "The local tune file could not be read. Starting empty."
            tunes = []
            save()
        }
    }

    private func save() {
        let snapshot = TuneSnapshot(formatVersion: 1, tunes: tunes)
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(snapshot)
            try data.write(to: fileURL, options: [.atomic])
            persistError = nil
        } catch {
            persistError = "Could not save the tune file on this iPhone. Try again."
        }
    }

    private static func storageURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let folder = base.appendingPathComponent("QuevBruill", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("tunes.json")
    }
}

struct TuneSnapshot: Codable {
    var formatVersion: Int
    var tunes: [TunePiece]
}
