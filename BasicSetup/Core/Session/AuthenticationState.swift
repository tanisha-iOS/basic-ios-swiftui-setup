import Foundation
import Observation

enum SessionStatus: Equatable, Sendable {
    case checking
    case authenticated
    case unauthenticated
}

// Conforms to SessionExpirationHandling so APIManager's interceptor can force a logout on an unrecoverable 401 without Networking depending on this type directly.
@MainActor
@Observable
final class AuthenticationState: SessionExpirationHandling, @unchecked Sendable {

    static let shared = AuthenticationState()

    // MARK: - Properties

    private(set) var status: SessionStatus = .checking
    private(set) var currentUser: AuthUser?

    private let keychain: KeychainManager

    var isAuthenticated: Bool { status == .authenticated }

    // MARK: - Initialization

    init(keychain: KeychainManager = .shared) {
        self.keychain = keychain
    }

    // MARK: - Session Lifecycle

    // Backend-specific: no session-validation endpoint here, so a stored token is trusted until proven stale. Call one (e.g. GET /session) here if your backend has it.
    func restoreSession() async {
        guard keychain.getAccessToken() != nil else {
            status = .unauthenticated
            return
        }
        currentUser = keychain.getCurrentUser()
        status = .authenticated
    }

    func login(response: LoginResponse) {
        keychain.saveAccessToken(response.token)
        if let refreshToken = response.refreshToken {
            keychain.saveRefreshToken(refreshToken)
        }
        keychain.saveCurrentUser(response.user)
        currentUser = response.user
        status = .authenticated
    }

    func logout() {
        keychain.clearSession()
        currentUser = nil
        status = .unauthenticated
    }

    // MARK: - SessionExpirationHandling

    func handleSessionExpired() async {
        logout()
    }
}
