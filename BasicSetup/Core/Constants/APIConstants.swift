import Foundation

// Base URLs live in AppEnvironment (AppConfiguration.swift), not here, so switching environments never touches endpoint code.
enum APIConstants {

    enum Path {
        static let login = "/login"
        static let refreshToken = "/refresh-token"
        static let profile = "/profile"
        static let updateProfile = "/profile"
        static let uploadProfile = "/profile/upload"
        static let deleteAccount = "/account"
        static let users = "/users"
    }

    enum QueryKey {
        static let page = "page"
        static let limit = "limit"
    }

    enum MultipartFieldName {
        static let file = "file"
    }
}
