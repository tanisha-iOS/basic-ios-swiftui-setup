import Foundation
import Alamofire

// The seam Service types depend on instead of the concrete APIManager, so they can be unit-tested against a stub without touching the network.
// Protocol requirements can't carry default parameter values, so every argument is required here — APIManager exposes convenience overloads with defaults for direct calls.
protocol APIClientProtocol: Sendable {

    func get<T: Decodable & Sendable>(
        endpoint: APIEndpoint,
        parameters: Parameters?,
        requiresAuth: Bool,
        headers: HTTPHeaders?
    ) async throws -> T

    // files: nil sends a plain JSON body; a non-empty array switches to multipart/form-data.
    func post<T: Decodable & Sendable>(
        endpoint: APIEndpoint,
        parameters: Parameters?,
        files: [MultipartFile]?,
        requiresAuth: Bool,
        headers: HTTPHeaders?,
        uploadProgress: (@Sendable (Double) -> Void)?
    ) async throws -> T

    func put<T: Decodable & Sendable>(
        endpoint: APIEndpoint,
        parameters: Parameters?,
        files: [MultipartFile]?,
        requiresAuth: Bool,
        headers: HTTPHeaders?,
        uploadProgress: (@Sendable (Double) -> Void)?
    ) async throws -> T

    func patch<T: Decodable & Sendable>(
        endpoint: APIEndpoint,
        parameters: Parameters?,
        files: [MultipartFile]?,
        requiresAuth: Bool,
        headers: HTTPHeaders?,
        uploadProgress: (@Sendable (Double) -> Void)?
    ) async throws -> T

    func delete<T: Decodable & Sendable>(
        endpoint: APIEndpoint,
        parameters: Parameters?,
        requiresAuth: Bool,
        headers: HTTPHeaders?
    ) async throws -> T
}
