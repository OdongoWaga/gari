import XCTest
import Vapor
import XCTVapor
@testable import gari

final class PaymentTests: APITestCase {
    
    func testCreatePayment() async throws {
        // Given
        struct CreatePaymentRequest: Content {
            let amount: Double
            let currency: String
        }
        
        let paymentRequest = CreatePaymentRequest(amount: 25000.0, currency: "USD")
        
        // When
        let response = try await makeJSONRequest(.POST, "/payments", body: paymentRequest)
        
        // Then
        XCTAssertEqual(response.status, .created)
        
        let payment = try response.content.decode(PaymentDTO.self)
        XCTAssertEqual(payment.amount, 25000.0)
        XCTAssertEqual(payment.currency, "USD")
        XCTAssertEqual(payment.status, "created")
        XCTAssertNotNil(payment.createdAt)
        
        // Verify it was added to the store
        XCTAssertEqual(InMemoryStore.shared.payments.count, 1)
        XCTAssertEqual(InMemoryStore.shared.payments[0].amount, 25000.0)
    }
    
    func testCreatePaymentWithoutAuth() async throws {
        // Given
        struct CreatePaymentRequest: Content {
            let amount: Double
            let currency: String
        }
        
        let paymentRequest = CreatePaymentRequest(amount: 25000.0, currency: "USD")
        let body = try JSONEncoder().encodeAsByteBuffer(paymentRequest, allocator: app.allocator)
        
        var headers = HTTPHeaders()
        headers.add(name: .contentType, value: "application/json")
        
        // When
        let response = try await makeRequestNoAuth(.POST, "/payments", headers: headers, body: body)
        
        // Then
        XCTAssertEqual(response.status, .unauthorized)
    }
    
    func testCreateMultiplePayments() async throws {
        // Given
        struct CreatePaymentRequest: Content {
            let amount: Double
            let currency: String
        }
        
        let payment1 = CreatePaymentRequest(amount: 25000.0, currency: "USD")
        let payment2 = CreatePaymentRequest(amount: 30000.0, currency: "EUR")
        
        // When
        let response1 = try await makeJSONRequest(.POST, "/payments", body: payment1)
        let response2 = try await makeJSONRequest(.POST, "/payments", body: payment2)
        
        // Then
        XCTAssertEqual(response1.status, .created)
        XCTAssertEqual(response2.status, .created)
        
        let paymentResponse1 = try response1.content.decode(PaymentDTO.self)
        let paymentResponse2 = try response2.content.decode(PaymentDTO.self)
        
        XCTAssertEqual(paymentResponse1.amount, 25000.0)
        XCTAssertEqual(paymentResponse1.currency, "USD")
        XCTAssertEqual(paymentResponse2.amount, 30000.0)
        XCTAssertEqual(paymentResponse2.currency, "EUR")
        
        // Verify both were added to the store
        XCTAssertEqual(InMemoryStore.shared.payments.count, 2)
    }
}
