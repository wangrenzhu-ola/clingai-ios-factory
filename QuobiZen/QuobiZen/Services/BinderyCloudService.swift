import Foundation

struct BinderyGuide: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let sewingStyle: String
    let recommendedFold: String
    let threadWeight: String
    let boardGapHint: String
    let notes: String
}

struct BinderyGuidesResponse: Codable {
    let ok: Bool
    let studio: String
    let updatedAt: String
    let guides: [BinderyGuide]
}

struct BinderySyncReceipt: Codable, Equatable {
    let ok: Bool
    let snapshotId: String
    let syncedAt: String
    let totalCount: Int
    let planningCount: Int
    let sewingCount: Int
    let totalSheets: Int
    let summary: String
}

struct BinderyWorkshopPassResult: Codable, Equatable {
    let ok: Bool
    let valid: Bool
    let code: String
    let workshopTitle: String?
    let bindingNote: String?
    let clothFormula: String?
    let message: String
}

final class BinderyCloudService {
    static let shared = BinderyCloudService()
    static let hostOrigin = URL(string: "https://quobizen.com")!

    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 20
        config.urlCache = nil
        self.session = URLSession(configuration: config)
    }

    func fetchGuides() async throws -> [BinderyGuide] {
        let url = Self.hostOrigin.appendingPathComponent("v1/bindery/guides")
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        let decoded = try JSONDecoder().decode(BinderyGuidesResponse.self, from: data)
        return decoded.guides
    }

    func syncBooks(_ books: [BoundBook]) async throws -> BinderySyncReceipt {
        let url = Self.hostOrigin.appendingPathComponent("v1/bindery/sync")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("no-store", forHTTPHeaderField: "Cache-Control")

        let booksPayload: [[String: Any]] = books.map { book in
            [
                "id": book.id.uuidString,
                "name": book.name,
                "folds": book.folds,
                "sheetsPerSignature": book.sheetsPerSignature,
                "signatureCount": book.signatureCount,
                "status": book.status.rawValue,
            ]
        }
        let body: [String: Any] = [
            "deviceTag": "quobizen-iphone",
            "books": booksPayload,
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        return try JSONDecoder().decode(BinderySyncReceipt.self, from: data)
    }

    func verifyWorkshopPass(_ code: String) async throws -> BinderyWorkshopPassResult {
        let url = Self.hostOrigin.appendingPathComponent("v1/bindery/workshop-pass/verify")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        let payload = ["passCode": code.trimmingCharacters(in: .whitespacesAndNewlines)]
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        return try JSONDecoder().decode(BinderyWorkshopPassResult.self, from: data)
    }

    private func ensureOK(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }
}
