import Foundation

struct TimberGuide: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let species: String
    let shrinkageNote: String
    let notes: String
}

struct TimberGuidesResponse: Codable {
    let ok: Bool
    let studio: String
    let guides: [TimberGuide]
}

struct TimberSyncReceipt: Codable, Equatable {
    let ok: Bool
    let snapshotId: String
    let syncedAt: String
    let itemCount: Int
    let summary: String
}

struct TimberPassResult: Codable, Equatable {
    let ok: Bool
    let valid: Bool
    let code: String
    let title: String?
    let note: String
}

final class TimberCloudService {
    static let shared = TimberCloudService()
    static let hostOrigin = URL(string: AppLinks.hostOrigin)!

    private let session: URLSession

    init() {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 15
        cfg.timeoutIntervalForResource = 20
        cfg.urlCache = nil
        self.session = URLSession(configuration: cfg)
    }

    func fetchGuides() async throws -> [TimberGuide] {
        let url = Self.hostOrigin.appendingPathComponent("v1/timber/guides")
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        return try JSONDecoder().decode(TimberGuidesResponse.self, from: data).guides
    }

    func syncBoards(_ boards: [BoardPiece]) async throws -> TimberSyncReceipt {
        let url = Self.hostOrigin.appendingPathComponent("v1/timber/sync")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        let items = boards.map { ["id": $0.id.uuidString, "count": $0.count] }
        req.httpBody = try JSONSerialization.data(withJSONObject: ["items": items])
        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        return try JSONDecoder().decode(TimberSyncReceipt.self, from: data)
    }

    func verifyPass(_ code: String) async throws -> TimberPassResult {
        let url = Self.hostOrigin.appendingPathComponent("v1/timber/pass/verify")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["passCode": code.trimmingCharacters(in: .whitespacesAndNewlines)])
        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        return try JSONDecoder().decode(TimberPassResult.self, from: data)
    }

    private func ensureOK(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }
}
