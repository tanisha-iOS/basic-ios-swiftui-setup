import Foundation

struct LoginResponse: Decodable, Sendable {
    let token: String
    let refreshToken: String?
    let user: AuthUser

    enum CodingKeys: String, CodingKey {
        case token
        case refreshToken = "refresh_token"
        case user
    }
}
