import XCTest
import Vapor
import XCTVapor
@testable import gari

final class BidTests: APITestCase {
    
    override func setUp() async throws {
        try await super.setUp()
        seedTestData()
    }
    
    func testPlaceBid() async throws {
        // Given
        struct CreateBidRequest: Content {
            let amount: Double
        }
        
        let bidRequest = CreateBidRequest(amount: 21000.0)
        
        // When
        let response = try await makeJSONRequest(.POST, "/auctions/auction-1/bids", body: bidRequest)
        
        // Then
        XCTAssertEqual(response.status, .created)
        
        let bid = try response.content.decode(BidDTO.self)
        XCTAssertEqual(bid.auctionId, "auction-1")
        XCTAssertEqual(bid.bidderId, testUser.id)
        XCTAssertEqual(bid.amount, 21000.0)
        XCTAssertNotNil(bid.createdAt)
        
        // Verify it was added to the store
        XCTAssertEqual(InMemoryStore.shared.bids.count, 1)
        XCTAssertEqual(InMemoryStore.shared.bids[0].amount, 21000.0)
    }
    
    func testPlaceBidOnNonexistentAuction() async throws {
        // Given
        struct CreateBidRequest: Content {
            let amount: Double
        }
        
        let bidRequest = CreateBidRequest(amount: 21000.0)
        
        // When
        let response = try await makeJSONRequest(.POST, "/auctions/nonexistent-auction/bids", body: bidRequest)
        
        // Then
        XCTAssertEqual(response.status, .created) // Still creates bid in stub implementation
        
        let bid = try response.content.decode(BidDTO.self)
        XCTAssertEqual(bid.auctionId, "nonexistent-auction")
    }
    
    func testPlaceMultipleBids() async throws {
        // Given
        struct CreateBidRequest: Content {
            let amount: Double
        }
        
        let bid1 = CreateBidRequest(amount: 21000.0)
        let bid2 = CreateBidRequest(amount: 22000.0)
        
        // When
        let response1 = try await makeJSONRequest(.POST, "/auctions/auction-1/bids", body: bid1)
        let response2 = try await makeJSONRequest(.POST, "/auctions/auction-1/bids", body: bid2)
        
        // Then
        XCTAssertEqual(response1.status, .created)
        XCTAssertEqual(response2.status, .created)
        
        let bidResponse1 = try response1.content.decode(BidDTO.self)
        let bidResponse2 = try response2.content.decode(BidDTO.self)
        
        XCTAssertEqual(bidResponse1.amount, 21000.0)
        XCTAssertEqual(bidResponse2.amount, 22000.0)
        
        // Verify both were added to the store
        XCTAssertEqual(InMemoryStore.shared.bids.count, 2)
        
        // Verify most recent bid is first (due to insert at index 0)
        XCTAssertEqual(InMemoryStore.shared.bids[0].amount, 22000.0)
        XCTAssertEqual(InMemoryStore.shared.bids[1].amount, 21000.0)
    }
    
    func testPlaceBidWithoutAuthentication() async throws {
        // Given
        struct CreateBidRequest: Content {
            let amount: Double
        }
        
        let bidRequest = CreateBidRequest(amount: 21000.0)
        let body = try JSONEncoder().encodeAsByteBuffer(bidRequest, allocator: app.allocator)
        
        var headers = HTTPHeaders()
        headers.add(name: .contentType, value: "application/json")
        
        // When
        let response = try await makeRequestNoAuth(.POST, "/auctions/auction-1/bids", headers: headers, body: body)
        
        // Then
        XCTAssertEqual(response.status, .unauthorized)
    }
}
