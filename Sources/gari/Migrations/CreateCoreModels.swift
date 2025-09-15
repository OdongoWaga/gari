import Fluent

struct CreateUser: AsyncMigration {
    func prepare(on db: any Database) async throws {
        try await db.schema("users")
            .id()
            .field("email", .string, .required)
            .field("name", .string, .required)
            .field("role", .string, .required)
            .field("passwordHash", .string, .required)
            .field("createdAt", .datetime)
            .unique(on: "email")
            .create()
    }
    func revert(on db: any Database) async throws { try await db.schema("users").delete() }
}

struct CreateLookupItem: AsyncMigration {
    func prepare(on db: any Database) async throws {
        try await db.schema("lookup_items")
            .id()
            .field("type", .string, .required)
            .field("name", .string, .required)
            .field("parent_id", .uuid)
            .foreignKey("parent_id", references: "lookup_items", .id, onDelete: .cascade)
            .create()
    }
    func revert(on db: any Database) async throws { try await db.schema("lookup_items").delete() }
}

struct CreateCar: AsyncMigration {
    func prepare(on db: any Database) async throws {
        try await db.schema("cars")
            .id()
            .field("make_id", .uuid, .required)
            .field("model_id", .uuid, .required)
            .field("make_name", .string, .required)
            .field("model_name", .string, .required)
            .field("year", .int, .required)
            .field("mileage", .int, .required)
            .field("price", .double, .required)
            .field("fuel_type_id", .uuid)
            .field("body_type_id", .uuid)
            .field("drive_wheels_id", .uuid)
            .field("condition", .string, .required)
            .field("images", .array(of: .string), .required)
            .field("seller_id", .uuid, .required)
            .field("createdAt", .datetime)
            .foreignKey("seller_id", references: "users", .id, onDelete: .noAction)
            .foreignKey("fuel_type_id", references: "lookup_items", .id, onDelete: .setNull)
            .foreignKey("body_type_id", references: "lookup_items", .id, onDelete: .setNull)
            .foreignKey("drive_wheels_id", references: "lookup_items", .id, onDelete: .setNull)
            .create()
    }
    func revert(on db: any Database) async throws { try await db.schema("cars").delete() }
}

struct CreateAuction: AsyncMigration {
    func prepare(on db: any Database) async throws {
        try await db.schema("auctions")
            .id()
            .field("car_id", .uuid, .required)
            .field("start_time", .datetime, .required)
            .field("end_time", .datetime, .required)
            .field("starting_bid", .double, .required)
            .field("reserve_price", .double)
            .field("status", .string, .required)
            .foreignKey("car_id", references: "cars", .id, onDelete: .cascade)
            .create()
    }
    func revert(on db: any Database) async throws { try await db.schema("auctions").delete() }
}

struct CreateBid: AsyncMigration {
    func prepare(on db: any Database) async throws {
        try await db.schema("bids")
            .id()
            .field("auction_id", .uuid, .required)
            .field("bidder_id", .uuid, .required)
            .field("amount", .double, .required)
            .field("createdAt", .datetime)
            .foreignKey("auction_id", references: "auctions", .id, onDelete: .cascade)
            .foreignKey("bidder_id", references: "users", .id, onDelete: .noAction)
            .create()
    }
    func revert(on db: any Database) async throws { try await db.schema("bids").delete() }
}

struct CreatePayment: AsyncMigration {
    func prepare(on db: any Database) async throws {
        try await db.schema("payments")
            .id()
            .field("amount", .double, .required)
            .field("currency", .string, .required)
            .field("status", .string, .required)
            .field("createdAt", .datetime)
            .create()
    }
    func revert(on db: any Database) async throws { try await db.schema("payments").delete() }
}

struct CreateAsset: AsyncMigration {
    func prepare(on db: any Database) async throws {
        try await db.schema("assets")
            .id()
            .field("url", .string, .required)
            .field("content_type", .string, .required)
            .create()
    }
    func revert(on db: any Database) async throws { try await db.schema("assets").delete() }
}

struct CreateComment: AsyncMigration {
    func prepare(on db: any Database) async throws {
        try await db.schema("comments")
            .id()
            .field("user_id", .uuid, .required)
            .field("car_id", .uuid, .required)
            .field("text", .string, .required)
            .field("createdAt", .datetime)
            .foreignKey("user_id", references: "users", .id, onDelete: .noAction)
            .foreignKey("car_id", references: "cars", .id, onDelete: .cascade)
            .create()
    }
    func revert(on db: any Database) async throws { try await db.schema("comments").delete() }
}


