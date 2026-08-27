import Foundation
import Alamofire

// requiresAuth deliberately isn't a per-case flag here — it stays an explicit parameter on the APIManager call so it's always visible at the call site.
enum APIEndpoint {
    case login
    case refreshToken
    case profile
    case updateProfile
    case uploadProfile
    case deleteAccount
    case users

    // MARK: - Path / Method

    var path: String {
        switch self {
        case .login: return APIConstants.Path.login
        case .refreshToken: return APIConstants.Path.refreshToken
        case .profile: return APIConstants.Path.profile
        case .updateProfile: return APIConstants.Path.updateProfile
        case .uploadProfile: return APIConstants.Path.uploadProfile
        case .deleteAccount: return APIConstants.Path.deleteAccount
        case .users: return APIConstants.Path.users
        }
    }

    var method: HTTPMethod {
        switch self {
        case .login, .refreshToken, .uploadProfile: return .post
        case .profile, .users: return .get
        case .updateProfile: return .put
        case .deleteAccount: return .delete
        }
    }

    // MARK: - URL

    func url(baseURL: URL) throws -> URL {
        guard let url = URL(string: path, relativeTo: baseURL) else {
            throw APIError.invalidURL
        }
        return url
    }
}
