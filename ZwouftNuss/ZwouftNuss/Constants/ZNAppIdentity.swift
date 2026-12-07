import Foundation

enum ZNAppIdentity {
    static let displayName = "ZwouftNuss"
    static let marketingVersion = "1.0.0"

    static var bundleVersion: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? marketingVersion
    }
}
