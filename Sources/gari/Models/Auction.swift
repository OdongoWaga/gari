
import Fluent
import Foundation

final class Auction: Model, @unchecked Sendable {
    static let schema = "auctions"

    @ID(key: .id) var id: UUID?
    @Parent(key: "car_id") var car: Car
    @Field(key: "start_time") var startTime: Date
    @Field(key: "end_time") var endTime: Date
    @Field(key: "starting_bid") var startingBid: Double
    @OptionalField(key: "reserve_price") var reservePrice: Double?
    @Field(key: "status") var status: String

    init() {}
}


