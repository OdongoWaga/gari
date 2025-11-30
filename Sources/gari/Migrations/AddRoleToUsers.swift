import Fluent
import SQLKit

struct AddRoleToUsers: AsyncMigration {
    func prepare(on db: any Database) async throws {
        // Use raw SQL to ensure we can add with default and set NOT NULL safely
        if let sql = db as? SQLDatabase {
            try await sql.raw("""
                ALTER TABLE "users" ADD COLUMN IF NOT EXISTS "role" TEXT;
            """).run()
            try await sql.raw("""
                UPDATE "users" SET "role" = 'user' WHERE "role" IS NULL;
            """).run()
            try await sql.raw("""
                ALTER TABLE "users" ALTER COLUMN "role" SET NOT NULL;
            """).run()
        } else {
            // Fallback using Fluent schema builder (may fail if existing rows exist)
            try await db.schema("users").field("role", .string, .required).update()
        }
    }

    func revert(on db: any Database) async throws {
        if let sql = db as? SQLDatabase {
            try await sql.raw("""
                ALTER TABLE "users" DROP COLUMN IF EXISTS "role";
            """).run()
        } else {
            try await db.schema("users").deleteField("role").update()
        }
    }
}


