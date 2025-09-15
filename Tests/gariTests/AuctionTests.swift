import XCTest
import Vapor
import VaporTesting
@testable import gari

final class AuctionTests: APITestCase {
    
    override func setUp() async throws {
        try await super.setUp()
        InMemoryStore.shared.auctions.removeAll()
        seedTestData()
    }
    
    func testGetAuctions() async throws {
        // When
        let response = try await makeRequest(.GET, "/auctions")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let responseData = try response.content.decode(AuctionListResponseDTO.self)
        XCTAssertEqual(responseData.items.count, 1)
        XCTAssertEqual(responseData.pagination.total, 1)
    }
    
    func testCreateAuction() async throws {
        // Given
        struct CreateAuctionRequest: Content {
            let carId: String
            let startTime: Date
            let endTime: Date
            let startingBid: Double
        }
        
        let createRequest = CreateAuctionRequest(
            carId: "car-1",
            startTime: Date().addingTimeInterval(3600), // 1 hour from now
            endTime: Date().addingTimeInterval(86400 + 3600), // 25 hours from now
            startingBid: 22000.0
        )
        
        // When
        let response = try await makeJSONRequest(.POST, "/auctions", body: createRequest)
        
        // Then
        XCTAssertEqual(response.status, .created)
        
        let auction = try response.content.decode(AuctionDTO.self)
        XCTAssertEqual(auction.carId, "car-1")
        XCTAssertEqual(auction.startingBid, 22000.0)
        XCTAssertEqual(auction.status, "open")
        
        // Verify it was added to the store
        XCTAssertEqual(InMemoryStore.shared.auctions.count, 2)
    }
    
    func testGetAuctionsWithPagination() async throws {
        // Given - Add one more auction to total 2
        let auction = AuctionDTO(
            id: "auction-2",
            carId: "car-1",
            startTime: Date().addingTimeInterval(3600),
            endTime: Date().addingTimeInterval(25 * 3600),
            startingBid: 21000,
            reservePrice: 23000,
            status: "active"
        )
        InMemoryStore.shared.auctions.append(auction)
        
        // When
        let response = try await makeRequest(.GET, "/auctions?page=1&limit=2")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let responseData = try response.content.decode(AuctionListResponseDTO.self)
        XCTAssertEqual(responseData.items.count, 2)
        XCTAssertEqual(responseData.pagination.page, 1)
        XCTAssertEqual(responseData.pagination.limit, 2)
        XCTAssertEqual(responseData.pagination.total, 2)
        XCTAssertEqual(responseData.pagination.totalPages, 1)
    }
}
