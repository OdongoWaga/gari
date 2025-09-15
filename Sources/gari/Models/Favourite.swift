import Fluent

final class Favourite: Model, @unchecked Sendable {
    static let schema = "favourites"

    @ID(key: .id) var id: UUID?
    @Parent(key: "user_id") var user: User
    @Parent(key: "car_id") var car: Car

    init() {}
}


