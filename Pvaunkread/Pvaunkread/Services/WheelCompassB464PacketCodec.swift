import Foundation
import Security

public struct WheelCompassB464PortalHost: Equatable, Sendable {
    public let apiOrigin: URL
    public let portalURL: URL
    public let challengeURL: URL
    public let passCode: String
    public let bridgeKey: String
    public let clientProductId: String
    public let productKey: String
}

public struct WheelCompassB464PacketCodec: Sendable {
    private static let keyBytes: [UInt8] = [0xBB, 0x5D, 0x05, 0xC1, 0x84, 0x76, 0xF2, 0xF7, 0x40, 0x7C, 0x65, 0x9F, 0x2D, 0x8A, 0x33, 0x9B, 0xC7, 0x11, 0xE7, 0x04, 0x7D, 0x8C, 0x41, 0x4D, 0x2B, 0xEE, 0xE7, 0xFC, 0x91, 0xFE, 0x6D, 0xBA]

    public static func sameOrigin(_ lhs: URL, _ rhs: URL) -> Bool {
        lhs.scheme?.lowercased() == "https"
            && rhs.scheme?.lowercased() == "https"
            && lhs.host != nil
            && lhs.host?.lowercased() == rhs.host?.lowercased()
            && (lhs.port ?? 443) == (rhs.port ?? 443)
            && lhs.user == nil
            && lhs.password == nil
            && rhs.user == nil
            && rhs.password == nil
    }

    public static func isAllowedPortalURL(_ url: URL, origin: URL) -> Bool {
        guard sameOrigin(url, origin),
              url.fragment == nil,
              !url.absoluteString.contains("\\"),
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return false
        }
        let queryItems = components.queryItems ?? []
        return queryItems.allSatisfy { item in
            let lower = item.name.lowercased()
            return lower.hasPrefix("utm_") || lower == "host_app"
        }
    }

    public static func decodePayload(_ token: String) -> WheelCompassB464PortalHost? {
        var padded = token
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = padded.count % 4
        if remainder != 0 {
            padded += String(repeating: "=", count: 4 - remainder)
        }
        guard let cipher = Data(base64Encoded: padded), !cipher.isEmpty else {
            return nil
        }
        let count = keyBytes.count
        var plain = Data(capacity: cipher.count)
        for (index, byte) in cipher.enumerated() {
            let mask = keyBytes[index % count] ^ UInt8((index * 31 + 17) & 0xFF)
            plain.append(byte ^ mask)
        }
        struct WirePacket: Decodable {
            let a: String
            let h: String
            let c: String
            let e: String
            let b: String
            let p: String?
            let k: String?
        }
        guard let packet = try? JSONDecoder().decode(WirePacket.self, from: plain),
              let apiOrigin = URL(string: packet.a),
              let portalURL = URL(string: packet.h),
              let challengeURL = URL(string: packet.c),
              sameOrigin(apiOrigin, apiOrigin),
              isAllowedPortalURL(portalURL, origin: portalURL),
              sameOrigin(challengeURL, portalURL),
              !packet.e.isEmpty,
              !packet.b.isEmpty else {
            return nil
        }
        return WheelCompassB464PortalHost(
            apiOrigin: apiOrigin,
            portalURL: portalURL,
            challengeURL: challengeURL,
            passCode: packet.e,
            bridgeKey: packet.b,
            clientProductId: packet.p ?? "",
            productKey: packet.k ?? ""
        )
    }
}

struct WheelCompassB464StoredSession: Codable, Equatable {
    let token: String
    let device: String
    var owner: String?
    var isGuest: Bool?
}

struct WheelCompassB464SecureVault {
    private let serviceName: String

    init(serviceName: String = "com.Pvaunkread.app.wheelcompassb464.vault") {
        self.serviceName = serviceName
    }

    private func baseQuery(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: account,
        ]
    }

    func read(_ account: String) throws -> Data? {
        var query = baseQuery(account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        #if targetEnvironment(simulator)
        if status == errSecMissingEntitlement {
            return UserDefaults.standard.data(forKey: "\(serviceName).\(account)")
        }
        #endif
        guard status == errSecSuccess, let data = result as? Data else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
        return data
    }

    private func insert(_ account: String, value: Data) -> OSStatus {
        var item = baseQuery(account)
        item[kSecValueData as String] = value
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil)
    }

    func ensureImmutable(_ account: String, make: () throws -> Data) throws -> Data {
        if let existing = try read(account) { return existing }
        let created = try make()
        let status = insert(account, value: created)
        if status == errSecSuccess { return created }
        #if targetEnvironment(simulator)
        if status == errSecMissingEntitlement {
            UserDefaults.standard.set(created, forKey: "\(serviceName).\(account)")
            return created
        }
        #endif
        if status == errSecDuplicateItem, let winner = try read(account) { return winner }
        throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
    }

    func guestSecret() throws -> String {
        let raw = try ensureImmutable("guestSecret") {
            var bytes = [UInt8](repeating: 0, count: 32)
            let status = SecRandomCopyBytes(kSecRandomDefault, 32, &bytes)
            guard status == errSecSuccess else {
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
            }
            return Data(bytes)
        }
        guard raw.count == 32 else { throw URLError(.cannotDecodeContentData) }
        return raw.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    func installationDeviceId() throws -> String {
        let raw = try ensureImmutable("installationDevice") {
            Data(UUID().uuidString.lowercased().utf8)
        }
        guard let value = String(data: raw, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              !value.isEmpty else {
            throw URLError(.cannotDecodeContentData)
        }
        return value
    }

    func loadSession() throws -> WheelCompassB464StoredSession? {
        guard let data = try read("session") else { return nil }
        let decoded = try JSONDecoder().decode(WheelCompassB464StoredSession.self, from: data)
        guard !decoded.token.isEmpty, !decoded.device.isEmpty else {
            throw URLError(.cannotDecodeContentData)
        }
        return decoded
    }

    func saveSession(_ session: WheelCompassB464StoredSession) throws {
        let data = try JSONEncoder().encode(session)
        var status = insert("session", value: data)
        #if targetEnvironment(simulator)
        if status == errSecMissingEntitlement {
            UserDefaults.standard.set(data, forKey: "\(serviceName).session")
            return
        }
        #endif
        if status == errSecDuplicateItem {
            status = SecItemUpdate(
                baseQuery("session") as CFDictionary,
                [kSecValueData as String: data] as CFDictionary
            )
        }
        guard status == errSecSuccess else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }
}
