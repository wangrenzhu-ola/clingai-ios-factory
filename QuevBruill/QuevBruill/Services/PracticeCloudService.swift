import Foundation

struct PracticeGuide: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let rangeBpm: String
    let feel: String
    let notes: String
}

struct PracticeGuidesResponse: Codable {
    let ok: Bool
    let studio: String
    let guides: [PracticeGuide]
}

struct PracticeSyncReceipt: Codable, Equatable {
    let ok: Bool
    let snapshotId: String
    let syncedAt: String
    let itemCount: Int
    let summary: String
}

struct PracticePassResult: Codable, Equatable {
    let ok: Bool
    let valid: Bool
    let code: String
    let title: String?
    let note: String
}

final class PracticeCloudService {
    static let shared = PracticeCloudService()
    static let serviceOrigin = URL(string: QBLinks.hostOrigin)!

    private let transport: URLSession
    private let jsonDecoder = JSONDecoder()

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 20
        config.urlCache = nil
        self.transport = URLSession(configuration: config)
    }

    func fetchGuides() async throws -> [PracticeGuide] {
        let envelope: PracticeGuidesResponse = try await requestJSON(
            relativePath: "v1/tempo/guides",
            verb: "GET",
            bodyObject: nil
        )
        return envelope.guides
    }

    func syncTunes(_ entries: [TunePiece]) async throws -> PracticeSyncReceipt {
        let rows: [[String: Any]] = entries.map { piece in
            ["id": piece.id.uuidString, "bpm": piece.bpm]
        }
        return try await requestJSON(
            relativePath: "v1/tempo/sync",
            verb: "POST",
            bodyObject: ["items": rows]
        )
    }

    func verifyPass(_ rawCode: String) async throws -> PracticePassResult {
        let cleaned = rawCode.trimmingCharacters(in: .whitespacesAndNewlines)
        return try await requestJSON(
            relativePath: "v1/tempo/pass/verify",
            verb: "POST",
            bodyObject: ["passCode": cleaned]
        )
    }

    private func requestJSON<Model: Decodable>(
        relativePath: String,
        verb: String,
        bodyObject: [String: Any]?
    ) async throws -> Model {
        let endpoint = Self.serviceOrigin.appendingPathComponent(relativePath)
        var httpReq = URLRequest(url: endpoint)
        httpReq.httpMethod = verb
        if let bodyObject {
            httpReq.setValue("application/json", forHTTPHeaderField: "Content-Type")
            httpReq.setValue("no-store", forHTTPHeaderField: "Cache-Control")
            httpReq.httpBody = try JSONSerialization.data(withJSONObject: bodyObject)
        } else {
            httpReq.setValue("application/json", forHTTPHeaderField: "Accept")
        }
        let (payload, netResponse) = try await transport.data(for: httpReq)
        guard let statusResp = netResponse as? HTTPURLResponse,
              (200..<300).contains(statusResp.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try jsonDecoder.decode(Model.self, from: payload)
    }
}
