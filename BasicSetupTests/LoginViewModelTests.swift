import XCTest
@testable import BasicSetup

@MainActor
final class LoginViewModelTests: XCTestCase {

    func test_login_success_updatesAuthenticationState() async {
        let mockService = MockAuthService()
        mockService.loginResult = .success(
            LoginResponse(token: "abc123", refreshToken: "refresh456", user: AuthUser(id: 1, name: "Jane", email: "jane@example.com"))
        )
        let keychain = KeychainManager(service: "com.basicsetup.tests.\(UUID().uuidString)")
        let authState = AuthenticationState(keychain: keychain)
        let viewModel = LoginViewModel(authService: mockService, authState: authState)
        viewModel.email = "jane@example.com"
        viewModel.password = "123456"

        await viewModel.login()

        XCTAssertEqual(mockService.loginCallCount, 1)
        XCTAssertTrue(authState.isAuthenticated)
        XCTAssertEqual(authState.currentUser?.name, "Jane")
        XCTAssertNil(viewModel.toast)

        keychain.clearAll()
    }

    func test_login_failure_setsErrorMessageAndLeavesUnauthenticated() async {
        let mockService = MockAuthService()
        mockService.loginResult = .failure(APIError.apiMessage("Invalid credentials"))
        let keychain = KeychainManager(service: "com.basicsetup.tests.\(UUID().uuidString)")
        let authState = AuthenticationState(keychain: keychain)
        let viewModel = LoginViewModel(authService: mockService, authState: authState)
        viewModel.email = "jane@example.com"
        viewModel.password = "123456"

        await viewModel.login()

        XCTAssertEqual(viewModel.toast?.message, "Invalid credentials")
        XCTAssertFalse(authState.isAuthenticated)

        keychain.clearAll()
    }

    func test_login_withInvalidInput_doesNotCallService() async {
        let mockService = MockAuthService()
        let viewModel = LoginViewModel(authService: mockService, authState: AuthenticationState())
        viewModel.email = "not-an-email"
        viewModel.password = "123"

        await viewModel.login()

        XCTAssertEqual(mockService.loginCallCount, 0)
        XCTAssertNotNil(viewModel.toast)
    }

    func test_login_setsLoadingStateDuringCall() async {
        let mockService = MockAuthService()
        mockService.loginDelayNanoseconds = 50_000_000 // 50ms — long enough to observe mid-flight
        mockService.loginResult = .success(
            LoginResponse(token: "abc123", refreshToken: nil, user: AuthUser(id: 1, name: "Jane", email: nil))
        )
        let keychain = KeychainManager(service: "com.basicsetup.tests.\(UUID().uuidString)")
        let viewModel = LoginViewModel(authService: mockService, authState: AuthenticationState(keychain: keychain))
        viewModel.email = "jane@example.com"
        viewModel.password = "123456"

        XCTAssertFalse(viewModel.isLoading)
        let loginTask = Task { await viewModel.login() }
        try? await Task.sleep(nanoseconds: 10_000_000) // let `login()` start before checking
        XCTAssertTrue(viewModel.isLoading)

        await loginTask.value
        XCTAssertFalse(viewModel.isLoading)

        keychain.clearAll()
    }
}
