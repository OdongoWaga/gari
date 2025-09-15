import XCTest
import Vapor
import XCTVapor
@testable import gari

final class UsersTests: APITestCase {
    func testGetCurrentUserSuccess() async throws {
        let response = try await makeRequest(.GET, "/users/me")
        XCTAssertEqual(response.status, .ok)
        let user = try response.content.decode(UserDTO.self)
        XCTAssertEqual(user.id, testUser.id)
        XCTAssertEqual(user.email, testUser.email)
        XCTAssertEqual(user.role, testUser.role)
    }

    func testGetCurrentUserUnauthorized() async throws {
        let response = try await makeRequestNoAuth(.GET, "/users/me")
        XCTAssertEqual(response.status, .unauthorized)
    }

    func testGetCurrentUserWithInvalidToken() async throws {
        var headers = HTTPHeaders()
        headers.add(name: .authorization, value: "Bearer invalid.token")
        let response = try await makeRequestNoAuth(.GET, "/users/me", headers: headers)
        XCTAssertEqual(response.status, .unauthorized)
    }
}


