import SwiftUI

// @MainActor because both dependencies configured below are @MainActor-isolated.
@main
@MainActor
struct BasicSetupApp: App {

    // MARK: - Initialization

    init() {
        APIManager.shared.configure(sessionExpirationHandler: AuthenticationState.shared)
        NetworkMonitor.shared.startMonitoring()
    }

    // MARK: - Scene

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
