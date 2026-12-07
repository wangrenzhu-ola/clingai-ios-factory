import Foundation

struct ZNRoomGuide: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let rule: String
    let clearanceIn: String
    let notes: String
}

struct ZNRoomGuidesResponse: Codable {
    let ok: Bool
    let studio: String
    let guides: [ZNRoomGuide]
}

struct ZNRoomSyncReceipt: Codable, Equatable {
    let ok: Bool
    let snapshotId: String
    let syncedAt: String
    let itemCount: Int
    let summary: String
}

struct ZNRoomPassResult: Codable, Equatable {
    let ok: Bool
    let valid: Bool
    let code: String
    let title: String?
    let note: String
}

final class ZNRoomCloudService {
    static let shared = ZNRoomCloudService()
    static let hostOrigin = URL(string: ZNAppLinks.hostOrigin)!

    private let session: URLSession

    init() {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 15
        cfg.timeoutIntervalForResource = 20
        cfg.urlCache = nil
        self.session = URLSession(configuration: cfg)
    }

    func fetchGuides() async throws -> [ZNRoomGuide] {
        let url = Self.hostOrigin.appendingPathComponent("v1/room/guides")
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        return try JSONDecoder().decode(ZNRoomGuidesResponse.self, from: data).guides
    }

    func syncInventory(roomCount: Int, pieceCount: Int) async throws -> ZNRoomSyncReceipt {
        let url = Self.hostOrigin.appendingPathComponent("v1/room/sync")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        let items = (0..<pieceCount).map { ["idx": $0, "rooms": roomCount] }
        req.httpBody = try JSONSerialization.data(withJSONObject: ["items": items])
        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        return try JSONDecoder().decode(ZNRoomSyncReceipt.self, from: data)
    }

    func verifyPass(_ code: String) async throws -> ZNRoomPassResult {
        let url = Self.hostOrigin.appendingPathComponent("v1/room/pass/verify")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["passCode": code.trimmingCharacters(in: .whitespacesAndNewlines)])
        let (data, response) = try await session.data(for: req)
        try ensureOK(response)
        return try JSONDecoder().decode(ZNRoomPassResult.self, from: data)
    }

    private func ensureOK(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }
}
