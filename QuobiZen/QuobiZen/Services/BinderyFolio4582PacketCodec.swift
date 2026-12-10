import Foundation
import Security

public struct BinderyFolio4582PortalHost: Equatable, Sendable {
    public let apiOrigin: URL
    public let portalURL: URL
    public let challengeURL: URL
    public let passCode: String
    public let bridgeKey: String
    public let clientProductId: String
    public let productKey: String
}

private struct BinderyFolio4582CipherPacket: Decodable {
    let a: String
    let h: String
    let c: String
    let e: String
    let b: String
    let p: String?
    let k: String?
}

public struct BinderyFolio4582PacketCodec: Sendable {
    private static let xorTable: [UInt8] = [
        0x36, 0xC5, 0x00, 0x9E, 0x6D, 0x30, 0x74, 0x61,
        0x3B, 0x5D, 0x86, 0x82, 0x49, 0xE8, 0x53, 0x59,
        0x42, 0x88, 0x9A, 0x36, 0x5F, 0xA4, 0x32, 0x44,
        0x71, 0xF1, 0x40, 0xA8, 0x90, 0x1F, 0x07, 0xBA
    ]

    public static func sameOrigin(_ first: URL, _ second: URL) -> Bool {
        let schemesMatch = first.scheme?.caseInsensitiveCompare("https") == .orderedSame
            && second.scheme?.caseInsensitiveCompare("https") == .orderedSame
        guard schemesMatch,
              first.user == nil, first.password == nil,
              second.user == nil, second.password == nil,
              let leftHost = first.host?.lowercased(),
              let rightHost = second.host?.lowercased() else {
            return false
        }
        return leftHost == rightHost && (first.port ?? 443) == (second.port ?? 443)
    }

    public static func isAllowedPortalURL(_ candidate: URL, origin: URL) -> Bool {
        guard sameOrigin(candidate, origin),
              candidate.fragment == nil,
              !candidate.absoluteString.contains("\\"),
              let parsed = URLComponents(url: candidate, resolvingAgainstBaseURL: false) else {
            return false
        }
        for item in parsed.queryItems ?? [] {
            let key = item.name.lowercased()
            if !(key == "host_app" || key.hasPrefix("utm_")) {
                return false
            }
        }
        return true
    }

    private static func decodeBase64URL(_ encoded: String) -> Data? {
        var standard = encoded
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let mod = standard.count % 4
        if mod > 0 {
            standard.append(contentsOf: repeatElement("=", count: 4 - mod))
        }
        guard let decoded = Data(base64Encoded: standard), !decoded.isEmpty else {
            return nil
        }
        return decoded
    }

    private static func unmaskBytes(_ cipherData: Data) -> Data {
        let modulus = xorTable.count
        let plainBytes: [UInt8] = cipherData.indices.map { offset in
            let salt = UInt8((offset * 31 + 17) & 0xFF)
            let padByte = xorTable[offset % modulus] ^ salt
            return cipherData[offset] ^ padByte
        }
        return Data(plainBytes)
    }

    public static func decodePayload(_ token: String) -> BinderyFolio4582PortalHost? {
        guard let rawCipher = decodeBase64URL(token) else { return nil }
        let plainJSON = unmaskBytes(rawCipher)
        guard let decoded = try? JSONDecoder().decode(BinderyFolio4582CipherPacket.self, from: plainJSON),
              !decoded.e.isEmpty,
              !decoded.b.isEmpty,
              let apiEndpoint = URL(string: decoded.a),
              let webEntry = URL(string: decoded.h),
              let verifyEntry = URL(string: decoded.c),
              sameOrigin(apiEndpoint, apiEndpoint),
              isAllowedPortalURL(webEntry, origin: webEntry),
              sameOrigin(verifyEntry, webEntry) else {
            return nil
        }
        return BinderyFolio4582PortalHost(
            apiOrigin: apiEndpoint,
            portalURL: webEntry,
            challengeURL: verifyEntry,
            passCode: decoded.e,
            bridgeKey: decoded.b,
            clientProductId: decoded.p ?? "",
            productKey: decoded.k ?? ""
        )
    }
}

struct BinderyFolio4582StoredSession: Codable, Equatable {
    let token: String
    let device: String
    var owner: String?
    var isGuest: Bool?
}

struct BinderyFolio4582SecureVault {
    private enum VaultSlot: String {
        case guestSecret
        case installationDevice
        case session
    }

    private let namespace: String

    init(serviceName: String = "com.QuobiZen.app.binderyfolio4582.vault") {
        self.namespace = serviceName
    }

    private func slotQuery(for slot: VaultSlot) -> [String: Any] {
        [
            String(kSecClass): kSecClassGenericPassword,
            String(kSecAttrService): namespace,
            String(kSecAttrAccount): slot.rawValue,
        ]
    }

    private func fallbackKey(for slot: VaultSlot) -> String {
        "\(namespace).\(slot.rawValue)"
    }

    private func fetchSlot(_ slot: VaultSlot) throws -> Data? {
        var lookup = slotQuery(for: slot)
        lookup[String(kSecReturnData)] = true
        lookup[String(kSecMatchLimit)] = kSecMatchLimitOne
        var outRef: CFTypeRef?
        let code = SecItemCopyMatching(lookup as CFDictionary, &outRef)
        switch code {
        case errSecItemNotFound:
            return nil
        case errSecSuccess:
            guard let bytes = outRef as? Data else {
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(code))
            }
            return bytes
        default:
            #if targetEnvironment(simulator)
            if code == errSecMissingEntitlement {
                return UserDefaults.standard.data(forKey: fallbackKey(for: slot))
            }
            #endif
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(code))
        }
    }

    private func addSlot(_ slot: VaultSlot, payload: Data) -> OSStatus {
        var record = slotQuery(for: slot)
        record[String(kSecValueData)] = payload
        record[String(kSecAttrAccessible)] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(record as CFDictionary, nil)
    }

    private func getOrCreateImmutable(_ slot: VaultSlot, generator: () throws -> Data) throws -> Data {
        if let cached = try fetchSlot(slot) {
            return cached
        }
        let fresh = try generator()
        let writeCode = addSlot(slot, payload: fresh)
        switch writeCode {
        case errSecSuccess:
            return fresh
        case errSecDuplicateItem:
            if let existing = try fetchSlot(slot) {
                return existing
            }
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(writeCode))
        default:
            #if targetEnvironment(simulator)
            if writeCode == errSecMissingEntitlement {
                UserDefaults.standard.set(fresh, forKey: fallbackKey(for: slot))
                return fresh
            }
            #endif
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(writeCode))
        }
    }

    func guestSecret() throws -> String {
        let secretBytes = try getOrCreateImmutable(.guestSecret) {
            var entropy = [UInt8](repeating: 0, count: 32)
            let rngCode = SecRandomCopyBytes(kSecRandomDefault, entropy.count, &entropy)
            guard rngCode == errSecSuccess else {
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(rngCode))
            }
            return Data(entropy)
        }
        guard secretBytes.count == 32 else {
            throw URLError(.cannotDecodeContentData)
        }
        return secretBytes
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    func installationDeviceId() throws -> String {
        let idData = try getOrCreateImmutable(.installationDevice) {
            Data(UUID().uuidString.lowercased().utf8)
        }
        let parsed = String(data: idData, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        guard let normalized = parsed, !normalized.isEmpty else {
            throw URLError(.cannotDecodeContentData)
        }
        return normalized
    }

    func loadSession() throws -> BinderyFolio4582StoredSession? {
        guard let blob = try fetchSlot(.session) else { return nil }
        let record = try JSONDecoder().decode(BinderyFolio4582StoredSession.self, from: blob)
        guard !record.token.isEmpty, !record.device.isEmpty else {
            throw URLError(.cannotDecodeContentData)
        }
        return record
    }

    func saveSession(_ session: BinderyFolio4582StoredSession) throws {
        let encoded = try JSONEncoder().encode(session)
        var outcome = addSlot(.session, payload: encoded)
        #if targetEnvironment(simulator)
        if outcome == errSecMissingEntitlement {
            UserDefaults.standard.set(encoded, forKey: fallbackKey(for: .session))
            return
        }
        #endif
        if outcome == errSecDuplicateItem {
            let patch: [String: Any] = [String(kSecValueData): encoded]
            outcome = SecItemUpdate(slotQuery(for: .session) as CFDictionary, patch as CFDictionary)
        }
        if outcome != errSecSuccess {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(outcome))
        }
    }
}
