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
    static let hostOrigin = URL(string: AppLinks.hostOrigin)!

    private let session: URLSession

    init() {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 15
        cfg.timeoutIntervalForResource = 20
        cfg.urlCache = nil
        self.session = URLSession(configuration: cfg)
    }

    func fetchGuides() async throws -> [PracticeGuide] {
        let url = Self.hostOrigin.appendingPathComponent("v1/tempo/guides")
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        return try JSONDecoder().decode(PracticeGuidesResponse.self, from: data).guides
    }

    func syncTunes(_ tunes: [TunePiece]) async throws -> PracticeSyncReceipt {
        let url = Self.hostOrigin.appendingPathComponent("v1/tempo/sync")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        let items = tunes.map { ["id": $0.id.uuidString, "bpm": $0.bpm] }
        req.httpBody = try JSONSerialization.data(withJSONObject: ["items": items])
        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        return try JSONDecoder().decode(PracticeSyncReceipt.self, from: data)
    }

    func verifyPass(_ code: String) async throws -> PracticePassResult {
        let url = Self.hostOrigin.appendingPathComponent("v1/tempo/pass/verify")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["passCode": code.trimmingCharacters(in: .whitespacesAndNewlines)])
        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        return try JSONDecoder().decode(PracticePassResult.self, from: data)
    }

    private func ensureOK(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }
}
