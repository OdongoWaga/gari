import XCTest
import Vapor
import Fluent
import SQLKit
import XCTVapor
@testable import gari

final class DatabaseConnectionTests: APITestCase {
    func testDatabaseConnectivityOrSkip() async throws {
        guard let url = Environment.get("DATABASE_URL"), !url.isEmpty else {
            throw XCTSkip("DATABASE_URL not set; skipping database connectivity test")
        }

        // Try a simple connection by running a trivial query via SQL
        let db = app.db
        guard let sql = db as? SQLDatabase else {
            XCTFail("Database is not an SQLDatabase")
            return
        }
        struct One: Decodable { let one: Int }
        let rows = try await sql.raw(SQLQueryString("SELECT 1 as one")).all(decoding: One.self)
        XCTAssertEqual(rows.first?.one, 1)
    }
}
