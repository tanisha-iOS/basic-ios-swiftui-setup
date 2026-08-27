import Foundation

// Doesn't navigate itself — RootView reacts to AuthenticationState.status changing to .authenticated and swaps to Home, so navigation stays centralized in one place.
@MainActor
@Observable
final class LoginViewModel {

    // MARK: - State

    var email = ""
    var password = ""
    private(set) var isLoading = false
    var toast: ToastMessage?

    private let authService: AuthServiceProtocol
    private let authState: AuthenticationState

    // MARK: - Initialization

    init(authService: AuthServiceProtocol = AuthService(), authState: AuthenticationState = .shared) {
        self.authService = authService
        self.authState = authState
    }

    // MARK: - Actions

    var isFormValid: Bool {
        email.isValidEmail && password.isValidPassword
    }

    func login() async {
        guard isFormValid else {
            toast = ToastMessage(style: .error, message: "Enter a valid email and a password of at least 6 characters.")
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let response = try await authService.login(email: email.trimmed, password: password)
            authState.login(response: response)
        } catch let error as APIError {
            toast = ToastMessage(style: .error, message: error.userMessage)
        } catch {
            toast = ToastMessage(style: .error, message: APIError.unknown(error.localizedDescription).userMessage)
        }
    }
}
