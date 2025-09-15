import XCTest
import Vapor
import XCTVapor
@testable import gari

final class SearchTests: APITestCase {
    
    override func setUp() async throws {
        try await super.setUp()
        InMemoryStore.shared.cars.removeAll()
        seedTestData()
        
        // Add more cars for search testing
        let car2 = CarDTO(
            id: "car-2",
            makeId: "make-2",
            modelId: "model-2",
            makeName: "Tesla",
            modelName: "Model 3",
            year: 2022,
            mileage: 8000,
            price: 45000.0,
            fuelType: InMemoryStore.shared.fuelTypes.first(where: { $0.name == "Electric" }),
            bodyType: InMemoryStore.shared.bodyTypes.first,
            driveWheels: InMemoryStore.shared.driveWheels.first,
            condition: "used",
            images: [],
            sellerId: testUser.id,
            createdAt: Date()
        )
        InMemoryStore.shared.cars.append(car2)
    }
    
    func testSearchCars() async throws {
        // When
        let response = try await makeRequest(.GET, "/search?q=toyota")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let responseData = try response.content.decode(SearchResponseDTO.self)
        XCTAssertEqual(responseData.cars.count, 1)
        XCTAssertEqual(responseData.cars[0].makeName, "Toyota")
        XCTAssertEqual(responseData.pagination.total, 1)
    }
    
    func testSearchCarsModelName() async throws {
        // When
        let response = try await makeRequest(.GET, "/search?q=model")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let responseData = try response.content.decode(SearchResponseDTO.self)
        // Only Tesla Model 3 contains "model"
        XCTAssertEqual(responseData.cars.count, 1)
        XCTAssertEqual(responseData.cars[0].modelName, "Model 3")
        XCTAssertEqual(responseData.pagination.total, 1)
    }
    
    func testSearchCarsNoResults() async throws {
        // When
        let response = try await makeRequest(.GET, "/search?q=nonexistent")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let responseData = try response.content.decode(SearchResponseDTO.self)
        XCTAssertEqual(responseData.cars.count, 0)
        XCTAssertEqual(responseData.pagination.total, 0)
    }
    
    func testSearchWithPagination() async throws {
        // Given - Add more cars that match search
        for i in 3...5 {
            let car = CarDTO(
                id: "car-\(i)",
                makeId: "make-1",
                modelId: "model-1",
                makeName: "Toyota",
                modelName: "Camry",
                year: 2020 + i,
                mileage: 10000 + i * 1000,
                price: 20000.0 + Double(i * 1000),
                fuelType: InMemoryStore.shared.fuelTypes.first,
                bodyType: InMemoryStore.shared.bodyTypes.first,
                driveWheels: InMemoryStore.shared.driveWheels.first,
                condition: "used",
                images: [],
                sellerId: testUser.id,
                createdAt: Date()
            )
            InMemoryStore.shared.cars.append(car)
        }
        
        // When
        let response = try await makeRequest(.GET, "/search?q=toyota&page=1&limit=2")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let responseData = try response.content.decode(SearchResponseDTO.self)
        XCTAssertEqual(responseData.cars.count, 2)
        XCTAssertEqual(responseData.pagination.page, 1)
        XCTAssertEqual(responseData.pagination.limit, 2)
        XCTAssertEqual(responseData.pagination.total, 4)
        XCTAssertEqual(responseData.pagination.totalPages, 2)
    }
    
    func testSearchDoesNotRequireAuthentication() async throws {
        // When - Request without authentication
        let response = try await makeRequest(.GET, "/search?q=toyota")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let responseData = try response.content.decode(SearchResponseDTO.self)
        XCTAssertEqual(responseData.cars.count, 1)
    }
}
