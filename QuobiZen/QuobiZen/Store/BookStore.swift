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
        if !FileManager.default.fileExists(atPath: fileURL.path) {
            books = Self.defaultStarterBooks()
            save()
            return
        }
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

    private static func defaultStarterBooks() -> [BoundBook] {
        [
            BoundBook(
                id: UUID(),
                name: "Expedition Field Log",
                sheetWidth: 17,
                sheetHeight: 11,
                folds: 3,
                sheetsPerSignature: 6,
                signatureCount: 2,
                caliper: 0.004,
                overhang: 0.125,
                turnIn: 0.75,
                notes: "Heavy waxed canvas cover with exposed Coptic linen thread.",
                status: .sewing,
                sortOrder: 1
            ),
            BoundBook(
                id: UUID(),
                name: "Grid Ledger",
                sheetWidth: 17,
                sheetHeight: 11,
                folds: 3,
                sheetsPerSignature: 6,
                signatureCount: 2,
                caliper: 0.004,
                overhang: 0.125,
                turnIn: 0.75,
                notes: "Debossed slate grid canvas with yellow spine cord.",
                status: .sewing,
                sortOrder: 2
            ),
            BoundBook(
                id: UUID(),
                name: "Denim Octavo",
                sheetWidth: 17,
                sheetHeight: 11,
                folds: 2,
                sheetsPerSignature: 4,
                signatureCount: 4,
                caliper: 0.005,
                overhang: 0.125,
                turnIn: 0.75,
                notes: "Heavy indigo canvas with signal-orange kettle stitching.",
                status: .planning,
                sortOrder: 3
            ),
            BoundBook(
                id: UUID(),
                name: "Workshop Field Sketch",
                sheetWidth: 18,
                sheetHeight: 12,
                folds: 2,
                sheetsPerSignature: 5,
                signatureCount: 6,
                caliper: 0.006,
                overhang: 0.15,
                turnIn: 0.75,
                notes: "140 lb cold-press cotton signatures sewn on 3 linen tapes for studio sketching.",
                status: .sewing,
                sortOrder: 4
            ),
            BoundBook(
                id: UUID(),
                name: "Studio Slate Almanac",
                sheetWidth: 22,
                sheetHeight: 15,
                folds: 3,
                sheetsPerSignature: 4,
                signatureCount: 8,
                caliper: 0.0035,
                overhang: 0.125,
                turnIn: 0.875,
                notes: "Full-sheet archival text stock with rounded spine liner and slate buckram case.",
                status: .planning,
                sortOrder: 5
            ),
            BoundBook(
                id: UUID(),
                name: "Indigo Folio Atlas",
                sheetWidth: 19,
                sheetHeight: 13,
                folds: 1,
                sheetsPerSignature: 8,
                signatureCount: 4,
                caliper: 0.007,
                overhang: 0.1875,
                turnIn: 1.0,
                notes: "Single-fold folio plates with wide board square and deep 1-inch cloth turn-in.",
                status: .sewing,
                sortOrder: 6
            ),
            BoundBook(
                id: UUID(),
                name: "Pocket Orange Zine",
                sheetWidth: 11,
                sheetHeight: 8.5,
                folds: 2,
                sheetsPerSignature: 4,
                signatureCount: 3,
                caliper: 0.0045,
                overhang: 0.125,
                turnIn: 0.625,
                notes: "Compact US Letter quarto pocket edition with waxed orange linen thread.",
                status: .planning,
                sortOrder: 7
            )
        ]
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
