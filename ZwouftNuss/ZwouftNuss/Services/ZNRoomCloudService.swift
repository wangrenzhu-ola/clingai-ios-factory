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

private enum ZNRoomCatalogEndpoint {
    case guides
    case syncSnapshot
    case verifyPass

    var relativePath: String {
        switch self {
        case .guides: return "v1/room/guides"
        case .syncSnapshot: return "v1/room/sync"
        case .verifyPass: return "v1/room/pass/verify"
        }
    }

    var httpVerb: String {
        switch self {
        case .guides: return "GET"
        case .syncSnapshot, .verifyPass: return "POST"
        }
    }
}

private struct ZNInventoryRowPayload: Encodable {
    let idx: Int
    let rooms: Int
}

private struct ZNInventorySyncPayload: Encodable {
    let items: [ZNInventoryRowPayload]
}

private struct ZNWorkshopPassPayload: Encodable {
    let passCode: String
}

final class ZNRoomCloudService {
    static let shared = ZNRoomCloudService()
    private static let baseEndpoint = URL(string: ZNAppLinks.hostOrigin)!

    private let httpSession: URLSession
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 20
        config.urlCache = nil
        self.httpSession = URLSession(configuration: config)
    }

    func loadReferenceGuides() async throws -> [ZNRoomGuide] {
        let envelope: ZNRoomGuidesResponse = try await execute(.guides, bodyData: nil)
        return envelope.guides
    }

    func uploadCatalogCounts(rooms: Int, pieces: Int) async throws -> ZNRoomSyncReceipt {
        let rows = (0..<max(0, pieces)).map { ZNInventoryRowPayload(idx: $0, rooms: rooms) }
        let serialized = try encoder.encode(ZNInventorySyncPayload(items: rows))
        return try await execute(.syncSnapshot, bodyData: serialized)
    }

    func checkWorkshopPass(code: String) async throws -> ZNRoomPassResult {
        let sanitized = code.trimmingCharacters(in: .whitespacesAndNewlines)
        let serialized = try encoder.encode(ZNWorkshopPassPayload(passCode: sanitized))
        return try await execute(.verifyPass, bodyData: serialized)
    }

    private func execute<Decoded: Decodable>(_ endpoint: ZNRoomCatalogEndpoint, bodyData: Data?) async throws -> Decoded {
        let target = Self.baseEndpoint.appendingPathComponent(endpoint.relativePath)
        var request = URLRequest(url: target)
        request.httpMethod = endpoint.httpVerb
        if let bodyData {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("no-store", forHTTPHeaderField: "Cache-Control")
            request.httpBody = bodyData
        } else {
            request.setValue("application/json", forHTTPHeaderField: "Accept")
        }
        let (responseBytes, rawResponse) = try await httpSession.data(for: request)
        guard let httpStatus = (rawResponse as? HTTPURLResponse)?.statusCode,
              (200...299).contains(httpStatus) else {
            throw URLError(.badServerResponse)
        }
        return try decoder.decode(Decoded.self, from: responseBytes)
    }
}
