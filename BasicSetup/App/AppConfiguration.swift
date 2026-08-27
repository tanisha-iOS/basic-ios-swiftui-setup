import Foundation

enum AppEnvironment: Sendable {
    case development
    case staging
    case production

    var baseURLString: String {
        switch self {
        case .development: return "https://dev-api.example.com"
        case .staging: return "https://staging-api.example.com"
        case .production: return "https://api.example.com"
        }
    }

    // Only ever on for development, even in DEBUG, so testing against staging/production can't leak payloads.
    var isLoggingEnabled: Bool {
        switch self {
        case .development: return true
        case .staging, .production: return false
        }
    }
}

enum AppConfiguration {

    // Compile-time switch for simplicity; swap for per-scheme .xcconfig files in a real project.
    static let current: AppEnvironment = .development

    // MARK: - Derived

    static var baseURL: URL {
        guard let url = URL(string: current.baseURLString) else {
            preconditionFailure("Invalid base URL for environment \(current): \(current.baseURLString)")
        }
        return url
    }

    static var isLoggingEnabled: Bool {
        current.isLoggingEnabled
    }
}
