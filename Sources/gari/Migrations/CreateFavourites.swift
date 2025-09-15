import Fluent

struct CreateFavourite: AsyncMigration {
    func prepare(on db: any Database) async throws {
        try await db.schema("favourites")
            .id()
            .field("user_id", .uuid, .required)
            .field("car_id", .uuid, .required)
            .unique(on: "user_id", "car_id")
            .foreignKey("user_id", references: "users", .id, onDelete: .cascade)
            .foreignKey("car_id", references: "cars", .id, onDelete: .cascade)
            .create()
    }
    func revert(on db: any Database) async throws { try await db.schema("favourites").delete() }
}


