import Foundation

/// Full user profile, as returned by `GET /profile`.
struct UserModel: Codable, Equatable, Sendable, Identifiable {
    let id: Int
    let name: String
    let email: String
    let avatarURL: String?
    let phone: String?
    let bio: String?

    enum CodingKeys: String, CodingKey {
        case id, name, email, phone, bio
        case avatarURL = "avatar_url"
    }
}
