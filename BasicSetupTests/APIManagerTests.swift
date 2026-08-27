import XCTest
import Alamofire
@testable import BasicSetup

// Exercises the real APIManager request/decode/error pipeline against MockURLProtocol stubs — no network, no live backend.
final class APIManagerTests: XCTestCase {

    private struct DummyModel: Decodable, Sendable, Equatable {
        let id: Int
        let name: String
    }

    override func tearDown() {
        MockURLProtocol.stubHandler = nil
        super.tearDown()
    }

    func test_get_success_decodesResponse() async throws {
        let json = #"{"id":1,"name":"Jane"}"#.data(using: .utf8)!
        let manager = makeManager { request in
            (self.response(for: request, statusCode: 200), json)
        }

        let result: DummyModel = try await manager.get(
            endpoint: .profile, parameters: nil, requiresAuth: false, headers: nil
        )

        XCTAssertEqual(result, DummyModel(id: 1, name: "Jane"))
    }

    func test_post_success_decodesResponse() async throws {
        let json = #"{"token":"abc123","user":{"id":1,"name":"Jane","email":"jane@example.com"}}"#.data(using: .utf8)!
        let manager = makeManager { request in
            XCTAssertEqual(request.httpMethod, "POST")
            return (self.response(for: request, statusCode: 200), json)
        }

        let result: LoginResponse = try await manager.post(
            endpoint: .login,
            parameters: ["email": "jane@example.com", "password": "123456"],
            files: nil,
            requiresAuth: false,
            headers: nil,
            uploadProgress: nil
        )

        XCTAssertEqual(result.token, "abc123")
        XCTAssertEqual(result.user.name, "Jane")
    }

    func test_decodingFailure_throwsDecodingError() async {
        let malformed = #"{"unexpected":"shape"}"#.data(using: .utf8)!
        let manager = makeManager { request in
            (self.response(for: request, statusCode: 200), malformed)
        }

        do {
            let _: DummyModel = try await manager.get(endpoint: .profile, parameters: nil, requiresAuth: false, headers: nil)
            XCTFail("Expected a decoding failure")
        } catch let error as APIError {
            XCTAssertEqual(error, .decodingFailed)
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func test_httpServerError_mapsToServerErrorWithBackendMessage() async {
        let body = #"{"message":"Something broke"}"#.data(using: .utf8)!
        let manager = makeManager { request in
            (self.response(for: request, statusCode: 500), body)
        }

        do {
            let _: DummyModel = try await manager.get(endpoint: .profile, parameters: nil, requiresAuth: false, headers: nil)
            XCTFail("Expected a server error")
        } catch let error as APIError {
            guard case .serverError(let statusCode, let message) = error else {
                return XCTFail("Expected .serverError, got \(error)")
            }
            XCTAssertEqual(statusCode, 500)
            XCTAssertEqual(message, "Something broke")
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func test_unauthorizedResponse_mapsToUnauthorized() async {
        let manager = makeManager { request in
            (self.response(for: request, statusCode: 401), Data())
        }

        do {
            let _: DummyModel = try await manager.get(endpoint: .profile, parameters: nil, requiresAuth: false, headers: nil)
            XCTFail("Expected an unauthorized error")
        } catch let error as APIError {
            XCTAssertEqual(error, .unauthorized)
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func test_authenticatedRequest_attachesBearerToken() async throws {
        let keychain = KeychainManager(service: "com.basicsetup.tests.\(UUID().uuidString)")
        keychain.saveAccessToken("test-token-123")
        defer { keychain.clearAll() }

        var capturedAuthHeader: String?
        let manager = makeManager(keychain: keychain) { request in
            capturedAuthHeader = request.value(forHTTPHeaderField: HTTPConstants.HeaderField.authorization)
            return (self.response(for: request, statusCode: 200), Data())
        }

        // Qualified: Alamofire declares a same-named EmptyResponse protocol, so this file (importing both Alamofire and @testable BasicSetup) needs disambiguation.
        let _: BasicSetup.EmptyResponse = try await manager.get(endpoint: .profile, parameters: nil, requiresAuth: true, headers: nil)

        XCTAssertEqual(capturedAuthHeader, "Bearer test-token-123")
    }

    func test_unauthenticatedRequest_omitsAuthorizationHeader() async throws {
        let keychain = KeychainManager(service: "com.basicsetup.tests.\(UUID().uuidString)")
        keychain.saveAccessToken("test-token-123")
        defer { keychain.clearAll() }

        var capturedAuthHeader: String?
        let manager = makeManager(keychain: keychain) { request in
            capturedAuthHeader = request.value(forHTTPHeaderField: HTTPConstants.HeaderField.authorization)
            return (self.response(for: request, statusCode: 200), Data())
        }

        let _: BasicSetup.EmptyResponse = try await manager.get(endpoint: .login, parameters: nil, requiresAuth: false, headers: nil)

        XCTAssertNil(capturedAuthHeader)
    }

    // MARK: - Helpers

    private func response(for request: URLRequest, statusCode: Int) -> HTTPURLResponse {
        // Alamofire's .validate() checks the response's Content-Type against the request's Accept header — omitting it made even 200s validate as failures.
        HTTPURLResponse(
            url: request.url!,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: ["Content-Type": "application/json"]
        )!
    }

    private let testBaseURL = URL(string: "https://test.example.com")!

    private func makeManager(
        keychain: KeychainManager = KeychainManager(service: "com.basicsetup.tests.default"),
        handler: @escaping (URLRequest) -> (HTTPURLResponse, Data)
    ) -> APIManager {
        MockURLProtocol.stubHandler = handler
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]

        let interceptor = AuthenticationInterceptor(
            keychain: keychain,
            refreshCoordinator: TokenRefreshCoordinator(keychain: keychain, baseURL: testBaseURL),
            sessionExpirationHandlerBox: SessionExpirationHandlerBox()
        )
        let session = Session(configuration: configuration, interceptor: interceptor)
        return APIManager(baseURL: testBaseURL, session: session)
    }
}
