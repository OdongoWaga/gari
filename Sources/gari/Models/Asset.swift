import Fluent

final class Asset: Model, @unchecked Sendable {
    static let schema = "assets"

    @ID(key: .id) var id: UUID?
    @Field(key: "url") var url: String
    @Field(key: "content_type") var contentType: String

    init() {}
}


