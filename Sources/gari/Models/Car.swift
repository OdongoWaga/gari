import Fluent
import Foundation

final class Car: Model, @unchecked Sendable {
    static let schema = "cars"

    @ID(key: .id) var id: UUID?
    @Field(key: "make_id") var makeId: UUID
    @Field(key: "model_id") var modelId: UUID
    @Field(key: "make_name") var makeName: String
    @Field(key: "model_name") var modelName: String
    @Field(key: "year") var year: Int
    @Field(key: "mileage") var mileage: Int
    @Field(key: "price") var price: Double
    @OptionalField(key: "fuel_type_id") var fuelTypeId: UUID?
    @OptionalField(key: "body_type_id") var bodyTypeId: UUID?
    @OptionalField(key: "drive_wheels_id") var driveWheelsId: UUID?
    @Field(key: "condition") var condition: String
    @Field(key: "images") var images: [String]
    @Parent(key: "seller_id") var seller: User
    @Timestamp(key: "createdAt", on: .create) var createdAt: Date?

    init() {}
}


