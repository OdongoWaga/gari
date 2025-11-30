import XCTest
import Vapor
@testable import gari

final class WebSocketBidTests: XCTestCase {
    
    // MARK: - Rate Limiting Tests (Unit Tests - No Database Required)
    
    func testRateLimitingBasic() async throws {
        let auctionId = UUID()
        let userId = UUID()
        
        // First bid should be allowed
        let allowed1 = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId,
            minIntervalMs: 500
        )
        XCTAssertTrue(allowed1, "First bid should be allowed")
        
        // Immediate second bid should be rate limited
        let allowed2 = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId,
            minIntervalMs: 500
        )
        XCTAssertFalse(allowed2, "Second bid should be rate limited")
    }
    
    func testRateLimitingExpiry() async throws {
        let auctionId = UUID()
        let userId = UUID()
        
        // First bid
        let allowed1 = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId,
            minIntervalMs: 500
        )
        XCTAssertTrue(allowed1, "First bid should be allowed")
        
        // Wait for rate limit to expire
        try await Task.sleep(nanoseconds: 600_000_000) // 600ms
        
        // Third bid should be allowed after waiting
        let allowed3 = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId,
            minIntervalMs: 500
        )
        XCTAssertTrue(allowed3, "Bid should be allowed after waiting")
    }
    
    func testRateLimitingMultipleUsers() async throws {
        let auctionId = UUID()
        let userId1 = UUID()
        let userId2 = UUID()
        
        // User 1 places a bid
        let user1Allowed = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId1,
            minIntervalMs: 500
        )
        XCTAssertTrue(user1Allowed, "User 1's first bid should be allowed")
        
        // User 2 should still be able to bid immediately
        let user2Allowed = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId2,
            minIntervalMs: 500
        )
        XCTAssertTrue(user2Allowed, "User 2 should have independent rate limit")
        
        // User 1 should still be rate limited
        let user1Blocked = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId1,
            minIntervalMs: 500
        )
        XCTAssertFalse(user1Blocked, "User 1's second bid should be blocked")
    }
    
    func testRateLimitingMultipleAuctions() async throws {
        let auctionId1 = UUID()
        let auctionId2 = UUID()
        let userId = UUID()
        
        // Bid on auction 1
        let auction1Allowed = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId1,
            userId: userId,
            minIntervalMs: 500
        )
        XCTAssertTrue(auction1Allowed, "First bid on auction 1 should be allowed")
        
        // Bid on auction 2 should be independent
        let auction2Allowed = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId2,
            userId: userId,
            minIntervalMs: 500
        )
        XCTAssertTrue(auction2Allowed, "Bid on auction 2 should be allowed (independent rate limit)")
        
        // Second bid on auction 1 should be rate limited
        let auction1Blocked = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId1,
            userId: userId,
            minIntervalMs: 500
        )
        XCTAssertFalse(auction1Blocked, "Second bid on auction 1 should be blocked")
    }
    
    func testRateLimitingDifferentIntervals() async throws {
        let auctionId = UUID()
        let userId = UUID()
        
        // With a longer interval (1000ms)
        let allowed1 = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId,
            minIntervalMs: 1000
        )
        XCTAssertTrue(allowed1, "First bid should be allowed")
        
        // Immediate bid should be blocked
        let blocked = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId,
            minIntervalMs: 1000
        )
        XCTAssertFalse(blocked, "Immediate bid should be blocked")
        
        // Wait 600ms (still less than 1000ms)
        try await Task.sleep(nanoseconds: 600_000_000)
        
        // Should still be blocked
        let stillBlocked = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId,
            minIntervalMs: 1000
        )
        XCTAssertFalse(stillBlocked, "Bid should still be blocked after 600ms")
        
        // Wait another 500ms (total 1100ms)
        try await Task.sleep(nanoseconds: 500_000_000)
        
        // Should now be allowed
        let finalAllowed = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId,
            minIntervalMs: 1000
        )
        XCTAssertTrue(finalAllowed, "Bid should be allowed after full interval")
    }
    
    func testRateLimitingVeryShortInterval() async throws {
        let auctionId = UUID()
        let userId = UUID()
        
        // Test with very short interval (100ms)
        let allowed1 = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId,
            minIntervalMs: 100
        )
        XCTAssertTrue(allowed1, "First bid should be allowed")
        
        // Immediate bid should be blocked
        let blocked = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId,
            minIntervalMs: 100
        )
        XCTAssertFalse(blocked, "Immediate bid should be blocked")
        
        // Wait 150ms
        try await Task.sleep(nanoseconds: 150_000_000)
        
        // Should be allowed
        let allowed2 = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId,
            minIntervalMs: 100
        )
        XCTAssertTrue(allowed2, "Bid should be allowed after 150ms")
    }
    
    func testRateLimitingConcurrentUsers() async throws {
        let auctionId = UUID()
        let user1 = UUID()
        let user2 = UUID()
        let user3 = UUID()
        
        // All three users bid simultaneously
        async let result1 = AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: user1,
            minIntervalMs: 500
        )
        async let result2 = AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: user2,
            minIntervalMs: 500
        )
        async let result3 = AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: user3,
            minIntervalMs: 500
        )
        
        let (allowed1, allowed2, allowed3) = await (result1, result2, result3)
        
        // All should be allowed (different users)
        XCTAssertTrue(allowed1, "User 1 should be allowed")
        XCTAssertTrue(allowed2, "User 2 should be allowed")
        XCTAssertTrue(allowed3, "User 3 should be allowed")
    }
    
    func testRateLimitingZeroInterval() async throws {
        let auctionId = UUID()
        let userId = UUID()
        
        // With zero interval, first bid allowed
        let allowed1 = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId,
            minIntervalMs: 0
        )
        XCTAssertTrue(allowed1, "First bid should be allowed")
        
        // With zero interval, second bid should also be allowed
        let allowed2 = await AuctionBidsHub.shared.shouldAllowBid(
            auctionId: auctionId,
            userId: userId,
            minIntervalMs: 0
        )
        XCTAssertTrue(allowed2, "With zero interval, second bid should be allowed")
    }
}
