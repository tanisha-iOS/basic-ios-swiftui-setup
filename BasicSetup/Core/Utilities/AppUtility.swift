import Foundation

// Non-identifying only (no IDFV/IDFA) — review privacy implications before adding device identifiers.
// Uses ProcessInfo rather than UIDevice so this stays Sendable and readable off the main actor by RequestInterceptor.
enum AppUtility {

    static var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    static var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    static var osVersion: String {
        ProcessInfo.processInfo.operatingSystemVersionString
    }

    static let deviceType = "iOS"
}
