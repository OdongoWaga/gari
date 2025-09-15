import XCTest
import Vapor
import XCTVapor
@testable import gari

final class SystemTests: APITestCase {
    
    func testHealthCheck() async throws {
        // When
        let response = try await makeRequest(.GET, "/health")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let healthResponse = try response.content.decode([String: String].self)
        XCTAssertEqual(healthResponse["status"], "ok")
    }
    
    func testHealthCheckDoesNotRequireAuth() async throws {
        // When - Make request without authentication
        let response = try await makeRequest(.GET, "/health")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let healthResponse = try response.content.decode([String: String].self)
        XCTAssertEqual(healthResponse["status"], "ok")
    }
}
