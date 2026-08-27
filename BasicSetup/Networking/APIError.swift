import Foundation

// APIManager translates every failure into one of these cases so nothing above Networking inspects raw AFError/URLError.
enum APIError: Error, Equatable, Sendable {
    case invalidURL
    case noInternetConnection
    case timeout
    case cancelled
    case badRequest(message: String?)
    case unauthorized
    case forbidden
    case notFound
    case validationError(message: String, fieldErrors: [String: [String]]? = nil)
    case serverError(statusCode: Int, message: String?)
    case decodingFailed
    case encodingFailed
    case unexpectedEmptyResponse
    case apiMessage(String)
    case unknown(String)

    // MARK: - User-Facing Message

    var userMessage: String {
        switch self {
        case .invalidURL:
            return "Something went wrong while preparing this request."
        case .noInternetConnection:
            return "No internet connection. Please check your network and try again."
        case .timeout:
            return "The request timed out. Please try again."
        case .cancelled:
            return "The request was cancelled."
        case .badRequest(let message):
            return message ?? "This request couldn't be processed. Please check your input and try again."
        case .unauthorized:
            return "Your session has expired. Please sign in again."
        case .forbidden:
            return "You don't have permission to perform this action."
        case .notFound:
            return "The requested resource could not be found."
        case .validationError(let message, _):
            return message
        case .serverError(_, let message):
            return message ?? "Something went wrong on our end. Please try again later."
        case .decodingFailed:
            return "We received an unexpected response. Please try again."
        case .encodingFailed:
            return "Something went wrong while preparing this request."
        case .unexpectedEmptyResponse:
            return "We received an empty response. Please try again."
        case .apiMessage(let message):
            return message
        case .unknown(let message):
            return message.isEmpty ? "Something went wrong. Please try again." : message
        }
    }

    // MARK: - Retry

    var isRetryable: Bool {
        switch self {
        case .noInternetConnection, .timeout, .serverError:
            return true
        default:
            return false
        }
    }
}
