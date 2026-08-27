import Foundation

/// HTTP header names, values and status codes used across the networking layer.
enum HTTPConstants {

    enum HeaderField {
        static let accept = "Accept"
        static let contentType = "Content-Type"
        static let authorization = "Authorization"
        static let appVersion = "App-Version"
        static let deviceType = "Device-Type"
        static let osVersion = "OS-Version"
    }

    enum HeaderValue {
        static let applicationJSON = "application/json"
        static func bearer(_ token: String) -> String { "Bearer \(token)" }
    }

    enum StatusCode {
        static let ok = 200
        static let created = 201
        static let noContent = 204
        static let badRequest = 400
        static let unauthorized = 401
        static let forbidden = 403
        static let notFound = 404
        static let unprocessableEntity = 422
        static let tooManyRequests = 429
        static let internalServerError = 500
        static let badGateway = 502
        static let serviceUnavailable = 503
        static let gatewayTimeout = 504
    }
}
