import Foundation
import Alamofire

protocol UserServiceProtocol: Sendable {
    func fetchProfile() async throws -> UserModel
    func updateProfile(name: String, bio: String?) async throws -> UserModel
    func uploadProfileMedia(files: [MultipartFile], uploadProgress: (@Sendable (Double) -> Void)?) async throws -> UploadResponse
    func fetchUsers(page: Int, pageSize: Int) async throws -> PaginatedResult<UserModel>
    func deleteAccount() async throws
}

struct UserService: UserServiceProtocol {

    private let apiClient: APIClientProtocol

    init(apiClient: APIClientProtocol = APIManager.shared) {
        self.apiClient = apiClient
    }

    func fetchProfile() async throws -> UserModel {
        try await apiClient.get(
            endpoint: .profile,
            parameters: nil,
            requiresAuth: true,
            headers: nil
        )
    }

    func updateProfile(name: String, bio: String?) async throws -> UserModel {
        var parameters: Parameters = ["name": name]
        if let bio { parameters["bio"] = bio }
        return try await apiClient.put(
            endpoint: .updateProfile,
            parameters: parameters,
            files: nil,
            requiresAuth: true,
            headers: nil,
            uploadProgress: nil
        )
    }

    func uploadProfileMedia(
        files: [MultipartFile],
        uploadProgress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> UploadResponse {
        try await apiClient.post(
            endpoint: .uploadProfile,
            parameters: nil,
            files: files,
            requiresAuth: true,
            headers: nil,
            uploadProgress: uploadProgress
        )
    }

    func fetchUsers(page: Int, pageSize: Int = AppConstants.Defaults.pageSize) async throws -> PaginatedResult<UserModel> {
        let parameters: Parameters = [
            APIConstants.QueryKey.page: page,
            APIConstants.QueryKey.limit: pageSize
        ]
        return try await apiClient.get(
            endpoint: .users,
            parameters: parameters,
            requiresAuth: true,
            headers: nil
        )
    }

    func deleteAccount() async throws {
        let _: EmptyResponse = try await apiClient.delete(
            endpoint: .deleteAccount,
            parameters: nil,
            requiresAuth: true,
            headers: nil
        )
    }
}
