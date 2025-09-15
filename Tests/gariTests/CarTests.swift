import XCTest
import Vapor
import VaporTesting
@testable import gari

final class CarTests: APITestCase {
    
    override func setUp() async throws {
        try await super.setUp()
        seedTestData()
    }
    
    func testGetFuelTypes() async throws {
        // When
        let response = try await makeRequest(.GET, "/cars/fuel-types")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let fuelTypes = try response.content.decode([LookupItemDTO].self)
        XCTAssertEqual(fuelTypes.count, 2)
        XCTAssertTrue(fuelTypes.contains { $0.name == "Electric" })
        XCTAssertTrue(fuelTypes.contains { $0.name == "Gasoline" })
    }
    
    func testGetBodyTypes() async throws {
        // When
        let response = try await makeRequest(.GET, "/cars/body-types")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let bodyTypes = try response.content.decode([LookupItemDTO].self)
        XCTAssertEqual(bodyTypes.count, 2)
        XCTAssertTrue(bodyTypes.contains { $0.name == "Sedan" })
        XCTAssertTrue(bodyTypes.contains { $0.name == "SUV" })
    }
    
    func testGetDriveWheels() async throws {
        // When
        let response = try await makeRequest(.GET, "/cars/drive-wheels")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let driveWheels = try response.content.decode([LookupItemDTO].self)
        XCTAssertEqual(driveWheels.count, 2)
        XCTAssertTrue(driveWheels.contains { $0.name == "AWD" })
        XCTAssertTrue(driveWheels.contains { $0.name == "FWD" })
    }
    
    func testFilterCarsByMakeAndModel() async throws {
        // When
        let response = try await makeRequest(.GET, "/cars/filter/make-1/model-1")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let carListResponse = try response.content.decode(CarListResponseDTO.self)
        XCTAssertEqual(carListResponse.items.count, 1)
        XCTAssertEqual(carListResponse.items[0].makeName, "Toyota")
        XCTAssertEqual(carListResponse.items[0].modelName, "Camry")
        XCTAssertEqual(carListResponse.pagination.total, 1)
    }
    
    func testFilterCarsNoResults() async throws {
        // When
        let response = try await makeRequest(.GET, "/cars/filter/nonexistent-make/nonexistent-model")
        
        // Then
        XCTAssertEqual(response.status, .noContent)
    }
    
    func testFilterCarsWithPagination() async throws {
        // Given - Add more test cars
        for i in 2...5 {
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
        let response = try await makeRequest(.GET, "/cars/filter/make-1/model-1?page=1&limit=2")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let carListResponse = try response.content.decode(CarListResponseDTO.self)
        XCTAssertEqual(carListResponse.items.count, 2)
        XCTAssertEqual(carListResponse.pagination.page, 1)
        XCTAssertEqual(carListResponse.pagination.limit, 2)
        XCTAssertEqual(carListResponse.pagination.total, 5)
        XCTAssertEqual(carListResponse.pagination.totalPages, 3)
    }
}
