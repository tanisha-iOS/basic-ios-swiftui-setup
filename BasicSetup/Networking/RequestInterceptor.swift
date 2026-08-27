import Foundation
import Alamofire

// MARK: - SessionExpirationHandling

// AuthenticationState conforms to this so the interceptor can force a logout without Networking importing/knowing the Session layer's concrete type. Set once at launch via APIManager.configure(sessionExpirationHandler:).
protocol SessionExpirationHandling: Sendable {
    func handleSessionExpired() async
}

// MARK: - SessionExpirationHandlerBox

// Breaks an init-order dependency: the interceptor is built during APIManager.shared's init, but AuthenticationState is constructed afterwards by BasicSetupApp — configure(sessionExpirationHandler:) fills this box in once, at launch.
final class SessionExpirationHandlerBox: @unchecked Sendable {
    private let lock = NSLock()
    private var handler: SessionExpirationHandling?

    func set(_ handler: SessionExpirationHandling) {
        lock.lock(); defer { lock.unlock() }
        self.handler = handler
    }

    func get() -> SessionExpirationHandling? {
        lock.lock(); defer { lock.unlock() }
        return handler
    }
}

// MARK: - AuthenticationInterceptor

// Attaches Authorization: Bearer <token> to authenticated requests and transparently refreshes + retries on 401.
// APIManager can't pass a Bool into Alamofire's adapter pipeline, so it stashes requiresAuth as a temporary X-Requires-Auth header; adapt(_:) reads it, strips it, and only then attaches the token. Alamofire re-runs adapt(_:) on every retry, so a refreshed token is picked up automatically.
final class AuthenticationInterceptor: RequestInterceptor, @unchecked Sendable {

    static let requiresAuthHeaderKey = "X-Requires-Auth"

    private let keychain: KeychainManager
    private let refreshCoordinator: TokenRefreshCoordinator
    private let maxRetryCount = 1
    private let sessionExpirationHandlerBox: SessionExpirationHandlerBox

    init(
        keychain: KeychainManager = .shared,
        refreshCoordinator: TokenRefreshCoordinator = TokenRefreshCoordinator(),
        sessionExpirationHandlerBox: SessionExpirationHandlerBox
    ) {
        self.keychain = keychain
        self.refreshCoordinator = refreshCoordinator
        self.sessionExpirationHandlerBox = sessionExpirationHandlerBox
    }

    func adapt(_ urlRequest: URLRequest, for session: Session, completion: @escaping (Result<URLRequest, Error>) -> Void) {
        var request = urlRequest
        let requiresAuth = request.value(forHTTPHeaderField: Self.requiresAuthHeaderKey) != nil
        request.setValue(nil, forHTTPHeaderField: Self.requiresAuthHeaderKey)

        if requiresAuth, let token = keychain.getAccessToken() {
            request.setValue(
                HTTPConstants.HeaderValue.bearer(token),
                forHTTPHeaderField: HTTPConstants.HeaderField.authorization
            )
        }
        completion(.success(request))
    }

    func retry(_ request: Request, for session: Session, dueTo error: Error, completion: @escaping (RetryResult) -> Void) {
        guard
            let statusCode = request.response?.statusCode,
            statusCode == HTTPConstants.StatusCode.unauthorized
        else {
            completion(.doNotRetry)
            return
        }

        guard request.retryCount < maxRetryCount, keychain.getRefreshToken() != nil else {
            completion(.doNotRetryWithError(APIError.unauthorized))
            return
        }

        // Alamofire's completion isn't @Sendable, so Task {} can't capture it directly — boxing sidesteps that without changing behavior.
        let completionBox = RetryCompletionBox(completion)
        Task {
            do {
                _ = try await refreshCoordinator.refreshAccessToken()
                completionBox.call(.retry)
            } catch {
                keychain.clearSession()
                await sessionExpirationHandlerBox.get()?.handleSessionExpired()
                completionBox.call(.doNotRetryWithError(APIError.unauthorized))
            }
        }
    }
}

// MARK: - RetryCompletionBox

private final class RetryCompletionBox: @unchecked Sendable {
    private let completion: (RetryResult) -> Void

    init(_ completion: @escaping (RetryResult) -> Void) {
        self.completion = completion
    }

    func call(_ result: RetryResult) {
        completion(result)
    }
}

// MARK: - TokenRefreshCoordinator

// Single-flights the refresh call: if five requests 401 at once, only one refresh network call fires and the other four await the same in-flight Task.
// Uses its own bare Session (no interceptor) rather than APIManager.shared — routing the refresh call back through the authenticated session would recurse.
actor TokenRefreshCoordinator {

    private var inFlightRefresh: Task<String, Error>?
    private let keychain: KeychainManager
    private let baseURL: URL
    private let session: Session

    init(
        keychain: KeychainManager = .shared,
        baseURL: URL = AppConfiguration.baseURL
    ) {
        self.keychain = keychain
        self.baseURL = baseURL
        self.session = Session(configuration: .af.default)
    }

    func refreshAccessToken() async throws -> String {
        if let inFlightRefresh {
            return try await inFlightRefresh.value
        }

        let task = Task { try await performRefresh() }
        inFlightRefresh = task

        do {
            let token = try await task.value
            inFlightRefresh = nil
            return token
        } catch {
            inFlightRefresh = nil
            throw error
        }
    }

    // Backend-specific: POSTs refresh_token to APIEndpoint.refreshToken and decodes it as LoginResponse — replace with your real refresh-token contract.
    private func performRefresh() async throws -> String {
        guard let refreshToken = keychain.getRefreshToken() else {
            throw APIError.unauthorized
        }

        let url = try APIEndpoint.refreshToken.url(baseURL: baseURL)
        let parameters = ["refresh_token": refreshToken]

        let response: LoginResponse = try await withCheckedThrowingContinuation { continuation in
            session.request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default)
                .validate()
                .responseDecodable(of: LoginResponse.self, decoder: JSONDecoder.apiDecoder) { afResponse in
                    switch afResponse.result {
                    case .success(let value):
                        continuation.resume(returning: value)
                    case .failure(let error):
                        continuation.resume(throwing: error)
                    }
                }
        }

        keychain.saveAccessToken(response.token)
        if let newRefreshToken = response.refreshToken {
            keychain.saveRefreshToken(newRefreshToken)
        }
        return response.token
    }
}
