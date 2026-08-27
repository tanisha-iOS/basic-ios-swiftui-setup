import Foundation

// Opt-in envelope for backends that wrap every response as { "success", "message", "data" }.
// Use it as the generic parameter when a payload is wrapped:
//   let response: APIResponse<UserModel> = try await APIManager.shared.get(endpoint: .profile)
//   let user = response.data
struct APIResponse<T: Decodable & Sendable>: Decodable, Sendable {
    let success: Bool?
    let message: String?
    let data: T
}
