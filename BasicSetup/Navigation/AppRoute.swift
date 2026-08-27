import SwiftUI

// One Hashable enum for every route makes deep linking straightforward later — a URL maps to an AppRoute the same way an in-app tap does.
enum AppRoute: Hashable, Identifiable {
    case login
    case home
    case profile
    case detail(id: String)

    // Lets AppRoute back .sheet(item:)/.fullScreenCover(item:) directly since it's already Hashable.
    var id: Self { self }
}

// MARK: - Destination

extension AppRoute {

    // @MainActor because each destination View's @State ViewModel is main-actor isolated, which makes the View's init main-actor isolated too.
    @MainActor
    @ViewBuilder
    func destinationView() -> some View {
        switch self {
        case .login:
            LoginView()
        case .home:
            HomeView()
        case .profile:
            ProfileView()
        case .detail(let id):
            Text("Detail #\(id)")
                .navigationTitle("Detail")
        }
    }
}
