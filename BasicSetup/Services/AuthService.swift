import Foundation
import Alamofire

protocol AuthServiceProtocol: Sendable {
    func login(email: String, password: String) async throws -> LoginResponse
    func logout() async throws
}

// AuthenticationState is updated by LoginViewModel after a successful call, not by this service — keeps this a pure API client.
struct AuthService: AuthServiceProtocol {

    private let apiClient: APIClientProtocol

    init(apiClient: APIClientProtocol = APIManager.shared) {
        self.apiClient = apiClient
    }

    func login(email: String, password: String) async throws -> LoginResponse {
        let request = LoginRequest(email: email, password: password)
        return try await apiClient.post(
            endpoint: .login,
            parameters: try request.asParameters(),
            files: nil,
            requiresAuth: false,
            headers: nil,
            uploadProgress: nil
        )
    }

    // Backend-specific: no /logout endpoint defined yet, since not every backend needs one. Add `case logout` to APIEndpoint and call it here if yours does — AuthenticationState.logout() clears the local session either way.
    func logout() async throws {}
}
