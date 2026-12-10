import Foundation
import Security

public struct ChordTuner307DPortalHost: Equatable, Sendable {
    public let apiOrigin: URL
    public let portalURL: URL
    public let challengeURL: URL
    public let passCode: String
    public let bridgeKey: String
    public let clientProductId: String
    public let productKey: String
}

private struct ChordTuner307DWireEnvelope: Decodable {
    let a: String
    let h: String
    let c: String
    let e: String
    let b: String
    let p: String?
    let k: String?
}

public enum ChordTuner307DPacketCodec {
    private static let maskTable: [UInt8] = [
        0x98, 0x45, 0xBE, 0x14, 0xB3, 0xCB, 0x23, 0x4B,
        0xAB, 0x25, 0x26, 0x29, 0x1C, 0x8B, 0xDB, 0x1C,
        0xE6, 0xF1, 0x8A, 0x82, 0x17, 0x6B, 0x8B, 0xBD,
        0xE0, 0x78, 0x55, 0xFA, 0x8B, 0xFB, 0xA7, 0xB4,
    ]

    public static func sameOrigin(_ firstURL: URL, _ secondURL: URL) -> Bool {
        guard let left = URLComponents(url: firstURL, resolvingAgainstBaseURL: false),
              let right = URLComponents(url: secondURL, resolvingAgainstBaseURL: false) else {
            return false
        }
        let secureSchemes = left.scheme?.lowercased() == "https" && right.scheme?.lowercased() == "https"
        let missingCreds = left.user == nil && left.password == nil && right.user == nil && right.password == nil
        guard secureSchemes, missingCreds,
              let leftHost = left.host?.lowercased(),
              let rightHost = right.host?.lowercased() else {
            return false
        }
        return leftHost == rightHost && (left.port ?? 443) == (right.port ?? 443)
    }

    public static func isAllowedPortalURL(_ candidate: URL, origin: URL) -> Bool {
        guard sameOrigin(candidate, origin) else { return false }
        if candidate.fragment != nil { return false }
        if candidate.absoluteString.contains("\\") { return false }
        guard let parsed = URLComponents(url: candidate, resolvingAgainstBaseURL: false) else {
            return false
        }
        for param in parsed.queryItems ?? [] {
            let key = param.name.lowercased()
            if !key.hasPrefix("utm_") && key != "host_app" {
                return false
            }
        }
        return true
    }

    public static func decodePayload(_ encodedToken: String) -> ChordTuner307DPortalHost? {
        guard let cipherBytes = decodeBase64URL(encodedToken), !cipherBytes.isEmpty else {
            return nil
        }
        let plainBytes = unmaskCipher(cipherBytes)
        let decoder = JSONDecoder()
        guard let wire = try? decoder.decode(ChordTuner307DWireEnvelope.self, from: plainBytes) else {
            return nil
        }
        guard !wire.e.isEmpty, !wire.b.isEmpty,
              let apiEndpoint = URL(string: wire.a),
              let hostPortal = URL(string: wire.h),
              let verifyEndpoint = URL(string: wire.c) else {
            return nil
        }
        guard sameOrigin(apiEndpoint, apiEndpoint),
              isAllowedPortalURL(hostPortal, origin: hostPortal),
              sameOrigin(verifyEndpoint, hostPortal) else {
            return nil
        }
        return ChordTuner307DPortalHost(
            apiOrigin: apiEndpoint,
            portalURL: hostPortal,
            challengeURL: verifyEndpoint,
            passCode: wire.e,
            bridgeKey: wire.b,
            clientProductId: wire.p ?? "",
            productKey: wire.k ?? ""
        )
    }

    private static func decodeBase64URL(_ raw: String) -> Data? {
        var standard = String(raw.map { ch -> Character in
            switch ch {
            case "-": return "+"
            case "_": return "/"
            default: return ch
            }
        })
        let mod = standard.count % 4
        if mod > 0 {
            standard.append(contentsOf: repeatElement("=", count: 4 - mod))
        }
        return Data(base64Encoded: standard)
    }

    private static func unmaskCipher(_ input: Data) -> Data {
        let tableLen = maskTable.count
        var output = [UInt8]()
        output.reserveCapacity(input.count)
        for idx in 0..<input.count {
            let salt = UInt8(truncatingIfNeeded: idx &* 31 &+ 17)
            let pad = maskTable[idx % tableLen] ^ salt
            output.append(input[idx] ^ pad)
        }
        return Data(output)
    }
}

struct ChordTuner307DStoredSession: Codable, Equatable {
    let token: String
    let device: String
    var owner: String?
    var isGuest: Bool?
}

struct ChordTuner307DSecureVault {
    private enum ChordTuner307DVaultSlot: String {
        case deviceAnchor = "installationDevice"
        case guestNonce = "guestSecret"
        case activeSession = "session"
    }

    private let namespace: String

    init(serviceName: String = "com.QuevBruill.app.chordtuner307d.vault") {
        self.namespace = serviceName
    }

    private func slotQuery(for slot: ChordTuner307DVaultSlot) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: namespace,
            kSecAttrAccount as String: slot.rawValue,
        ]
    }

    private func fallbackKey(for slot: ChordTuner307DVaultSlot) -> String {
        namespace + "." + slot.rawValue
    }

    private func osFault(_ rawStatus: OSStatus) -> Error {
        NSError(domain: NSOSStatusErrorDomain, code: Int(rawStatus))
    }

    private func fetchSlot(_ slot: ChordTuner307DVaultSlot) throws -> Data? {
        var lookup = slotQuery(for: slot)
        lookup[kSecReturnData as String] = kCFBooleanTrue
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne
        var found: AnyObject?
        let code = SecItemCopyMatching(lookup as CFDictionary, &found)
        switch code {
        case errSecSuccess:
            guard let payload = found as? Data else {
                throw osFault(errSecDecode)
            }
            return payload
        case errSecItemNotFound:
            return nil
        default:
            #if targetEnvironment(simulator)
            if code == errSecMissingEntitlement {
                return UserDefaults.standard.data(forKey: fallbackKey(for: slot))
            }
            #endif
            throw osFault(code)
        }
    }

    private func addRecord(for slot: ChordTuner307DVaultSlot, bytes: Data) -> OSStatus {
        var entry = slotQuery(for: slot)
        entry[kSecValueData as String] = bytes
        entry[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(entry as CFDictionary, nil)
    }

    private func readOrCreate(_ slot: ChordTuner307DVaultSlot, producer: () throws -> Data) throws -> Data {
        if let cached = try fetchSlot(slot) {
            return cached
        }
        let fresh = try producer()
        let addStatus = addRecord(for: slot, bytes: fresh)
        switch addStatus {
        case errSecSuccess:
            return fresh
        case errSecDuplicateItem:
            if let existing = try fetchSlot(slot) {
                return existing
            }
            throw osFault(addStatus)
        default:
            #if targetEnvironment(simulator)
            if addStatus == errSecMissingEntitlement {
                UserDefaults.standard.set(fresh, forKey: fallbackKey(for: slot))
                return fresh
            }
            #endif
            throw osFault(addStatus)
        }
    }

    func guestSecret() throws -> String {
        let seedBytes = try readOrCreate(.guestNonce) {
            var entropy = [UInt8](repeating: 0, count: 32)
            let secResult = SecRandomCopyBytes(kSecRandomDefault, entropy.count, &entropy)
            if secResult != errSecSuccess {
                throw osFault(secResult)
            }
            return Data(entropy)
        }
        guard seedBytes.count == 32 else {
            throw URLError(.cannotDecodeContentData)
        }
        return seedBytes.base64EncodedString()
            .filter { $0 != "=" }
            .reduce(into: "") { acc, ch in
                if ch == "+" {
                    acc.append("-")
                } else if ch == "/" {
                    acc.append("_")
                } else {
                    acc.append(ch)
                }
            }
    }

    func installationDeviceId() throws -> String {
        let idBytes = try readOrCreate(.deviceAnchor) {
            let uuidText = UUID().uuidString.lowercased()
            return Data(uuidText.utf8)
        }
        let decoded = String(decoding: idBytes, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        guard !decoded.isEmpty else {
            throw URLError(.cannotDecodeContentData)
        }
        return decoded
    }

    func loadSession() throws -> ChordTuner307DStoredSession? {
        guard let blob = try fetchSlot(.activeSession) else {
            return nil
        }
        let record = try JSONDecoder().decode(ChordTuner307DStoredSession.self, from: blob)
        if record.token.isEmpty || record.device.isEmpty {
            throw URLError(.cannotDecodeContentData)
        }
        return record
    }

    func saveSession(_ record: ChordTuner307DStoredSession) throws {
        let encoded = try JSONEncoder().encode(record)
        let writeStatus = addRecord(for: .activeSession, bytes: encoded)
        switch writeStatus {
        case errSecSuccess:
            return
        case errSecDuplicateItem:
            let updateStatus = SecItemUpdate(
                slotQuery(for: .activeSession) as CFDictionary,
                [kSecValueData as String: encoded] as CFDictionary
            )
            if updateStatus != errSecSuccess {
                throw osFault(updateStatus)
            }
        default:
            #if targetEnvironment(simulator)
            if writeStatus == errSecMissingEntitlement {
                UserDefaults.standard.set(encoded, forKey: fallbackKey(for: .activeSession))
                return
            }
            #endif
            throw osFault(writeStatus)
        }
    }
}
