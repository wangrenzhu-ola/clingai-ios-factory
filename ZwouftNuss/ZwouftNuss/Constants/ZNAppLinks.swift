import Foundation

enum ZNAppLinks {
    static let hostOrigin = "https://zwouftnuss-studio.juvymark1.workers.dev"
    static let supportEmail = "support@zwouftnuss.com"

    static let privacyPolicy = URL(string: "\(hostOrigin)/privacy")!
    static let termsOfService = URL(string: "\(hostOrigin)/terms")!
    static let supportCenter = URL(string: "\(hostOrigin)/support")!
}
