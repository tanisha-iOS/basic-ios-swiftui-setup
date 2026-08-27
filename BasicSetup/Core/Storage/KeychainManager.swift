import Foundation
import Security

// Synchronous by design — Security framework calls are cheap, thread-safe, and blocking already, so async would add no benefit.
struct KeychainManager: Sendable {

    static let shared = KeychainManager()

    private let service: String

    init(service: String = Bundle.main.bundleIdentifier ?? "BasicSetup") {
        self.service = service
    }

    // MARK: - Generic Data API

    @discardableResult
    func save(_ data: Data, for key: String) -> Bool {
        var query = baseQuery(for: key)
        query[kSecValueData as String] = data
        // Delete first so save behaves as an upsert.
        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }

    func readData(for key: String) -> Data? {
        var query = baseQuery(for: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess else { return nil }
        return result as? Data
    }

    @discardableResult
    func delete(for key: String) -> Bool {
        let query = baseQuery(for: key)
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    @discardableResult
    func clearAll() -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service
        ]
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    // MARK: - String convenience

    @discardableResult
    func save(_ string: String, for key: String) -> Bool {
        guard let data = string.data(using: .utf8) else { return false }
        return save(data, for: key)
    }

    func readString(for key: String) -> String? {
        guard let data = readData(for: key) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    // MARK: - Codable convenience

    @discardableResult
    func save<T: Encodable>(_ value: T, for key: String) -> Bool {
        guard let data = try? JSONEncoder.apiEncoder.encode(value) else { return false }
        return save(data, for: key)
    }

    func read<T: Decodable>(_ type: T.Type, for key: String) -> T? {
        guard let data = readData(for: key) else { return nil }
        return try? JSONDecoder.apiDecoder.decode(type, from: data)
    }

    // MARK: - Private

    private func baseQuery(for key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
    }
}

// MARK: - Token/session convenience

extension KeychainManager {

    func saveAccessToken(_ token: String) {
        save(token, for: AppConstants.KeychainKeys.accessToken)
    }

    func getAccessToken() -> String? {
        readString(for: AppConstants.KeychainKeys.accessToken)
    }

    func removeAccessToken() {
        delete(for: AppConstants.KeychainKeys.accessToken)
    }

    func saveRefreshToken(_ token: String) {
        save(token, for: AppConstants.KeychainKeys.refreshToken)
    }

    func getRefreshToken() -> String? {
        readString(for: AppConstants.KeychainKeys.refreshToken)
    }

    func removeRefreshToken() {
        delete(for: AppConstants.KeychainKeys.refreshToken)
    }

    func saveCurrentUser(_ user: AuthUser) {
        save(user, for: AppConstants.KeychainKeys.currentUser)
    }

    func getCurrentUser() -> AuthUser? {
        read(AuthUser.self, for: AppConstants.KeychainKeys.currentUser)
    }

    func clearSession() {
        removeAccessToken()
        removeRefreshToken()
        delete(for: AppConstants.KeychainKeys.currentUser)
    }
}
