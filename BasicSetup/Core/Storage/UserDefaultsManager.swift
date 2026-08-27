import Foundation

// Non-sensitive app preferences only — tokens/passwords/session data go through KeychainManager instead.
struct UserDefaultsManager: Sendable {

    static let shared = UserDefaultsManager()

    // nonisolated(unsafe): UserDefaults is thread-safe by contract even where the SDK overlay doesn't annotate it Sendable.
    private nonisolated(unsafe) let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var hasCompletedOnboarding: Bool {
        get { defaults.bool(forKey: AppConstants.UserDefaultsKeys.hasCompletedOnboarding) }
        nonmutating set { defaults.set(newValue, forKey: AppConstants.UserDefaultsKeys.hasCompletedOnboarding) }
    }

    var selectedLanguage: String? {
        get { defaults.string(forKey: AppConstants.UserDefaultsKeys.selectedLanguage) }
        nonmutating set { defaults.set(newValue, forKey: AppConstants.UserDefaultsKeys.selectedLanguage) }
    }

    var isFirstLaunch: Bool {
        get { !defaults.bool(forKey: AppConstants.UserDefaultsKeys.isFirstLaunch) }
        nonmutating set { defaults.set(!newValue, forKey: AppConstants.UserDefaultsKeys.isFirstLaunch) }
    }
}
