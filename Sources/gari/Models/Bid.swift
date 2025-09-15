import Fluent
import Foundation

final class Bid: Model, @unchecked Sendable {
    static let schema = "bids"

    @ID(key: .id) var id: UUID?
    @Parent(key: "auction_id") var auction: Auction
    @Parent(key: "bidder_id") var bidder: User
    @Field(key: "amount") var amount: Double
    @Timestamp(key: "createdAt", on: .create) var createdAt: Date?

    init() {}
}


