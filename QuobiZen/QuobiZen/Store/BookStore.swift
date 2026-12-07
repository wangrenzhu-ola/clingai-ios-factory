import Foundation

struct BookFile: Codable {
    var formatVersion: Int
    var books: [BoundBook]
}

final class BookStore: ObservableObject {
    @Published var books: [BoundBook] = []
    @Published var startupNote: String?
    @Published var persistError: String?

    private let fileURL: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = base.appendingPathComponent("QuobiZen", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        fileURL = folder.appendingPathComponent("books.json")
        let legacyFile = base.appendingPathComponent("ShouFro", isDirectory: true).appendingPathComponent("books.json")
        if !FileManager.default.fileExists(atPath: fileURL.path),
           FileManager.default.fileExists(atPath: legacyFile.path) {
            try? FileManager.default.copyItem(at: legacyFile, to: fileURL)
        }
        load()
    }

    func add(_ book: BoundBook) {
        var stored = book
        stored.sortOrder = (books.map(\.sortOrder).max() ?? 0) + 1
        books.append(stored)
        save()
    }

    func update(_ book: BoundBook) {
        guard let index = books.firstIndex(where: { $0.id == book.id }) else { return }
        books[index] = book
        save()
    }

    func delete(_ book: BoundBook) {
        books.removeAll { $0.id == book.id }
        save()
    }

    func clearAll() {
        books = []
        save()
    }

    func validate(name: String, notes: String, sheetWidth: Double, sheetHeight: Double, folds: Int, sheetsPerSignature: Int, signatureCount: Int, caliper: Double, overhang: Double, turnIn: Double) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count < 1 || trimmed.count > 40 {
            return "The book name needs 1 to 40 characters."
        }
        if notes.count > 240 {
            return "Notes can be at most 240 characters."
        }
        if sheetWidth < 4 || sheetWidth > 36 || sheetHeight < 4 || sheetHeight > 36 {
            return "Each side of the sheet must be from 4 to 36 inches."
        }
        if folds < 1 || folds > 3 {
            return "Use 1, 2, or 3 folds."
        }
        if sheetsPerSignature < 2 || sheetsPerSignature > 16 {
            return "Sheets in one signature must be from 2 to 16."
        }
        if signatureCount < 1 || signatureCount > 40 {
            return "The signature count must be from 1 to 40."
        }
        if caliper < 0.001 || caliper > 0.02 {
            return "Paper thickness must be from 0.001 to 0.02 inches."
        }
        if overhang < 0 || overhang > 0.5 {
            return "The board overhang must be from 0 to 0.5 inches."
        }
        if turnIn < 0.25 || turnIn > 1.5 {
            return "The cloth turn-in must be from 0.25 to 1.5 inches."
        }
        return nil
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            let file = try JSONDecoder().decode(BookFile.self, from: data)
            if file.formatVersion != 1 {
                books = []
                startupNote = "The saved book file used an unknown version, so QuobiZen started empty."
                return
            }
            books = file.books.sorted { $0.sortOrder < $1.sortOrder }
        } catch {
            books = []
            startupNote = "The saved book file could not be read, so QuobiZen started empty."
        }
    }

    private func save() {
        let file = BookFile(formatVersion: 1, books: books.sorted { $0.sortOrder < $1.sortOrder })
        do {
            let data = try JSONEncoder.pretty.encode(file)
            try data.write(to: fileURL, options: .atomic)
            persistError = nil
        } catch {
            persistError = "The book file could not be saved on this iPhone."
        }
    }
}

private extension JSONEncoder {
    static var pretty: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}
