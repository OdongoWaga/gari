import Fluent
import Vapor

struct SeedDummyData: AsyncMigration {
    func prepare(on db: any Database) async throws {
        db.logger.info("Seeding dummy data if empty")
        // Idempotency: if users already exist, assume seeded
        let existingUsers = try await User.query(on: db).count()
        if existingUsers > 0 { return }

        // Users
        let admin = User(
            email: "admin@example.com",
            name: "Admin",
            role: "admin",
            passwordHash: try Bcrypt.hash("password")
        )
        let user = User(
            email: "user@example.com",
            name: "Demo User",
            role: "user",
            passwordHash: try Bcrypt.hash("password")
        )
        try await admin.save(on: db)
        db.logger.info("Seeded user", metadata: ["email": .string(admin.email)])
        try await user.save(on: db)
        db.logger.info("Seeded user", metadata: ["email": .string(user.email)])

        // Lookups
        let makeToyota = LookupItem(type: "make", name: "Toyota")
        let makeTesla = LookupItem(type: "make", name: "Tesla")
        try await makeToyota.save(on: db)
        try await makeTesla.save(on: db)
        db.logger.info("Seeded makes")

        let modelCamry = LookupItem(type: "model", name: "Camry", parentID: try makeToyota.requireID())
        let modelModel3 = LookupItem(type: "model", name: "Model 3", parentID: try makeTesla.requireID())
        try await modelCamry.save(on: db)
        try await modelModel3.save(on: db)

        let fuelElectric = LookupItem(type: "fuelType", name: "Electric")
        let fuelGasoline = LookupItem(type: "fuelType", name: "Gasoline")
        try await fuelElectric.save(on: db)
        try await fuelGasoline.save(on: db)

        let bodySedan = LookupItem(type: "bodyType", name: "Sedan")
        let bodySUV = LookupItem(type: "bodyType", name: "SUV")
        try await bodySedan.save(on: db)
        try await bodySUV.save(on: db)

        let driveAWD = LookupItem(type: "driveWheels", name: "AWD")
        let driveFWD = LookupItem(type: "driveWheels", name: "FWD")
        try await driveAWD.save(on: db)
        try await driveFWD.save(on: db)

        // Car
        let car = Car()
        car.id = UUID()
        car.makeId = try makeToyota.requireID()
        car.modelId = try modelCamry.requireID()
        car.makeName = "Toyota"
        car.modelName = "Camry"
        car.year = 2023
        car.mileage = 15000
        car.price = 25000
        car.fuelTypeId = try fuelGasoline.requireID()
        car.bodyTypeId = try bodySedan.requireID()
        car.driveWheelsId = try driveFWD.requireID()
        car.condition = "used"
        car.images = []
        car.$seller.id = try user.requireID()
        try await car.save(on: db)
        db.logger.info("Seeded car", metadata: ["id": .string(car.id?.uuidString ?? "")])

        // Auction
        let auction = Auction()
        auction.id = UUID()
        auction.$car.id = try car.requireID()
        auction.startTime = Date()
        auction.endTime = Date().addingTimeInterval(24 * 3600)
        auction.startingBid = 20000
        auction.reservePrice = 24000
        auction.status = "active"
        try await auction.save(on: db)
        db.logger.info("Seeded auction", metadata: ["id": .string(auction.id?.uuidString ?? "")])

        // Bids
        let bid1 = Bid()
        bid1.id = UUID()
        bid1.$auction.id = try auction.requireID()
        bid1.$bidder.id = try user.requireID()
        bid1.amount = 20500
        try await bid1.save(on: db)

        let bid2 = Bid()
        bid2.id = UUID()
        bid2.$auction.id = try auction.requireID()
        bid2.$bidder.id = try admin.requireID()
        bid2.amount = 21000
        try await bid2.save(on: db)

        // Payment
        let payment = Payment()
        payment.id = UUID()
        payment.amount = 500.0
        payment.currency = "USD"
        payment.status = "created"
        try await payment.save(on: db)

        // Asset
        let asset = Asset()
        asset.id = UUID()
        asset.url = "/uploads/sample.jpg"
        asset.contentType = "image/jpeg"
        try await asset.save(on: db)

        // Comment
        let comment = Comment()
        comment.id = UUID()
        comment.$user.id = try user.requireID()
        comment.$car.id = try car.requireID()
        comment.text = "Looks great!"
        try await comment.save(on: db)

        // Favourite
        let fav = Favourite()
        fav.$user.id = try user.requireID()
        fav.$car.id = try car.requireID()
        try await fav.save(on: db)
    }

    func revert(on db: any Database) async throws {
        // Best-effort cleanup of seeded rows
        try await Bid.query(on: db).delete()
        try await Auction.query(on: db).delete()
        try await Comment.query(on: db).delete()
        try await Payment.query(on: db).delete()
        try await Asset.query(on: db).delete()
        try await Car.query(on: db).delete()
        try await LookupItem.query(on: db).delete()
        try await User.query(on: db).delete()
    }
}


