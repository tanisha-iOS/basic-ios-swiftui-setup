import XCTest
@testable import BasicSetup

final class KeychainManagerTests: XCTestCase {

    // Own `service` namespace per test so tests can't interfere with each other or touch production Keychain data.
    private func makeSUT() -> KeychainManager {
        KeychainManager(service: "com.basicsetup.tests.\(UUID().uuidString)")
    }

    func test_saveAndReadString() {
        let sut = makeSUT()
        XCTAssertTrue(sut.save("hello", for: "greeting"))
        XCTAssertEqual(sut.readString(for: "greeting"), "hello")
    }

    func test_readMissingKey_returnsNil() {
        let sut = makeSUT()
        XCTAssertNil(sut.readString(for: "does-not-exist"))
    }

    func test_saveOverwritesExistingValue() {
        let sut = makeSUT()
        XCTAssertTrue(sut.save("first", for: "key"))
        XCTAssertTrue(sut.save("second", for: "key"))
        XCTAssertEqual(sut.readString(for: "key"), "second")
    }

    func test_delete_removesValue() {
        let sut = makeSUT()
        sut.save("hello", for: "greeting")
        XCTAssertTrue(sut.delete(for: "greeting"))
        XCTAssertNil(sut.readString(for: "greeting"))
    }

    func test_accessTokenConvenienceMethods() {
        let sut = makeSUT()
        sut.saveAccessToken("token-123")
        XCTAssertEqual(sut.getAccessToken(), "token-123")
        sut.removeAccessToken()
        XCTAssertNil(sut.getAccessToken())
    }

    func test_clearSession_removesAllSessionData() {
        let sut = makeSUT()
        sut.saveAccessToken("token-123")
        sut.saveRefreshToken("refresh-456")
        sut.saveCurrentUser(AuthUser(id: 1, name: "Jane", email: "jane@example.com"))

        sut.clearSession()

        XCTAssertNil(sut.getAccessToken())
        XCTAssertNil(sut.getRefreshToken())
        XCTAssertNil(sut.getCurrentUser())
    }

    func test_saveAndReadCodableValue() {
        let sut = makeSUT()
        let user = AuthUser(id: 42, name: "Jane", email: "jane@example.com")
        XCTAssertTrue(sut.save(user, for: "user"))
        XCTAssertEqual(sut.read(AuthUser.self, for: "user"), user)
    }
}
