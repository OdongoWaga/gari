import XCTest
import Vapor
import XCTVapor
@testable import gari

final class AuthenticationTests: APITestCase {
    
    func testLoginSuccess() async throws {
        // Given
        let loginRequest = ["email": testUser.email, "password": "password123"]
        let body = try JSONEncoder().encodeAsByteBuffer(loginRequest, allocator: app.allocator)
        var headers = HTTPHeaders()
        headers.contentType = .json
        
        // When
        let response = try await makeRequest(.POST, "/auth/login", headers: headers, body: body)
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let responseBody = try response.content.decode([String: String].self)
        XCTAssertNotNil(responseBody["accessToken"])
        XCTAssertNotNil(responseBody["refreshToken"])
    }
    
    func testLoginInvalidCredentials() async throws {
        // Given
        let loginRequest = ["email": "invalid@example.com", "password": "wrongpassword"]
        let body = try JSONEncoder().encodeAsByteBuffer(loginRequest, allocator: app.allocator)
        var headers = HTTPHeaders()
        headers.contentType = .json
        
        // When
        let response = try await makeRequest(.POST, "/auth/login", headers: headers, body: body)
        
        // Then
        XCTAssertEqual(response.status, .badRequest)
        
        let errorResponse = try response.content.decode([String: [String: String]].self)
        XCTAssertEqual(errorResponse["error"]?["code"], "Bad Request")
        XCTAssertEqual(errorResponse["error"]?["message"], "Invalid credentials")
    }
    
    func testRefreshToken() async throws {
        // Given - Create a refresh token
        let refreshPayload = RefreshTokenPayload(
            subject: .init(value: testUser.id),
            expiration: .init(value: Date().addingTimeInterval(7 * 24 * 3600))
        )
        let refreshToken = try app.jwt.signers.sign(refreshPayload)
        let refreshRequest = ["refreshToken": refreshToken]
        let body = try JSONEncoder().encodeAsByteBuffer(refreshRequest, allocator: app.allocator)
        var headers = HTTPHeaders()
        headers.contentType = .json
        
        // When
        let response = try await makeRequest(.POST, "/auth/refresh", headers: headers, body: body)
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let responseBody = try response.content.decode([String: String].self)
        XCTAssertNotNil(responseBody["accessToken"])
    }
    
    func testRefreshTokenInvalid() async throws {
        // Given
        let refreshRequest = ["refreshToken": "invalid.token.here"]
        let body = try JSONEncoder().encodeAsByteBuffer(refreshRequest, allocator: app.allocator)
        var headers = HTTPHeaders()
        headers.contentType = .json
        
        // When
        let response = try await makeRequest(.POST, "/auth/refresh", headers: headers, body: body)
        
        // Then - invalid token verification fails before guard => 400
        XCTAssertEqual(response.status, .badRequest)
    }
    
    func testProtectedEndpointWithValidToken() async throws {
        // When
        let response = try await makeRequest(.GET, "/users/me")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let user = try response.content.decode(UserDTO.self)
        XCTAssertEqual(user.id, testUser.id)
        XCTAssertEqual(user.email, testUser.email)
    }
    
    func testProtectedEndpointWithoutToken() async throws {
        // When
        let response = try await makeRequestNoAuth(.GET, "/users/me")
        
        // Then - guard middleware returns 401 when no token is provided
        XCTAssertEqual(response.status, .unauthorized)
    }
    
    func testProtectedEndpointWithInvalidToken() async throws {
        // Given
        var headers = HTTPHeaders()
        headers.add(name: .authorization, value: "Bearer invalid.token.here")
        
        // When
        let response = try await makeRequestNoAuth(.GET, "/users/me", headers: headers)
        
        // Then - invalid token verification fails => 400
        XCTAssertEqual(response.status, .badRequest)
    }
}
