import Vapor

struct PaginationDTO: Content {
    let page: Int
    let limit: Int
    let total: Int
    let totalPages: Int
}

struct UserDTO: Content {
    let id: String
    let email: String
    let name: String
    let role: String
    let createdAt: Date
}

struct LookupItemDTO: Content {
    let id: String
    let name: String
}

struct CarDTO: Content {
    let id: String
    let makeId: String
    let modelId: String
    let makeName: String
    let modelName: String
    let year: Int
    let mileage: Int
    let price: Double
    let fuelType: LookupItemDTO?
    let bodyType: LookupItemDTO?
    let driveWheels: LookupItemDTO?
    let condition: String
    let images: [String]
    let sellerId: String
    let createdAt: Date
}

struct CarListResponseDTO: Content {
    let items: [CarDTO]
    let pagination: PaginationDTO
}

struct AuctionDTO: Content {
    let id: String
    let carId: String
    let startTime: Date
    let endTime: Date
    let startingBid: Double
    let reservePrice: Double?
    let status: String
}

struct BidDTO: Content {
    let id: String
    let auctionId: String
    let bidderId: String
    let amount: Double
    let createdAt: Date
}

struct PaymentDTO: Content {
    let id: String
    let amount: Double
    let currency: String
    let status: String
    let createdAt: Date
}

struct AssetDTO: Content {
    let id: String
    let url: String
    let contentType: String
}

struct CommentDTO: Content {
    let id: String
    let userId: String
    let carId: String
    let text: String
    let createdAt: Date
}

struct AuctionListResponseDTO: Content {
    let items: [AuctionDTO]
    let pagination: PaginationDTO
}

struct CommentListResponseDTO: Content {
    let items: [CommentDTO]
    let pagination: PaginationDTO
}

struct SearchResponseDTO: Content {
    let cars: [CarDTO]
    let pagination: PaginationDTO
}


