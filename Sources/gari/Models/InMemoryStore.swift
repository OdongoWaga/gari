import Foundation

final class InMemoryStore: @unchecked Sendable {
    static let shared = InMemoryStore()

    var users: [UserDTO] = []
    var cars: [CarDTO] = []
    var auctions: [AuctionDTO] = []
    var bids: [BidDTO] = []
    var payments: [PaymentDTO] = []
    var assets: [AssetDTO] = []
    var comments: [CommentDTO] = []
    var favouritesByUserId: [String: [CarDTO]] = [:]
    var makes: [LookupItemDTO] = []
    var modelsByMakeId: [String: [LookupItemDTO]] = [:]
    var fuelTypes: [LookupItemDTO] = []
    var bodyTypes: [LookupItemDTO] = []
    var driveWheels: [LookupItemDTO] = []

    private init() {}

    func seed() throws {
        let now = Date()
        users = [
            .init(id: "u-1", email: "user@example.com", name: "Example User", role: "user", createdAt: now),
        ]
        makes = [
            .init(id: "mk-tesla", name: "Tesla"),
            .init(id: "mk-toyota", name: "Toyota"),
        ]
        modelsByMakeId = [
            "mk-tesla": [.init(id: "md-3", name: "Model 3"), .init(id: "md-y", name: "Model Y")],
            "mk-toyota": [.init(id: "md-corolla", name: "Corolla")],
        ]
        fuelTypes = [.init(id: "elec", name: "Electric"), .init(id: "petrol", name: "Petrol")]
        bodyTypes = [.init(id: "sedan", name: "Sedan"), .init(id: "suv", name: "SUV")]
        driveWheels = [.init(id: "awd", name: "AWD"), .init(id: "fwd", name: "FWD")]

        let car = CarDTO(
            id: "car-1",
            makeId: "mk-tesla",
            modelId: "md-3",
            makeName: "Tesla",
            modelName: "Model 3",
            year: 2023,
            mileage: 12000,
            price: 35000,
            fuelType: fuelTypes.first,
            bodyType: bodyTypes.first,
            driveWheels: driveWheels.first,
            condition: "used",
            images: [],
            sellerId: users[0].id,
            createdAt: now
        )
        cars = [car]

        let auction = AuctionDTO(id: "auc-1", carId: car.id, startTime: now, endTime: now.addingTimeInterval(86400), startingBid: 10000, reservePrice: 30000, status: "open")
        auctions = [auction]
        bids = []
        payments = []
        assets = []
        comments = []
        favouritesByUserId = [users[0].id: [car]]
    }
}


