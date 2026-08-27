import Foundation
@preconcurrency import Alamofire

// The single Alamofire-aware type in the app — feature API calls belong in a Service that calls through here; never add a second Session or a one-off *APIManager type.
final class APIManager: APIClientProtocol, @unchecked Sendable {

    // MARK: - Properties

    static let shared = APIManager()

    private let session: Session
    private let baseURL: URL
    private let sessionExpirationHandlerBox: SessionExpirationHandlerBox

    // MARK: - Initialization

    // session/baseURL are overridable (internal, not private) so APIManagerTests can inject a URLProtocol-stubbed Session — see Tests/APIManagerTests.swift.
    init(baseURL: URL = AppConfiguration.baseURL, session: Session? = nil) {
        self.baseURL = baseURL
        let box = SessionExpirationHandlerBox()
        self.sessionExpirationHandlerBox = box
        if let session {
            self.session = session
        } else {
            let interceptor = AuthenticationInterceptor(sessionExpirationHandlerBox: box)
            self.session = NetworkSession.makeSession(interceptor: interceptor)
        }
    }

    // Call once at launch from BasicSetupApp.
    func configure(sessionExpirationHandler: SessionExpirationHandling) {
        sessionExpirationHandlerBox.set(sessionExpirationHandler)
    }

    // MARK: - Public API (GET / POST / PUT / PATCH / DELETE)

    func get<T: Decodable & Sendable>(
        endpoint: APIEndpoint,
        parameters: Parameters? = nil,
        requiresAuth: Bool = true,
        headers: HTTPHeaders? = nil
    ) async throws -> T {
        try await requestJSON(
            method: .get,
            endpoint: endpoint,
            parameters: parameters,
            requiresAuth: requiresAuth,
            headers: headers
        )
    }

    func post<T: Decodable & Sendable>(
        endpoint: APIEndpoint,
        parameters: Parameters? = nil,
        files: [MultipartFile]? = nil,
        requiresAuth: Bool = true,
        headers: HTTPHeaders? = nil,
        uploadProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> T {
        if let files, !files.isEmpty {
            return try await requestMultipart(
                method: .post,
                endpoint: endpoint,
                parameters: parameters,
                files: files,
                requiresAuth: requiresAuth,
                headers: headers,
                uploadProgress: uploadProgress
            )
        }
        return try await requestJSON(
            method: .post,
            endpoint: endpoint,
            parameters: parameters,
            requiresAuth: requiresAuth,
            headers: headers
        )
    }

    func put<T: Decodable & Sendable>(
        endpoint: APIEndpoint,
        parameters: Parameters? = nil,
        files: [MultipartFile]? = nil,
        requiresAuth: Bool = true,
        headers: HTTPHeaders? = nil,
        uploadProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> T {
        if let files, !files.isEmpty {
            return try await requestMultipart(
                method: .put,
                endpoint: endpoint,
                parameters: parameters,
                files: files,
                requiresAuth: requiresAuth,
                headers: headers,
                uploadProgress: uploadProgress
            )
        }
        return try await requestJSON(
            method: .put,
            endpoint: endpoint,
            parameters: parameters,
            requiresAuth: requiresAuth,
            headers: headers
        )
    }

    func patch<T: Decodable & Sendable>(
        endpoint: APIEndpoint,
        parameters: Parameters? = nil,
        files: [MultipartFile]? = nil,
        requiresAuth: Bool = true,
        headers: HTTPHeaders? = nil,
        uploadProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> T {
        if let files, !files.isEmpty {
            return try await requestMultipart(
                method: .patch,
                endpoint: endpoint,
                parameters: parameters,
                files: files,
                requiresAuth: requiresAuth,
                headers: headers,
                uploadProgress: uploadProgress
            )
        }
        return try await requestJSON(
            method: .patch,
            endpoint: endpoint,
            parameters: parameters,
            requiresAuth: requiresAuth,
            headers: headers
        )
    }

    func delete<T: Decodable & Sendable>(
        endpoint: APIEndpoint,
        parameters: Parameters? = nil,
        requiresAuth: Bool = true,
        headers: HTTPHeaders? = nil
    ) async throws -> T {
        try await requestJSON(
            method: .delete,
            endpoint: endpoint,
            parameters: parameters,
            requiresAuth: requiresAuth,
            headers: headers
        )
    }

    // MARK: - Internal Request Pipeline

    private func requestJSON<T: Decodable & Sendable>(
        method: HTTPMethod,
        endpoint: APIEndpoint,
        parameters: Parameters?,
        requiresAuth: Bool,
        headers: HTTPHeaders?
    ) async throws -> T {
        let url = try endpoint.url(baseURL: baseURL)
        let finalHeaders = buildHeaders(requiresAuth: requiresAuth, custom: headers)
        // GET/DELETE encode parameters into the query string; POST/PUT/PATCH encode as a JSON body.
        let encoding: ParameterEncoding = (method == .get || method == .delete)
            ? URLEncoding.default
            : JSONEncoding.default

        let data: Data = try await performCancellable { [session] completion in
            session.request(
                url,
                method: method,
                parameters: parameters,
                encoding: encoding,
                headers: finalHeaders
            )
            .validate()
            .responseData(emptyResponseCodes: Self.allowedEmptyResponseCodes) { response in
                completion(Self.processResponse(response))
            }
        }
        return try Self.decode(data)
    }

    private func requestMultipart<T: Decodable & Sendable>(
        method: HTTPMethod,
        endpoint: APIEndpoint,
        parameters: Parameters?,
        files: [MultipartFile],
        requiresAuth: Bool,
        headers: HTTPHeaders?,
        uploadProgress: (@Sendable (Double) -> Void)?
    ) async throws -> T {
        let url = try endpoint.url(baseURL: baseURL)
        let finalHeaders = buildHeaders(requiresAuth: requiresAuth, custom: headers)

        let data: Data = try await performCancellable { [session] completion in
            session.upload(
                multipartFormData: { multipart in
                    parameters?.forEach { key, value in
                        multipart.append(Data("\(value)".utf8), withName: key)
                    }
                    // Files sharing the same `name` (e.g. "images[]") upload as an array on backends that expect that shape.
                    for file in files {
                        multipart.append(file.data, withName: file.name, fileName: file.fileName, mimeType: file.mimeType)
                    }
                },
                to: url,
                method: method,
                headers: finalHeaders
            )
            .uploadProgress { progress in
                uploadProgress?(progress.fractionCompleted)
            }
            .validate()
            .responseData(emptyResponseCodes: Self.allowedEmptyResponseCodes) { response in
                completion(Self.processResponse(response))
            }
        }
        return try Self.decode(data)
    }

    // MARK: - Private Helpers

    private func buildHeaders(requiresAuth: Bool, custom: HTTPHeaders?) -> HTTPHeaders {
        var headers = HTTPHeaders()
        headers.add(name: HTTPConstants.HeaderField.accept, value: HTTPConstants.HeaderValue.applicationJSON)
        headers.add(name: HTTPConstants.HeaderField.appVersion, value: AppUtility.appVersion)
        headers.add(name: HTTPConstants.HeaderField.deviceType, value: AppUtility.deviceType)
        headers.add(name: HTTPConstants.HeaderField.osVersion, value: AppUtility.osVersion)

        if requiresAuth {
            // Consumed and stripped by AuthenticationInterceptor.adapt — never sent over the wire.
            headers.add(name: AuthenticationInterceptor.requiresAuthHeaderKey, value: "1")
        }
        custom?.forEach { headers.add(name: $0.name, value: $0.value) }
        return headers
    }

    // Bridges an Alamofire completion-handler call into async/await while staying cancellable: a cancelled Task cancels the underlying Alamofire Request too.
    private func performCancellable<Value: Sendable>(
        _ build: (@escaping @Sendable (Result<Value, Error>) -> Void) -> Request
    ) async throws -> Value {
        let box = CancellableRequestBox()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Value, Error>) in
                let request = build { result in
                    continuation.resume(with: result)
                }
                box.set(request)
            }
        } onCancel: {
            box.cancel()
        }
    }

    // MARK: - Response → Domain Mapping

    // Every status code is allowed to be empty (rather than just 204/205) since real backends sometimes return 200 with an empty body; decode(_:) handles empty data correctly for any T.
    private static let allowedEmptyResponseCodes = Set(100...599)

    private static func decode<T: Decodable>(_ data: Data) throws -> T {
        if data.isEmpty {
            if let empty = EmptyResponse() as? T {
                return empty
            }
            throw APIError.unexpectedEmptyResponse
        }
        do {
            return try JSONDecoder.apiDecoder.decode(T.self, from: data)
        } catch {
            AppLogger.error("Decoding failed for \(T.self): \(error)")
            throw APIError.decodingFailed
        }
    }

    private static func processResponse(_ response: AFDataResponse<Data>) -> Result<Data, Error> {
        switch response.result {
        case .success(let data):
            return .success(data)

        case .failure(let afError):
            if afError.isExplicitlyCancelledError {
                return .failure(APIError.cancelled)
            }
            if let urlError = underlyingURLError(afError) {
                switch urlError.code {
                case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                    return .failure(APIError.noInternetConnection)
                case .timedOut:
                    return .failure(APIError.timeout)
                case .cancelled:
                    return .failure(APIError.cancelled)
                default:
                    break
                }
            }

            let statusCode = response.response?.statusCode ?? -1
            if let data = response.data, !data.isEmpty {
                return .failure(parseAPIError(statusCode: statusCode, data: data))
            }
            return .failure(mapStatusCode(statusCode, message: nil))
        }
    }

    private static func underlyingURLError(_ error: AFError) -> URLError? {
        if let urlError = error.underlyingError as? URLError { return urlError }
        if case let .sessionTaskFailed(underlying) = error { return underlying as? URLError }
        return nil
    }

    // Backends disagree on error body shape: tries {"errors": {field: [msg]}} (422), then {"message": "..."}, falling back to a generic message per status code.
    private static func parseAPIError(statusCode: Int, data: Data) -> APIError {
        struct ErrorBody: Decodable {
            let message: String?
            let success: Bool?
            let errors: [String: [String]]?
        }

        guard let body = try? JSONDecoder.apiDecoder.decode(ErrorBody.self, from: data) else {
            return mapStatusCode(statusCode, message: nil)
        }

        if statusCode == HTTPConstants.StatusCode.unprocessableEntity, let fieldErrors = body.errors, !fieldErrors.isEmpty {
            let message = body.message ?? fieldErrors.values.first?.first ?? "Validation failed."
            return .validationError(message: message, fieldErrors: fieldErrors)
        }
        return mapStatusCode(statusCode, message: body.message)
    }

    private static func mapStatusCode(_ statusCode: Int, message: String?) -> APIError {
        switch statusCode {
        case HTTPConstants.StatusCode.badRequest:
            return .badRequest(message: message)
        case HTTPConstants.StatusCode.unauthorized:
            return .unauthorized
        case HTTPConstants.StatusCode.forbidden:
            return .forbidden
        case HTTPConstants.StatusCode.notFound:
            return .notFound
        case HTTPConstants.StatusCode.unprocessableEntity:
            return .validationError(message: message ?? "Validation failed.")
        case HTTPConstants.StatusCode.tooManyRequests:
            return .serverError(statusCode: statusCode, message: message ?? "Too many requests. Please try again shortly.")
        case 500...599:
            return .serverError(statusCode: statusCode, message: message)
        default:
            if let message {
                return .apiMessage(message)
            }
            return .unknown("Request failed with status code \(statusCode).")
        }
    }
}

// MARK: - CancellableRequestBox

// Thread-safe holder making an in-flight Alamofire Request cancellable from a withTaskCancellationHandler onCancel closure, which can run concurrently with the operation.
private final class CancellableRequestBox: @unchecked Sendable {
    private let lock = NSLock()
    private var request: Request?
    private var cancelledBeforeAssigned = false

    func set(_ request: Request) {
        lock.lock()
        if cancelledBeforeAssigned {
            lock.unlock()
            request.cancel()
            return
        }
        self.request = request
        lock.unlock()
    }

    func cancel() {
        lock.lock()
        if let request {
            lock.unlock()
            request.cancel()
        } else {
            cancelledBeforeAssigned = true
            lock.unlock()
        }
    }
}
