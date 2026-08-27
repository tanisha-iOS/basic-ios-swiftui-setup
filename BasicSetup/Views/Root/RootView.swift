import SwiftUI

// The single place that decides Login vs. Home (from AuthenticationState.status) — no other View decides this independently.
struct RootView: View {
    @State private var router = AppRouter()
    private let authState = AuthenticationState.shared

    // MARK: - Body

    var body: some View {
        Group {
            switch authState.status {
            case .checking:
                SplashView()
            case .unauthenticated:
                NavigationStack(path: $router.path) {
                    LoginView()
                        .navigationDestination(for: AppRoute.self) { route in
                            route.destinationView()
                        }
                }
            case .authenticated:
                NavigationStack(path: $router.path) {
                    HomeView()
                        .navigationDestination(for: AppRoute.self) { route in
                            route.destinationView()
                        }
                }
            }
        }
        .environment(router)
        .sheet(item: $router.presentedSheet) { route in
            route.destinationView()
        }
        .fullScreenCover(item: $router.presentedFullScreenCover) { route in
            route.destinationView()
        }
        .alert(
            router.alert?.title ?? "",
            isPresented: isRouterAlertPresented,
            presenting: router.alert,
            actions: routerAlertActions,
            message: { Text($0.message) }
        )
        .task {
            await authState.restoreSession()
        }
        .onChange(of: authState.status) { _, _ in
            // A login/logout should never leave stale pushed screens behind.
            router.popToRoot()
        }
    }

    // MARK: - Router Alert

    private var isRouterAlertPresented: Binding<Bool> {
        Binding(
            get: { router.alert != nil },
            set: { isPresented in if !isPresented { router.alert = nil } }
        )
    }

    @ViewBuilder
    private func routerAlertActions(_ alert: AlertMessage) -> some View {
        if let cancelTitle = alert.cancelTitle {
            Button(cancelTitle, role: .cancel) {}
        }
        Button(alert.confirmTitle, role: alert.isDestructive ? .destructive : nil) {
            alert.onConfirm?()
        }
    }
}

#Preview {
    RootView()
}
