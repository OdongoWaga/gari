import Fluent
import Foundation

final class Payment: Model, @unchecked Sendable {
    static let schema = "payments"

    @ID(key: .id) var id: UUID?
    @Field(key: "amount") var amount: Double
    @Field(key: "currency") var currency: String
    @Field(key: "status") var status: String
    @Timestamp(key: "createdAt", on: .create) var createdAt: Date?

    init() {}
}


