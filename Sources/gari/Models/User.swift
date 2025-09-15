import Fluent
import Vapor

final class User: Model, Content, @unchecked Sendable {
    static let schema = "users"

    @ID(key: .id) var id: UUID?
    @Field(key: "email") var email: String
    @Field(key: "name") var name: String
    @Field(key: "role") var role: String
    @Field(key: "passwordHash") var passwordHash: String
    @Timestamp(key: "createdAt", on: .create) var createdAt: Date?

    init() {}

    init(id: UUID? = nil, email: String, name: String, role: String, passwordHash: String) {
        self.id = id
        self.email = email
        self.name = name
        self.role = role
        self.passwordHash = passwordHash
    }
}


