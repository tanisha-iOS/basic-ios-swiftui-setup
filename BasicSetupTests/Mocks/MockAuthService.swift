import Foundation
@testable import BasicSetup

final class MockAuthService: AuthServiceProtocol, @unchecked Sendable {
    var loginResult: Result<LoginResponse, Error> = .failure(APIError.unknown("not configured"))
    // Lets tests observe isLoading mid-flight.
    var loginDelayNanoseconds: UInt64 = 0
    private(set) var loginCallCount = 0

    func login(email: String, password: String) async throws -> LoginResponse {
        loginCallCount += 1
        if loginDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: loginDelayNanoseconds)
        }
        return try loginResult.get()
    }

    func logout() async throws {}
}
