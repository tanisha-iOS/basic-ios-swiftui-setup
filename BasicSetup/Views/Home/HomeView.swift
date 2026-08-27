import SwiftUI

struct HomeView: View {
    @State private var viewModel = HomeViewModel()
    @Environment(AppRouter.self) private var router

    var body: some View {
        Group {
            switch viewModel.state {
            case .idle:
                Color.clear
            case .loading:
                LoadingView(message: "Loading users...")
            case .loaded, .empty:
                if viewModel.users.isEmpty {
                    EmptyStateView(systemImage: "person.3", title: "No users", message: "There are no users to display yet.")
                } else {
                    userList
                }
            case .error(let error):
                ErrorView(message: error.userMessage) {
                    Task { await viewModel.loadFirstPage() }
                }
            }
        }
        .navigationTitle("Home")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    router.push(.profile)
                } label: {
                    Image(systemName: "person.crop.circle")
                }
            }
        }
        .task {
            if case .idle = viewModel.state {
                await viewModel.loadFirstPage()
            }
        }
        .toast($viewModel.toast)
    }

    private var userList: some View {
        List(viewModel.users) { user in
            UserCell(user: user)
                .task {
                    await viewModel.loadNextPageIfNeeded(currentItem: user)
                }
        }
        .listStyle(.plain)
        .refreshable {
            await viewModel.loadFirstPage()
        }
        .overlay(alignment: .bottom) {
            if viewModel.isLoadingNextPage {
                ProgressView()
                    .padding(.bottom, 12)
            }
        }
    }
}

#Preview {
    NavigationStack {
        HomeView()
    }
    .environment(AppRouter())
}
