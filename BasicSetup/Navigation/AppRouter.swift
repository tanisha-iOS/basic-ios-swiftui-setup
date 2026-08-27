import SwiftUI

@MainActor
@Observable
final class AppRouter {

    // MARK: - State

    var path = NavigationPath()
    var presentedSheet: AppRoute?
    var presentedFullScreenCover: AppRoute?
    var alert: AlertMessage?

    // MARK: - Navigation

    func push(_ route: AppRoute) {
        path.append(route)
    }

    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    func popToRoot() {
        path = NavigationPath()
    }

    func presentSheet(_ route: AppRoute) {
        presentedSheet = route
    }

    func presentFullScreen(_ route: AppRoute) {
        presentedFullScreenCover = route
    }

    func dismiss() {
        presentedSheet = nil
        presentedFullScreenCover = nil
    }

    func showAlert(_ alert: AlertMessage) {
        self.alert = alert
    }

    // The URL → AppRoute mapping is product-specific and left for that integration (e.g. BasicSetupApp.onOpenURL) — this is just the routing plumbing.
    func handleDeepLink(_ route: AppRoute) {
        dismiss()
        popToRoot()
        push(route)
    }
}

// MARK: - AlertMessage

struct AlertMessage: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    var confirmTitle: String = "OK"
    var cancelTitle: String? = nil
    var isDestructive: Bool = false
    var onConfirm: (() -> Void)? = nil
}
