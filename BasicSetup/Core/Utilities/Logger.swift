import Foundation
import OSLog

// Callers must never pass tokens/passwords/PII into any log call — APIManager redacts the Authorization header before it reaches here, but nothing here redacts arbitrary payloads.
enum AppLogger {

    // MARK: - Loggers

    private static let subsystem = Bundle.main.bundleIdentifier ?? "BasicSetup"

    private static let generalLogger = Logger(subsystem: subsystem, category: "general")
    private static let networkLogger = Logger(subsystem: subsystem, category: "network")
    private static let authLogger = Logger(subsystem: subsystem, category: "auth")

    // MARK: - Public API

    static func debug(_ message: String, category: Category = .general) {
        #if DEBUG
        logger(for: category).debug("\(message, privacy: .public)")
        #endif
    }

    static func info(_ message: String, category: Category = .general) {
        logger(for: category).info("\(message, privacy: .public)")
    }

    static func error(_ message: String, category: Category = .general) {
        logger(for: category).error("\(message, privacy: .public)")
    }

    // Compiled out entirely in Release so no request/response payloads are ever written to the device log outside DEBUG.
    static func network(_ message: @autoclosure () -> String) {
        #if DEBUG
        // Resolved to a plain String first — interpolating the autoclosure directly into Logger's macro is rejected by the compiler.
        let resolvedMessage = message()
        networkLogger.debug("\(resolvedMessage, privacy: .public)")
        #endif
    }

    enum Category {
        case general
        case network
        case auth
    }

    // MARK: - Private

    private static func logger(for category: Category) -> Logger {
        switch category {
        case .general: return generalLogger
        case .network: return networkLogger
        case .auth: return authLogger
        }
    }
}
