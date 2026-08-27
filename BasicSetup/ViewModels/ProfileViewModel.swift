import Foundation

@MainActor
@Observable
final class ProfileViewModel {

    // MARK: - State

    private(set) var state: ViewState<UserModel> = .idle
    var name = ""
    var bio = ""
    private(set) var isSaving = false
    private(set) var isUploading = false
    private(set) var uploadProgress: Double = 0
    var toast: ToastMessage?
    var alert: AlertMessage?

    private let userService: UserServiceProtocol
    private let authState: AuthenticationState

    // MARK: - Initialization

    init(userService: UserServiceProtocol = UserService(), authState: AuthenticationState = .shared) {
        self.userService = userService
        self.authState = authState
    }

    // MARK: - Actions

    func loadProfile() async {
        state = .loading
        do {
            let user = try await userService.fetchProfile()
            name = user.name
            bio = user.bio ?? ""
            state = .loaded(user)
        } catch let error as APIError {
            state = .error(error)
        } catch {
            state = .error(.unknown(error.localizedDescription))
        }
    }

    func saveProfile() async {
        isSaving = true
        defer { isSaving = false }
        do {
            let updated = try await userService.updateProfile(name: name, bio: bio.isBlank ? nil : bio)
            state = .loaded(updated)
            toast = ToastMessage(style: .success, message: "Profile updated.")
        } catch let error as APIError {
            toast = ToastMessage(style: .error, message: error.userMessage)
        } catch {
            toast = ToastMessage(style: .error, message: APIError.unknown(error.localizedDescription).userMessage)
        }
    }

    func uploadMedia(_ files: [MultipartFile]) async {
        guard !files.isEmpty else { return }
        isUploading = true
        uploadProgress = 0
        defer { isUploading = false }

        do {
            // Alamofire's progress callback fires off the main thread, so each update hops back onto @MainActor explicitly.
            let response = try await userService.uploadProfileMedia(files: files) { [weak self] progress in
                Task { @MainActor in
                    self?.uploadProgress = progress
                }
            }
            toast = ToastMessage(
                style: response.success ? .success : .error,
                message: response.message ?? "Upload complete."
            )
        } catch let error as APIError {
            toast = ToastMessage(style: .error, message: error.userMessage)
        } catch {
            toast = ToastMessage(style: .error, message: APIError.unknown(error.localizedDescription).userMessage)
        }
    }

    func confirmLogout() {
        alert = AlertMessage(
            title: "Log Out",
            message: "Are you sure you want to log out?",
            confirmTitle: "Log Out",
            cancelTitle: "Cancel",
            isDestructive: true,
            onConfirm: { [authState] in
                authState.logout()
            }
        )
    }
}
