import Foundation

/// Simple success/message acknowledgement for endpoints that don't return a `data` payload.
/// See `Networking/APIResponse.swift` for the generic `{ success, message, data }` envelope.
struct CommonResponse: Decodable, Sendable {
    let success: Bool?
    let message: String?
}
