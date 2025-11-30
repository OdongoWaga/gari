// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "gari",
    platforms: [
       .macOS(.v13)
    ],
    dependencies: [
        // 💧 A server-side Swift web framework.
        .package(url: "https://github.com/vapor/vapor.git", from: "4.115.0"),
        // 🗄 An ORM for SQL and NoSQL databases.
        .package(url: "https://github.com/vapor/fluent.git", from: "4.9.0"),
        // 🐘 Fluent driver for Postgres.
        .package(url: "https://github.com/vapor/fluent-postgres-driver.git", from: "2.8.0"),
        // 🔵 Non-blocking, event-driven networking for Swift. Used for custom executors
        .package(url: "https://github.com/apple/swift-nio.git", from: "2.65.0"),
        // 🔐 JWT support for Vapor
        .package(url: "https://github.com/vapor/jwt.git", from: "4.0.0"),
        // 🔒 TLS/SSL (NIOSSL) when directly imported
        .package(url: "https://github.com/apple/swift-nio-ssl.git", from: "2.23.0"),
        // 🔧 SQLKit for raw SQL in tests
        .package(url: "https://github.com/vapor/sql-kit.git", from: "3.28.0"),
        // 📦 Shared DTOs between backend and iOS app
        .package(path: "../GariShared"),
    ],
    targets: [
        .executableTarget(
            name: "gari",
            dependencies: [
                .product(name: "Fluent", package: "fluent"),
                .product(name: "FluentPostgresDriver", package: "fluent-postgres-driver"),
                .product(name: "Vapor", package: "vapor"),
                .product(name: "NIOCore", package: "swift-nio"),
                .product(name: "NIOPosix", package: "swift-nio"),
                .product(name: "JWT", package: "jwt"),
                .product(name: "NIOSSL", package: "swift-nio-ssl"),
                .product(name: "GariShared", package: "GariShared"),
            ],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "gariTests",
            dependencies: [
                .target(name: "gari"),
                .product(name: "XCTVapor", package: "vapor"),
                .product(name: "SQLKit", package: "sql-kit"),
            ],
            swiftSettings: swiftSettings
        )
    ]
)

var swiftSettings: [SwiftSetting] { [
    .enableUpcomingFeature("ExistentialAny"),
] }
