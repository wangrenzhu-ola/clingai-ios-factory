import Foundation

struct KilnGuide: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let cone: String
    let peakTempF: Int
    let peakTempC: Int
    let holdMinutes: Int
    let shrinkageHint: String
    let glazePairing: String
    let notes: String
}

struct KilnGuidesResponse: Codable {
    let ok: Bool
    let studio: String
    let updatedAt: String
    let guides: [KilnGuide]
}

struct KilnSyncReceipt: Codable, Equatable {
    let ok: Bool
    let snapshotId: String
    let syncedAt: String
    let totalCount: Int
    let greenCount: Int
    let firedCount: Int
    let averageShrinkage: Double
    let summary: String
}

struct WorkshopPassResult: Codable, Equatable {
    let ok: Bool
    let valid: Bool
    let code: String
    let workshopTitle: String?
    let firingNote: String?
    let bonusRecipe: String?
    let message: String
}

final class KilnCloudService {
    static let shared = KilnCloudService()
    static let hostOrigin = URL(string: "https://pvaunkread.com")!

    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 20
        config.urlCache = nil
        self.session = URLSession(configuration: config)
    }

    func fetchGuides() async throws -> [KilnGuide] {
        let url = Self.hostOrigin.appendingPathComponent("v1/kiln/guides")
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        let decoded = try JSONDecoder().decode(KilnGuidesResponse.self, from: data)
        return decoded.guides
    }

    func syncPots(_ pots: [PotPiece]) async throws -> KilnSyncReceipt {
        let url = Self.hostOrigin.appendingPathComponent("v1/kiln/sync")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("no-store", forHTTPHeaderField: "Cache-Control")

        let piecesPayload: [[String: Any]] = pots.map { pot in
            [
                "id": pot.id.uuidString,
                "name": pot.name,
                "wetAcross": pot.wetAcross,
                "wetHeight": pot.wetHeight,
                "shrinkPercent": pot.shrinkPercent,
                "status": pot.status.rawValue,
            ]
        }
        let body: [String: Any] = [
            "deviceTag": "pvaunkread-iphone",
            "pieces": piecesPayload,
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        return try JSONDecoder().decode(KilnSyncReceipt.self, from: data)
    }

    func verifyWorkshopPass(_ code: String) async throws -> WorkshopPassResult {
        let url = Self.hostOrigin.appendingPathComponent("v1/kiln/studio-pass/verify")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        let payload = ["passCode": code.trimmingCharacters(in: .whitespacesAndNewlines)]
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        return try JSONDecoder().decode(WorkshopPassResult.self, from: data)
    }

    private func ensureOK(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }
}
