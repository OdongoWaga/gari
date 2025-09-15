import XCTest
import Vapor
import XCTVapor
@testable import gari

class APITestCase: XCTestCase {
    var app: Application!
    var testUser: UserDTO!
    var testToken: String!
    
    override func setUp() async throws {
        try await super.setUp()
        
        app = try await Application.make(.testing)
        try await configure(app)
        
        // Create test user and get auth token
        testUser = UserDTO(
            id: UUID().uuidString,
            email: "test@example.com",
            name: "Test User",
            role: "user",
            createdAt: Date()
        )
        
        // Add test user to store
        InMemoryStore.shared.users.append(testUser)
        
        // Create test token
        let payload = AccessTokenPayload(
            subject: .init(value: testUser.id),
            expiration: .init(value: Date().addingTimeInterval(3600)),
            email: testUser.email,
            role: testUser.role
        )
        testToken = try app.jwt.signers.sign(payload)
    }
    
    override func tearDown() async throws {
        try await app.asyncShutdown()
        app = nil
        
        // Clear test data
        InMemoryStore.shared.users.removeAll()
        InMemoryStore.shared.cars.removeAll()
        InMemoryStore.shared.auctions.removeAll()
        InMemoryStore.shared.bids.removeAll()
        InMemoryStore.shared.payments.removeAll()
        InMemoryStore.shared.assets.removeAll()
        InMemoryStore.shared.comments.removeAll()
        InMemoryStore.shared.favouritesByUserId.removeAll()
        
        try await super.tearDown()
    }
    
    func makeRequest(_ method: HTTPMethod, _ path: String, headers: HTTPHeaders = [:], body: ByteBuffer? = nil) async throws -> XCTHTTPResponse {
        var hdrs = headers
        if !hdrs.contains(name: .authorization) && testToken != nil {
            hdrs.add(name: .authorization, value: "Bearer \(testToken!)")
        }
        return try await app.sendRequest(method, path, headers: hdrs, body: body)
    }
    
    func makeJSONRequest<T: Content>(_ method: HTTPMethod, _ path: String, body: T? = nil) async throws -> XCTHTTPResponse {
        var hdrs = HTTPHeaders()
        hdrs.add(name: .contentType, value: "application/json")
        hdrs.add(name: .authorization, value: "Bearer \(testToken!)")
        var buffer: ByteBuffer?
        if let body = body {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .deferredToDate
            let data = try encoder.encode(body)
            var tmp = app.allocator.buffer(capacity: data.count)
            tmp.writeBytes(data)
            buffer = tmp
        }
        return try await app.sendRequest(method, path, headers: hdrs, body: buffer)
    }
    
    func makeRequestNoAuth(_ method: HTTPMethod, _ path: String, headers: HTTPHeaders = [:], body: ByteBuffer? = nil) async throws -> XCTHTTPResponse {
        return try await app.sendRequest(method, path, headers: headers, body: body)
    }
    
    func seedTestData() {
        // Seed lookup data
        InMemoryStore.shared.makes = [
            LookupItemDTO(id: "make-1", name: "Toyota"),
            LookupItemDTO(id: "make-2", name: "Tesla")
        ]
        
        InMemoryStore.shared.modelsByMakeId = [
            "make-1": [LookupItemDTO(id: "model-1", name: "Camry")],
            "make-2": [LookupItemDTO(id: "model-2", name: "Model 3")]
        ]
        
        InMemoryStore.shared.fuelTypes = [
            LookupItemDTO(id: "fuel-1", name: "Electric"),
            LookupItemDTO(id: "fuel-2", name: "Gasoline")
        ]
        
        InMemoryStore.shared.bodyTypes = [
            LookupItemDTO(id: "body-1", name: "Sedan"),
            LookupItemDTO(id: "body-2", name: "SUV")
        ]
        
        InMemoryStore.shared.driveWheels = [
            LookupItemDTO(id: "drive-1", name: "AWD"),
            LookupItemDTO(id: "drive-2", name: "FWD")
        ]
        
        // Seed test car
        let testCar = CarDTO(
            id: "car-1",
            makeId: "make-1",
            modelId: "model-1",
            makeName: "Toyota",
            modelName: "Camry",
            year: 2023,
            mileage: 15000,
            price: 25000.0,
            fuelType: InMemoryStore.shared.fuelTypes.first,
            bodyType: InMemoryStore.shared.bodyTypes.first,
            driveWheels: InMemoryStore.shared.driveWheels.first,
            condition: "used",
            images: [],
            sellerId: testUser.id,
            createdAt: Date()
        )
        InMemoryStore.shared.cars.append(testCar)
        
        // Seed test auction
        let testAuction = AuctionDTO(
            id: "auction-1",
            carId: testCar.id,
            startTime: Date(),
            endTime: Date().addingTimeInterval(86400),
            startingBid: 20000.0,
            reservePrice: 24000.0,
            status: "active"
        )
        InMemoryStore.shared.auctions.append(testAuction)
    }
}

extension JSONEncoder {
    func encodeAsByteBuffer<T: Encodable>(_ value: T, allocator: ByteBufferAllocator) throws -> ByteBuffer {
        let data = try encode(value)
        var buffer = allocator.buffer(capacity: data.count)
        buffer.writeBytes(data)
        return buffer
    }
}
