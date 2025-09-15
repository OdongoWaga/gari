import XCTest
import Vapor
import VaporTesting
@testable import gari

final class CommentTests: APITestCase {
    
    override func setUp() async throws {
        try await super.setUp()
        seedTestData()
    }
    
    func testGetCommentsForCar() async throws {
        // Given - Add a test comment
        let comment = CommentDTO(
            id: "comment-1",
            userId: testUser.id,
            carId: "car-1",
            text: "Great car! Very reliable.",
            createdAt: Date()
        )
        InMemoryStore.shared.comments.append(comment)
        
        // When
        let response = try await makeRequest(.GET, "/cars/car-1/comments")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let responseData = try response.content.decode(CommentListResponseDTO.self)
        XCTAssertEqual(responseData.items.count, 1)
        XCTAssertEqual(responseData.items[0].text, "Great car! Very reliable.")
        XCTAssertEqual(responseData.items[0].userId, testUser.id)
        XCTAssertEqual(responseData.items[0].carId, "car-1")
        XCTAssertEqual(responseData.pagination.total, 1)
    }
    
    func testGetCommentsForCarEmpty() async throws {
        // When
        let response = try await makeRequest(.GET, "/cars/car-1/comments")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let responseData = try response.content.decode(CommentListResponseDTO.self)
        XCTAssertEqual(responseData.items.count, 0)
        XCTAssertEqual(responseData.pagination.total, 0)
    }
    
    func testCreateComment() async throws {
        // Given
        struct CreateCommentRequest: Content {
            let text: String
        }
        
        let commentRequest = CreateCommentRequest(text: "This is a fantastic vehicle!")
        
        // When
        let response = try await makeJSONRequest(.POST, "/cars/car-1/comments", body: commentRequest)
        
        // Then
        XCTAssertEqual(response.status, .created)
        
        let comment = try response.content.decode(CommentDTO.self)
        XCTAssertEqual(comment.text, "This is a fantastic vehicle!")
        XCTAssertEqual(comment.userId, testUser.id)
        XCTAssertEqual(comment.carId, "car-1")
        XCTAssertNotNil(comment.createdAt)
        
        // Verify it was added to the store
        XCTAssertEqual(InMemoryStore.shared.comments.count, 1)
        XCTAssertEqual(InMemoryStore.shared.comments[0].text, "This is a fantastic vehicle!")
    }
    
    func testCreateCommentWithoutAuth() async throws {
        // Given
        struct CreateCommentRequest: Content {
            let text: String
        }
        
        let commentRequest = CreateCommentRequest(text: "This is a fantastic vehicle!")
        let body = try JSONEncoder().encodeAsByteBuffer(commentRequest, allocator: app.allocator)
        
        var headers = HTTPHeaders()
        headers.add(name: .contentType, value: "application/json")
        
        // When
        let response = try await makeRequestNoAuth(.POST, "/cars/car-1/comments", headers: headers, body: body)
        
        // Then
        XCTAssertEqual(response.status, .unauthorized)
    }
    
    func testGetCommentsWithPagination() async throws {
        // Given - Add multiple comments
        for i in 1...5 {
            let comment = CommentDTO(
                id: "comment-\(i)",
                userId: testUser.id,
                carId: "car-1",
                text: "Comment number \(i)",
                createdAt: Date().addingTimeInterval(TimeInterval(i))
            )
            InMemoryStore.shared.comments.append(comment)
        }
        
        // When
        let response = try await makeRequest(.GET, "/cars/car-1/comments?page=1&limit=2")
        
        // Then
        XCTAssertEqual(response.status, .ok)
        
        let responseData = try response.content.decode(CommentListResponseDTO.self)
        XCTAssertEqual(responseData.items.count, 2)
        XCTAssertEqual(responseData.pagination.page, 1)
        XCTAssertEqual(responseData.pagination.limit, 2)
        XCTAssertEqual(responseData.pagination.total, 5)
        XCTAssertEqual(responseData.pagination.totalPages, 3)
    }
}
