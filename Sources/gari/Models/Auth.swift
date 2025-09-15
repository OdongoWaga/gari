import Vapor
import JWT

struct AccessTokenPayload: JWTPayload, Authenticatable {
    var subject: SubjectClaim
    var expiration: ExpirationClaim
    var email: String
    var role: String

    func verify(using signer: JWTSigner) throws {
        try self.expiration.verifyNotExpired()
    }
}

struct AccessTokenAuthenticator: JWTAuthenticator {
    typealias Payload = AccessTokenPayload
    
    func authenticate(jwt: AccessTokenPayload, for request: Request) -> EventLoopFuture<Void> {
        request.auth.login(jwt)
        return request.eventLoop.makeSucceededFuture(())
    }
}

extension AccessTokenPayload {
    static func authenticator() -> AccessTokenAuthenticator {
        AccessTokenAuthenticator()
    }

    static func guardMiddleware() -> any Middleware { Self.guardMiddleware(throwing: Abort(.unauthorized)) }
}

struct RefreshTokenPayload: JWTPayload {
    var subject: SubjectClaim
    var expiration: ExpirationClaim

    func verify(using signer: JWTSigner) throws {
        try self.expiration.verifyNotExpired()
    }
}

enum UserRole: String, Codable {
    case admin
    case user
}


