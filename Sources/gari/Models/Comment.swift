import Fluent
import Foundation

final class Comment: Model, @unchecked Sendable {
    static let schema = "comments"

    @ID(key: .id) var id: UUID?
    @Parent(key: "user_id") var user: User
    @Parent(key: "car_id") var car: Car
    @Field(key: "text") var text: String
    @Timestamp(key: "createdAt", on: .create) var createdAt: Date?

    init() {}
}


