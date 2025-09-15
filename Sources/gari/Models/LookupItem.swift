import Fluent

final class LookupItem: Model, @unchecked Sendable {
    static let schema = "lookup_items"

    @ID(key: .id) var id: UUID?
    @Field(key: "type") var type: String // e.g., make, model, fuelType, bodyType, driveWheels
    @Field(key: "name") var name: String
    @OptionalParent(key: "parent_id") var parent: LookupItem?

    init() {}

    init(id: UUID? = nil, type: String, name: String, parentID: UUID? = nil) {
        self.id = id
        self.type = type
        self.name = name
        self.$parent.id = parentID
    }
}


