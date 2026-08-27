import Foundation
import Alamofire

// APIManager is the only consumer — never create a second Alamofire.Session (the token-refresh coordinator's own bare session in RequestInterceptor.swift is deliberate, to avoid a circular dependency on the authenticated session).
enum NetworkSession {

    static func makeSession(interceptor: RequestInterceptor) -> Session {
        let configuration = URLSessionConfiguration.af.default
        configuration.timeoutIntervalForRequest = AppConstants.Defaults.requestTimeout
        configuration.timeoutIntervalForResource = AppConstants.Defaults.resourceTimeout
        configuration.waitsForConnectivity = false

        let eventMonitors: [EventMonitor] = AppConfiguration.isLoggingEnabled ? [NetworkLogger()] : []

        return Session(
            configuration: configuration,
            interceptor: interceptor,
            eventMonitors: eventMonitors
        )
    }
}

// MARK: - NetworkLogger

// Redacts the Authorization header so tokens never hit the console/device log, even in DEBUG.
final class NetworkLogger: EventMonitor {
    let queue = DispatchQueue(label: "com.basicsetup.networklogger")

    func requestDidResume(_ request: Request) {
        let method = request.request?.httpMethod ?? "?"
        let url = request.request?.url?.absoluteString ?? "?"
        AppLogger.network("➡️ \(method) \(url)")

        if let headers = request.request?.allHTTPHeaderFields {
            AppLogger.network("   Headers: \(redactedHeaders(headers))")
        }
        if let body = request.request?.httpBody {
            AppLogger.network("   Body: \(body.prettyPrintedJSON)")
        }
    }

    func request<Value: Sendable>(_ request: DataRequest, didParseResponse response: AFDataResponse<Value>) {
        let url = request.request?.url?.absoluteString ?? "?"
        let statusCode = response.response?.statusCode ?? -1
        switch response.result {
        case .success:
            AppLogger.network("⬅️ \(statusCode) \(url)")
        case .failure(let error):
            AppLogger.network("⬅️ ❌ \(statusCode) \(url) — \(error.localizedDescription)")
        }
    }

    private func redactedHeaders(_ headers: [String: String]) -> [String: String] {
        var copy = headers
        if copy[HTTPConstants.HeaderField.authorization] != nil {
            copy[HTTPConstants.HeaderField.authorization] = "<redacted>"
        }
        return copy
    }
}
