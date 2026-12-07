import Foundation

enum ReviewDemoRecordSignals {
  private static let dir: String = {
    if let env = ProcessInfo.processInfo.environment["REVIEW_DEMO_SIGNAL_DIR"], !env.isEmpty {
      return env
    }
    let root = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
    let media = root.appendingPathComponent("AppStoreMedia", isDirectory: true)
    try? FileManager.default.createDirectory(at: media, withIntermediateDirectories: true)
    return media.path
  }()

  static func markRecordingStart() { touch(".review-demo-start") }
  static func markRecordingStop() { touch(".review-demo-stop") }

  private static func touch(_ name: String) {
    let url = URL(fileURLWithPath: dir).appendingPathComponent(name)
    try? Data().write(to: url)
  }
}
