import Foundation

@MainActor
@Observable
final class HomeViewModel {

    // MARK: - State

    private(set) var state: ViewState<[UserModel]> = .idle
    private(set) var users: [UserModel] = []
    private(set) var pagination: PaginationInfo?
    private(set) var isLoadingNextPage = false
    var toast: ToastMessage?

    private let userService: UserServiceProtocol
    private var currentPage = 0

    // MARK: - Initialization

    init(userService: UserServiceProtocol = UserService()) {
        self.userService = userService
    }

    // MARK: - Loading

    func loadFirstPage() async {
        currentPage = 1
        state = .loading
        do {
            let result = try await userService.fetchUsers(page: currentPage, pageSize: AppConstants.Defaults.pageSize)
            users = result.items
            pagination = result.pagination
            state = users.isEmpty ? .empty : .loaded(users)
        } catch let error as APIError {
            state = .error(error)
        } catch {
            state = .error(.unknown(error.localizedDescription))
        }
    }

    // Call from UserCell's .onAppear. No-ops if a page is already in flight or there's no next page.
    func loadNextPageIfNeeded(currentItem item: UserModel) async {
        guard let currentPagination = pagination, currentPagination.hasNextPage, !isLoadingNextPage else { return }
        guard let index = users.firstIndex(where: { $0.id == item.id }) else { return }

        let prefetchWindow = 3
        guard index >= users.count - prefetchWindow else { return }

        isLoadingNextPage = true
        defer { isLoadingNextPage = false }

        do {
            let nextPage = currentPage + 1
            let result = try await userService.fetchUsers(page: nextPage, pageSize: AppConstants.Defaults.pageSize)
            currentPage = nextPage
            users.append(contentsOf: result.items)
            pagination = result.pagination
            state = .loaded(users)
        } catch let error as APIError {
            // Keeps the already-loaded list visible rather than replacing it with a full error state over a failed page 2+ fetch.
            toast = ToastMessage(style: .error, message: error.userMessage)
        } catch {
            toast = ToastMessage(style: .error, message: APIError.unknown(error.localizedDescription).userMessage)
        }
    }
}
