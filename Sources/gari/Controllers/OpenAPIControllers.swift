import Vapor
import Fluent

// MARK: - System
struct SystemController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        routes.get("health", use: health)
    }

    @Sendable
    func health(req: Request) async throws -> Response {
        req.logger.info("GET /health")
        let res = Response(status: .ok)
        try res.content.encode(["status": "ok"], as: .json)
        return res
    }
}

// MARK: - Auth
struct AuthController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let auth = routes.grouped("auth")
        auth.post("login", use: login)
        auth.post("refresh", use: refresh)
        auth.post("register", use: register)
    }

    struct LoginRequest: Content { let email: String; let password: String }
    struct RegisterRequest: Content { let email: String; let password: String; let name: String }

    @Sendable
    func login(req: Request) async throws -> Response {
        req.logger.info("POST /auth/login")
        req.headers.contentType = .json
        let body = try req.content.decode(LoginRequest.self)
        guard let user = try await User.query(on: req.db).filter(\.$email == body.email).first() else {
            throw Abort(.badRequest, reason: "Invalid credentials")
        }
        
        // Verify password
        guard try Bcrypt.verify(body.password, created: user.passwordHash) else {
            throw Abort(.badRequest, reason: "Invalid credentials")
        }
        let now = Date()
        let access = AccessTokenPayload(
            subject: .init(value: user.id?.uuidString ?? ""),
            expiration: .init(value: now.addingTimeInterval(3600)),
            email: user.email,
            role: user.role
        )
        let refresh = RefreshTokenPayload(
            subject: .init(value: user.id?.uuidString ?? ""),
            expiration: .init(value: now.addingTimeInterval(7 * 24 * 3600))
        )
        let accessToken = try req.jwt.sign(access)
        let refreshToken = try req.jwt.sign(refresh)
        let res = Response(status: .ok)
        try res.content.encode(["accessToken": accessToken, "refreshToken": refreshToken], as: .json)
        return res
    }

    struct RefreshRequest: Content { let refreshToken: String }

    @Sendable
    func refresh(req: Request) async throws -> Response {
        req.logger.info("POST /auth/refresh")
        req.headers.contentType = .json
        let body = try req.content.decode(RefreshRequest.self)
        let payload: RefreshTokenPayload
        do {
            payload = try req.jwt.verify(body.refreshToken, as: RefreshTokenPayload.self)
        } catch {
            throw Abort(.unauthorized, reason: "Invalid refresh token")
        }
        let user = try await User.find(UUID(uuidString: payload.subject.value), on: req.db)
        let newAccess = AccessTokenPayload(
            subject: payload.subject,
            expiration: .init(value: Date().addingTimeInterval(3600)),
            email: user?.email ?? "user@example.com",
            role: user?.role ?? "user"
        )
        let token = try req.jwt.sign(newAccess)
        let res = Response(status: .ok)
        try res.content.encode(["accessToken": token], as: .json)
        return res
    }

    @Sendable
    func register(req: Request) async throws -> Response {
        req.logger.info("POST /auth/register")
        req.headers.contentType = .json
        let body = try req.content.decode(RegisterRequest.self)
        
        // Validate input
        guard !body.email.isEmpty, !body.password.isEmpty, !body.name.isEmpty else {
            throw Abort(.badRequest, reason: "Email, password, and name are required")
        }
        
        guard body.email.contains("@") else {
            throw Abort(.badRequest, reason: "Invalid email format")
        }
        
        guard body.password.count >= 6 else {
            throw Abort(.badRequest, reason: "Password must be at least 6 characters")
        }
        
        // Check if user already exists
        let existingUser = try await User.query(on: req.db)
            .filter(\.$email == body.email)
            .first()
        
        if existingUser != nil {
            throw Abort(.badRequest, reason: "User with this email already exists")
        }
        
        // Create new user
        let user = User(
            email: body.email,
            name: body.name,
            role: "user", // Default role for new registrations
            passwordHash: try Bcrypt.hash(body.password)
        )
        
        try await user.save(on: req.db)
        req.logger.info("User registered successfully", metadata: ["email": .string(user.email)])
        
        // Return success response
        let res = Response(status: .created)
        try res.content.encode([
            "message": "User registered successfully",
            "userId": user.id?.uuidString ?? "",
            "email": user.email,
            "name": user.name
        ], as: .json)
        return res
    }
}

// MARK: - Users
struct UsersController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        routes.get("users", "me", use: me)
    }

    @Sendable
    func me(req: Request) async throws -> UserDTO {
        req.logger.info("GET /users/me")
        let payload = try req.auth.require(AccessTokenPayload.self)
        guard let user = try await User.find(UUID(uuidString: payload.subject.value), on: req.db) else {
            throw Abort(.unauthorized)
        }
        return UserDTO(
            id: user.id!.uuidString,
            email: user.email,
            name: user.name,
            role: user.role,
            createdAt: user.createdAt ?? Date()
        )
    }
}

// MARK: - Cars & Lookups
struct CarsController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let cars = routes.grouped("cars")
        cars.get("fuel-types", use: fuelTypes)
        cars.get("body-types", use: bodyTypes)
        cars.get("drive-wheels", use: driveWheels)
        cars.get("filter", ":makeId", ":modelId", use: filter)
    }

    @Sendable
    func fuelTypes(req: Request) async throws -> [LookupItemDTO] {
        req.logger.info("GET /cars/fuel-types")
        let rows = try await LookupItem.query(on: req.db).filter(\.$type == "fuelType").all()
        return rows.map { LookupItemDTO(id: $0.id!.uuidString, name: $0.name) }
    }

    @Sendable
    func bodyTypes(req: Request) async throws -> [LookupItemDTO] {
        req.logger.info("GET /cars/body-types")
        let rows = try await LookupItem.query(on: req.db).filter(\.$type == "bodyType").all()
        return rows.map { LookupItemDTO(id: $0.id!.uuidString, name: $0.name) }
    }

    @Sendable
    func driveWheels(req: Request) async throws -> [LookupItemDTO] {
        req.logger.info("GET /cars/drive-wheels")
        let rows = try await LookupItem.query(on: req.db).filter(\.$type == "driveWheels").all()
        return rows.map { LookupItemDTO(id: $0.id!.uuidString, name: $0.name) }
    }

    @Sendable
    func filter(req: Request) async throws -> Response {
        req.logger.info("GET /cars/filter/:makeId/:modelId", metadata: ["makeId": .string(req.parameters.get("makeId") ?? ""), "modelId": .string(req.parameters.get("modelId") ?? "")])
        guard let makeIdStr = req.parameters.get("makeId"), let modelIdStr = req.parameters.get("modelId"),
              let makeId = UUID(uuidString: makeIdStr), let modelId = UUID(uuidString: modelIdStr) else {
            throw Abort(.badRequest, reason: "Invalid makeId/modelId")
        }
        let page = (try? req.query.get(Int.self, at: "page")) ?? 1
        let limit = (try? req.query.get(Int.self, at: "limit")) ?? 20
        let all = try await Car.query(on: req.db)
            .filter(\.$makeId == makeId)
            .filter(\.$modelId == modelId)
            .all()
        if all.isEmpty { return Response(status: .noContent) }
        let slice = Array(all.prefix(limit))
        let carDTOs: [CarDTO] = slice.map { car in
            CarDTO(
                id: car.id!.uuidString,
                makeId: car.makeId.uuidString,
                modelId: car.modelId.uuidString,
                makeName: car.makeName,
                modelName: car.modelName,
                year: car.year,
                mileage: car.mileage,
                price: car.price,
                fuelType: nil,
                bodyType: nil,
                driveWheels: nil,
                condition: car.condition,
                images: car.images,
                sellerId: car.$seller.id.uuidString,
                createdAt: car.createdAt ?? Date()
            )
        }
        let pagination = PaginationDTO(page: page, limit: limit, total: all.count, totalPages: Int(ceil(Double(all.count) / Double(limit))))
        let payload = CarListResponseDTO(items: carDTOs, pagination: pagination)
        let res = Response(status: .ok)
        try res.content.encode(payload, as: .json)
        return res
    }
}

struct LookupsController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        routes.get("makes", use: makes)
        routes.get("models", ":makeId", use: models)
    }

    @Sendable
    func makes(req: Request) async throws -> [LookupItemDTO] {
        req.logger.info("GET /makes")
        let rows = try await LookupItem.query(on: req.db).filter(\.$type == "make").all()
        return rows.map { LookupItemDTO(id: $0.id!.uuidString, name: $0.name) }
    }

    @Sendable
    func models(req: Request) async throws -> [LookupItemDTO] {
        req.logger.info("GET /models/:makeId", metadata: ["makeId": .string(req.parameters.get("makeId") ?? "")])
        guard let makeIdStr = req.parameters.get("makeId"), let makeId = UUID(uuidString: makeIdStr) else { throw Abort(.badRequest) }
        let rows = try await LookupItem.query(on: req.db)
            .filter(\.$type == "model")
            .filter(\.$parent.$id == makeId)
            .all()
        return rows.map { LookupItemDTO(id: $0.id!.uuidString, name: $0.name) }
    }
}

// MARK: - Auctions
struct AuctionsController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let auctions = routes.grouped("auctions")
        auctions.get(use: list)
        auctions.post(use: create)
    }

    @Sendable
    func list(req: Request) async throws -> Response {
        req.logger.info("GET /auctions")
        let page = (try? req.query.get(Int.self, at: "page")) ?? 1
        let limit = (try? req.query.get(Int.self, at: "limit")) ?? 20
        let all = try await Auction.query(on: req.db).all()
        let slice = Array(all.prefix(limit))
        let dtos = slice.map { a in
            AuctionDTO(
                id: a.id!.uuidString,
                carId: a.$car.id.uuidString,
                startTime: a.startTime,
                endTime: a.endTime,
                startingBid: a.startingBid,
                reservePrice: a.reservePrice,
                status: a.status
            )
        }
        let pagination = PaginationDTO(page: page, limit: limit, total: all.count, totalPages: Int(ceil(Double(all.count) / Double(limit))))
        let res = Response(status: .ok)
        try res.content.encode(AuctionListResponseDTO(items: dtos, pagination: pagination), as: .json)
        return res
    }

    struct CreateAuctionRequest: Content {
        let carId: String
        let startTime: Date
        let endTime: Date
        let startingBid: Double
    }

    @Sendable
    func create(req: Request) async throws -> Response {
        req.logger.info("POST /auctions")
        let input = try req.content.decode(CreateAuctionRequest.self)
        guard let carUUID = UUID(uuidString: input.carId), try await Car.find(carUUID, on: req.db) != nil else {
            throw Abort(.badRequest, reason: "Invalid carId")
        }
        let a = Auction()
        a.$car.id = carUUID
        a.startTime = input.startTime
        a.endTime = input.endTime
        a.startingBid = input.startingBid
        a.reservePrice = nil
        a.status = "open"
        try await a.save(on: req.db)
        let dto = AuctionDTO(id: a.id!.uuidString, carId: carUUID.uuidString, startTime: a.startTime, endTime: a.endTime, startingBid: a.startingBid, reservePrice: a.reservePrice, status: a.status)
        let res = Response(status: .created)
        try res.content.encode(dto, as: .json)
        return res
    }
}

// MARK: - Bids
struct BidsController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        routes.post("auctions", ":auctionId", "bids", use: create)
    }

    struct CreateBidRequest: Content { let amount: Double }

    @Sendable
    func create(req: Request) async throws -> Response {
        req.logger.info("POST /auctions/:auctionId/bids", metadata: ["auctionId": .string(req.parameters.get("auctionId") ?? "")])
        guard let auctionIdStr = req.parameters.get("auctionId"), let auctionId = UUID(uuidString: auctionIdStr) else { throw Abort(.badRequest) }
        let input = try req.content.decode(CreateBidRequest.self)
        let payload = try req.auth.require(AccessTokenPayload.self)
        guard let bidderId = UUID(uuidString: payload.subject.value) else { throw Abort(.unauthorized) }
        guard try await Auction.find(auctionId, on: req.db) != nil else { throw Abort(.badRequest, reason: "Auction not found") }
        let b = Bid()
        b.$auction.id = auctionId
        b.$bidder.id = bidderId
        b.amount = input.amount
        try await b.save(on: req.db)
        let dto = BidDTO(id: b.id!.uuidString, auctionId: auctionId.uuidString, bidderId: bidderId.uuidString, amount: b.amount, createdAt: b.createdAt ?? Date())
        let res = Response(status: .created)
        try res.content.encode(dto, as: .json)
        return res
    }
}

// MARK: - Payments
struct PaymentsController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        routes.post("payments", use: create)
    }

    struct CreatePaymentRequest: Content { let amount: Double; let currency: String }

    @Sendable
    func create(req: Request) async throws -> Response {
        req.logger.info("POST /payments")
        let input = try req.content.decode(CreatePaymentRequest.self)
        let p = Payment()
        p.amount = input.amount
        p.currency = input.currency
        p.status = "created"
        try await p.save(on: req.db)
        let dto = PaymentDTO(id: p.id!.uuidString, amount: p.amount, currency: p.currency, status: p.status, createdAt: p.createdAt ?? Date())
        let res = Response(status: .created)
        try res.content.encode(dto, as: .json)
        return res
    }
}

// MARK: - Assets
struct AssetsController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        routes.on(.POST, "assets", "upload", body: .collect(maxSize: "10mb"), use: upload)
    }

    @Sendable
    func upload(req: Request) async throws -> Response {
        req.logger.info("POST /assets/upload")
        struct Upload: Content { var file: File }
        let input = try req.content.decode(Upload.self)
        let id = UUID()
        let uploadsDir = req.application.directory.publicDirectory + "uploads/"
        try FileManager.default.createDirectory(atPath: uploadsDir, withIntermediateDirectories: true)
        let filename = "\(id.uuidString)-\(input.file.filename)"
        let path = "uploads/\(filename)"
        try await req.fileio.writeFile(input.file.data, at: uploadsDir + filename)
        let assetModel = Asset()
        assetModel.id = id
        assetModel.url = "/\(path)"
        assetModel.contentType = input.file.contentType?.description ?? "application/octet-stream"
        try await assetModel.save(on: req.db)
        let res = Response(status: .created)
        try res.content.encode(AssetDTO(id: id.uuidString, url: assetModel.url, contentType: assetModel.contentType), as: .json)
        return res
    }
}

// MARK: - Comments (split public GET and protected POST)
struct CommentsPublicController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let comments = routes.grouped("cars", ":carId", "comments")
        comments.get(use: list)
    }

    @Sendable
    func list(req: Request) async throws -> Response {
        req.logger.info("GET /cars/:carId/comments", metadata: ["carId": .string(req.parameters.get("carId") ?? "")])
        guard let carIdStr = req.parameters.get("carId"), let carId = UUID(uuidString: carIdStr) else { throw Abort(.badRequest) }
        let page = (try? req.query.get(Int.self, at: "page")) ?? 1
        let limit = (try? req.query.get(Int.self, at: "limit")) ?? 20
        let all = try await Comment.query(on: req.db).filter(\.$car.$id == carId).all()
        let slice = Array(all.prefix(limit))
        let items = slice.map { c in CommentDTO(id: c.id!.uuidString, userId: c.$user.id.uuidString, carId: c.$car.id.uuidString, text: c.text, createdAt: c.createdAt ?? Date()) }
        let pagination = PaginationDTO(page: page, limit: limit, total: all.count, totalPages: Int(ceil(Double(all.count) / Double(limit))))
        let res = Response(status: .ok)
        try res.content.encode(CommentListResponseDTO(items: items, pagination: pagination), as: .json)
        return res
    }
}

struct CommentsController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let comments = routes.grouped("cars", ":carId", "comments")
        comments.post(use: create)
    }

    struct CreateCommentRequest: Content { let text: String }

    @Sendable
    func create(req: Request) async throws -> Response {
        req.logger.info("POST /cars/:carId/comments", metadata: ["carId": .string(req.parameters.get("carId") ?? "")])
        guard let carIdStr = req.parameters.get("carId"), let carId = UUID(uuidString: carIdStr) else { throw Abort(.badRequest) }
        let body = try req.content.decode(CreateCommentRequest.self)
        let payload = try req.auth.require(AccessTokenPayload.self)
        guard let userId = UUID(uuidString: payload.subject.value) else { throw Abort(.unauthorized) }
        let c = Comment()
        c.$user.id = userId
        c.$car.id = carId
        c.text = body.text
        try await c.save(on: req.db)
        let res = Response(status: .created)
        try res.content.encode(CommentDTO(id: c.id!.uuidString, userId: userId.uuidString, carId: carId.uuidString, text: c.text, createdAt: c.createdAt ?? Date()), as: .json)
        return res
    }
}

// MARK: - Favourites
struct FavouritesController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        routes.get("users", ":userId", "favourites", use: list)
    }

    @Sendable
    func list(req: Request) async throws -> [CarDTO] {
        req.logger.info("GET /users/:userId/favourites", metadata: ["userId": .string(req.parameters.get("userId") ?? "")])
        guard let userIdStr = req.parameters.get("userId"), let userId = UUID(uuidString: userIdStr) else { throw Abort(.badRequest) }
        let favs = try await Favourite.query(on: req.db).filter(\.$user.$id == userId).all()
        let carIds: [UUID] = favs.map { $0.$car.id }
        if carIds.isEmpty { return [] }
        let cars = try await Car.query(on: req.db).filter(\.$id ~~ carIds).all()
        return cars.map { car in
            CarDTO(
                id: car.id!.uuidString,
                makeId: car.makeId.uuidString,
                modelId: car.modelId.uuidString,
                makeName: car.makeName,
                modelName: car.modelName,
                year: car.year,
                mileage: car.mileage,
                price: car.price,
                fuelType: nil,
                bodyType: nil,
                driveWheels: nil,
                condition: car.condition,
                images: car.images,
                sellerId: car.$seller.id.uuidString,
                createdAt: car.createdAt ?? Date()
            )
        }
    }
}

// MARK: - Search
struct SearchController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        routes.get("search", use: search)
    }

    @Sendable
    func search(req: Request) async throws -> Response {
        req.logger.info("GET /search", metadata: ["q": .string((try? req.query.get(String.self, at: "q")) ?? "")])
        let q = (try? req.query.get(String.self, at: "q"))?.lowercased() ?? ""
        let all = try await Car.query(on: req.db).all()
        let filtered = all.filter { $0.makeName.lowercased().contains(q) || $0.modelName.lowercased().contains(q) }
        let page = (try? req.query.get(Int.self, at: "page")) ?? 1
        let limit = (try? req.query.get(Int.self, at: "limit")) ?? 20
        let slice = Array(filtered.prefix(limit))
        let cars: [CarDTO] = slice.map { car in
            CarDTO(
                id: car.id!.uuidString,
                makeId: car.makeId.uuidString,
                modelId: car.modelId.uuidString,
                makeName: car.makeName,
                modelName: car.modelName,
                year: car.year,
                mileage: car.mileage,
                price: car.price,
                fuelType: nil,
                bodyType: nil,
                driveWheels: nil,
                condition: car.condition,
                images: car.images,
                sellerId: car.$seller.id.uuidString,
                createdAt: car.createdAt ?? Date()
            )
        }
        let pagination = PaginationDTO(page: page, limit: limit, total: filtered.count, totalPages: Int(ceil(Double(filtered.count) / Double(limit))))
        let res = Response(status: .ok)
        try res.content.encode(SearchResponseDTO(cars: cars, pagination: pagination), as: .json)
        return res
    }
}
