import Foundation
import Security

public struct RoomScale6195PortalHost: Equatable, Sendable {
    public let apiEndpoint: URL
    public let surfaceURL: URL
    public let challengeEndpoint: URL
    public let entryPass: String
    public let bridgeSecret: String
    public let productCode: String
    public let productToken: String
}

private struct RoomScale6195EncodedFrame: Decodable {
    let a: String
    let h: String
    let c: String
    let e: String
    let b: String
    let p: String?
    let k: String?
}

private struct RoomScale6195HostAuthority: Equatable {
    let normalizedHost: String
    let effectivePort: Int

    init?(secureURL: URL) {
        guard secureURL.user == nil,
              secureURL.password == nil,
              secureURL.scheme?.caseInsensitiveCompare("https") == .orderedSame,
              let rawHost = secureURL.host else {
            return nil
        }
        self.normalizedHost = rawHost.lowercased()
        self.effectivePort = secureURL.port ?? 443
    }
}

public enum RoomScale6195PacketCodec {
    private static let maskRing: [UInt8] = [
        0x20, 0x04, 0xC0, 0xCB, 0x30, 0x45, 0x15, 0x8D,
        0x05, 0x0F, 0xDF, 0x5C, 0x7E, 0x15, 0x00, 0xF0,
        0x74, 0xE6, 0xB7, 0xD3, 0x8C, 0x39, 0xA2, 0xCC,
        0x8F, 0xC3, 0xC4, 0x29, 0x80, 0x77, 0x59, 0xA3,
    ]

    public static func originsMatch(_ first: URL, _ second: URL) -> Bool {
        guard let left = RoomScale6195HostAuthority(secureURL: first),
              let right = RoomScale6195HostAuthority(secureURL: second) else {
            return false
        }
        return left == right
    }

    public static func validateSurfaceDestination(_ candidate: URL, against root: URL) -> Bool {
        guard originsMatch(candidate, root),
              candidate.fragment == nil,
              !candidate.absoluteString.contains("\\"),
              let parsed = URLComponents(url: candidate, resolvingAgainstBaseURL: false) else {
            return false
        }
        for param in parsed.queryItems ?? [] {
            let key = param.name.lowercased()
            if key != "host_app" && !key.hasPrefix("utm_") {
                return false
            }
        }
        return true
    }

    public static func unpackSealedRoute(_ encoded: String) -> RoomScale6195PortalHost? {
        guard let cipher = decodeURLSafeBase64(encoded), !cipher.isEmpty else {
            return nil
        }
        let unmasked = unmaskCipherBytes(cipher)
        guard let frame = try? JSONDecoder().decode(RoomScale6195EncodedFrame.self, from: unmasked),
              !frame.e.isEmpty,
              !frame.b.isEmpty,
              let apiURL = URL(string: frame.a),
              let webURL = URL(string: frame.h),
              let verifyURL = URL(string: frame.c),
              RoomScale6195HostAuthority(secureURL: apiURL) != nil,
              validateSurfaceDestination(webURL, against: webURL),
              originsMatch(verifyURL, webURL) else {
            return nil
        }
        return RoomScale6195PortalHost(
            apiEndpoint: apiURL,
            surfaceURL: webURL,
            challengeEndpoint: verifyURL,
            entryPass: frame.e,
            bridgeSecret: frame.b,
            productCode: frame.p ?? "",
            productToken: frame.k ?? ""
        )
    }

    private static func decodeURLSafeBase64(_ input: String) -> Data? {
        var translated = String()
        translated.reserveCapacity(input.count + 4)
        for ch in input {
            switch ch {
            case "-": translated.append("+")
            case "_": translated.append("/")
            default: translated.append(ch)
            }
        }
        let padCount = (4 - (translated.count % 4)) % 4
        if padCount > 0 {
            translated.append(String(repeating: "=", count: padCount))
        }
        return Data(base64Encoded: translated)
    }

    private static func unmaskCipherBytes(_ cipher: Data) -> Data {
        let ring = maskRing
        let ringLen = ring.count
        var output = [UInt8](repeating: 0, count: cipher.count)
        cipher.withUnsafeBytes { rawBuf in
            guard let ptr = rawBuf.bindMemory(to: UInt8.self).baseAddress else { return }
            for offset in 0..<cipher.count {
                let salt = UInt8(truncatingIfNeeded: offset &* 31 &+ 17)
                output[offset] = ptr[offset] ^ ring[offset % ringLen] ^ salt
            }
        }
        return Data(output)
    }
}

struct RoomScale6195StoredSession: Codable, Equatable {
    let token: String
    let device: String
    var owner: String?
    var isGuest: Bool?
}

private enum RoomScale6195VaultSlot: String {
    case guestSecret
    case installationDevice
    case session
}

struct RoomScale6195SecureVault {
    private let namespace: String

    init(namespace: String = "com.zwouftnuss.app.roomscale6195.vault") {
        self.namespace = namespace
    }

    func resolvedGuestMaterial() throws -> String {
        let bytes = try loadOrProvision(.guestSecret) {
            var entropy = [UInt8](repeating: 0, count: 32)
            let code = SecRandomCopyBytes(kSecRandomDefault, entropy.count, &entropy)
            guard code == errSecSuccess else {
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(code))
            }
            return Data(entropy)
        }
        guard bytes.count == 32 else {
            throw URLError(.cannotDecodeContentData)
        }
        return encodeURLSafeBase64(bytes)
    }

    func resolvedDeviceToken() throws -> String {
        let raw = try loadOrProvision(.installationDevice) {
            Data(UUID().uuidString.lowercased().utf8)
        }
        guard let decoded = String(data: raw, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased(),
              !decoded.isEmpty else {
            throw URLError(.cannotDecodeContentData)
        }
        return decoded
    }

    func cachedSessionRecord() throws -> RoomScale6195StoredSession? {
        guard let payload = try fetchBytes(for: .session) else {
            return nil
        }
        let record = try JSONDecoder().decode(RoomScale6195StoredSession.self, from: payload)
        guard !record.token.isEmpty, !record.device.isEmpty else {
            throw URLError(.cannotDecodeContentData)
        }
        return record
    }

    func persistSessionRecord(_ record: RoomScale6195StoredSession) throws {
        let encoded = try JSONEncoder().encode(record)
        let insertStatus = storeBytes(encoded, in: .session)
        switch insertStatus {
        case errSecSuccess:
            return
        #if targetEnvironment(simulator)
        case errSecMissingEntitlement:
            UserDefaults.standard.set(encoded, forKey: fallbackDefaultsKey(for: .session))
            return
        #endif
        case errSecDuplicateItem:
            let updateStatus = SecItemUpdate(
                descriptor(for: .session) as CFDictionary,
                [kSecValueData as String: encoded] as CFDictionary
            )
            guard updateStatus == errSecSuccess else {
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(updateStatus))
            }
        default:
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(insertStatus))
        }
    }

    private func descriptor(for slot: RoomScale6195VaultSlot) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: namespace,
            kSecAttrAccount as String: slot.rawValue,
        ]
    }

    private func fallbackDefaultsKey(for slot: RoomScale6195VaultSlot) -> String {
        "\(namespace).\(slot.rawValue)"
    }

    private func fetchBytes(for slot: RoomScale6195VaultSlot) throws -> Data? {
        var lookup = descriptor(for: slot)
        lookup[kSecReturnData as String] = true
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne
        var outRef: CFTypeRef?
        let status = SecItemCopyMatching(lookup as CFDictionary, &outRef)
        switch status {
        case errSecItemNotFound:
            return nil
        #if targetEnvironment(simulator)
        case errSecMissingEntitlement:
            return UserDefaults.standard.data(forKey: fallbackDefaultsKey(for: slot))
        #endif
        case errSecSuccess:
            guard let matched = outRef as? Data else {
                throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
            }
            return matched
        default:
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }

    private func storeBytes(_ data: Data, in slot: RoomScale6195VaultSlot) -> OSStatus {
        var entry = descriptor(for: slot)
        entry[kSecValueData as String] = data
        entry[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(entry as CFDictionary, nil)
    }

    private func loadOrProvision(_ slot: RoomScale6195VaultSlot, builder: () throws -> Data) throws -> Data {
        if let stored = try fetchBytes(for: slot) {
            return stored
        }
        let generated = try builder()
        let status = storeBytes(generated, in: slot)
        switch status {
        case errSecSuccess:
            return generated
        #if targetEnvironment(simulator)
        case errSecMissingEntitlement:
            UserDefaults.standard.set(generated, forKey: fallbackDefaultsKey(for: slot))
            return generated
        #endif
        case errSecDuplicateItem:
            if let existing = try fetchBytes(for: slot) {
                return existing
            }
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        default:
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }

    private func encodeURLSafeBase64(_ data: Data) -> String {
        let standard = data.base64EncodedString()
        var result = String()
        result.reserveCapacity(standard.count)
        for ch in standard {
            switch ch {
            case "+": result.append("-")
            case "/": result.append("_")
            case "=": continue
            default: result.append(ch)
            }
        }
        return result
    }
}
