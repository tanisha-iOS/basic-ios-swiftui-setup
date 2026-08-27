import Foundation

/// App-wide, non-networking constants.
enum AppConstants {

    enum UserDefaultsKeys {
        static let hasCompletedOnboarding = "app.hasCompletedOnboarding"
        static let selectedLanguage = "app.selectedLanguage"
        static let isFirstLaunch = "app.isFirstLaunch"
    }

    enum KeychainKeys {
        static let accessToken = "auth.accessToken"
        static let refreshToken = "auth.refreshToken"
        static let currentUser = "auth.currentUser"
    }

    enum Defaults {
        static let pageSize = 20
        static let toastDuration: TimeInterval = 2.5
        static let requestTimeout: TimeInterval = 30
        static let resourceTimeout: TimeInterval = 60
    }
}
