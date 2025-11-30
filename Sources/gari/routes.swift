import Fluent
import Vapor

func routes(_ app: Application) throws {
    // Health
    try app.register(collection: SystemController())

    // Public auth routes
    try app.register(collection: AuthController())

    // Public comments GET (OpenAPI specifies public list)
    try app.register(collection: CommentsPublicController())

    // Realtime bidding websocket
    try app.register(collection: RealtimeBidsController())

    // Auth-protected routes group
    let protected = app.grouped(AccessTokenPayload.authenticator()).grouped(AccessTokenPayload.guardMiddleware())

    try protected.register(collection: UsersController())
    try protected.register(collection: CarsController())
    try protected.register(collection: AuctionsController())
    try protected.register(collection: BidsController())
    try protected.register(collection: PaymentsController())
    try protected.register(collection: AssetsController())
    try protected.register(collection: CommentsController())
    try protected.register(collection: FavouritesController())
    try protected.register(collection: LookupsController())

    // Search is public per the provided OpenAPI
    try app.register(collection: SearchController())
}
