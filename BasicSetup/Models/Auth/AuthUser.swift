import Foundation

// Minimal user payload embedded in the login response — the richer UserModel is fetched separately via GET /profile.
struct AuthUser: Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let email: String?

    enum CodingKeys: String, CodingKey {
        case id, name, email
    }
}
