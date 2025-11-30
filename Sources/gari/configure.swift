import NIOSSL
import Fluent
import FluentPostgresDriver
import Vapor
import JWT
import SQLKit

public func configure(_ app: Application) async throws {
    app.logger.info("Configuring application")
    // Serve static files from /Public (for uploaded assets)
    app.middleware.use(FileMiddleware(publicDirectory: app.directory.publicDirectory))

    // Database configuration: prefer DATABASE_URL (Neon-ready)
    if let databaseURL = Environment.get("DATABASE_URL"), let pgConfig = PostgresConfiguration(url: databaseURL) {
        app.logger.info("Using DATABASE_URL for Postgres", metadata: ["url": .string(databaseURL)])
        app.databases.use(.postgres(configuration: pgConfig), as: .psql)
    } else {
        // Fallback to discrete env vars for local dev
        app.logger.info("Using discrete DB env vars for Postgres")
        app.databases.use(.postgres(configuration: .init(
            hostname: Environment.get("DATABASE_HOST") ?? "localhost",
            port: Environment.get("DATABASE_PORT").flatMap(Int.init(_:)) ?? SQLPostgresConfiguration.ianaPortNumber,
            username: Environment.get("DATABASE_USERNAME") ?? "vapor_username",
            password: Environment.get("DATABASE_PASSWORD") ?? "vapor_password",
            database: Environment.get("DATABASE_NAME") ?? "vapor_database",
            tls: .prefer(try .init(configuration: .clientDefault))
        )), as: .psql)
    }

    // Ensure legacy databases have required columns (idempotent)
    do {
        if let sql = app.db as? any SQLDatabase {
            try await sql.raw("""
                ALTER TABLE "users" ADD COLUMN IF NOT EXISTS "role" TEXT;
            """).run()
            try await sql.raw("""
                UPDATE "users" SET "role" = 'user' WHERE "role" IS NULL;
            """).run()
            try await sql.raw("""
                ALTER TABLE "users" ALTER COLUMN "role" SET NOT NULL;
            """).run()
        }
    } catch {
        app.logger.warning("Failed ensuring users.role column: \(error.localizedDescription)")
    }

    // JWT signer configuration via env var JWT_SECRET
    let jwtSecret = Environment.get("JWT_SECRET") ?? "dev-only-insecure-secret-change-me"
    app.jwt.signers.use(.hs256(key: jwtSecret))
    app.logger.info("JWT configured")

    // Ensure JSON encoders/decoders use compatible Date strategies
    ContentConfiguration.global.use(
        encoder: {
            let enc = JSONEncoder()
            enc.dateEncodingStrategy = .iso8601
            return enc
        }(),
        for: .json
    )
    ContentConfiguration.global.use(
        decoder: {
            let dec = JSONDecoder()
            dec.dateDecodingStrategy = .iso8601
            return dec
        }(),
        for: .json
    )

    // Custom error formatting middleware for {"error": {code, message}}
    app.middleware.use(ErrorFormattingMiddleware())
    app.logger.info("ErrorFormattingMiddleware enabled")

    // Seed in-memory data store (stubbed) - skip in tests to avoid duplication
    if app.environment != .testing {
        try InMemoryStore.shared.seed()
    }

    // Register migrations
    app.migrations.add(CreateUser())
    app.migrations.add(AddRoleToUsers())
    app.migrations.add(CreateLookupItem())
    app.migrations.add(CreateCar())
    app.migrations.add(CreateAuction())
    app.migrations.add(CreateBid())
    app.migrations.add(CreatePayment())
    app.migrations.add(CreateAsset())
    app.migrations.add(CreateComment())
    app.migrations.add(CreateFavourite())
    if Environment.get("SEED_DUMMY_DATA") == "true" {
        app.migrations.add(SeedDummyData())
    }

    if Environment.get("AUTO_MIGRATE") == "true" {
        app.logger.info("Running autoMigrate")
        try await app.autoMigrate()
    }

    // Register routes
    try routes(app)
    app.logger.info("Routes registered")
}
