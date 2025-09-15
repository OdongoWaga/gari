import XCTest
import Vapor
import XCTVapor
@testable import gari

final class LookupTests: APITestCase {
    
    override func setUp() async throws {
        try await super.setUp()
        seedTestData()
    }
    
    func testGetMakes() async throws {
        // When
        let response = try await makeRequest(.GET, "/makes")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let makes = try response.content.decode([LookupItemDTO].self)
        XCTAssertEqual(makes.count, 2)
        XCTAssertTrue(makes.contains { $0.name == "Toyota" && $0.id == "make-1" })
        XCTAssertTrue(makes.contains { $0.name == "Tesla" && $0.id == "make-2" })
    }
    
    func testGetModelsForMake() async throws {
        // When
        let response = try await makeRequest(.GET, "/models/make-1")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let models = try response.content.decode([LookupItemDTO].self)
        XCTAssertEqual(models.count, 1)
        XCTAssertEqual(models[0].name, "Camry")
        XCTAssertEqual(models[0].id, "model-1")
    }
    
    func testGetModelsForNonexistentMake() async throws {
        // When
        let response = try await makeRequest(.GET, "/models/nonexistent-make")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let models = try response.content.decode([LookupItemDTO].self)
        XCTAssertEqual(models.count, 0)
    }
    
    func testGetModelsForTesla() async throws {
        // When
        let response = try await makeRequest(.GET, "/models/make-2")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let models = try response.content.decode([LookupItemDTO].self)
        XCTAssertEqual(models.count, 1)
        XCTAssertEqual(models[0].name, "Model 3")
        XCTAssertEqual(models[0].id, "model-2")
    }
    
    func testMakesRequireAuthentication() async throws {
        // When - Request without authentication
        let response = try await makeRequestNoAuth(.GET, "/makes")
        
        // Then
        XCTAssertEqual(response.status, .unauthorized)
    }
    
    func testModelsRequireAuthentication() async throws {
        // When - Request without authentication
        let response = try await makeRequestNoAuth(.GET, "/models/make-1")
        
        // Then
        XCTAssertEqual(response.status, .unauthorized)
    }
}
