import Vapor

struct ErrorFormattingMiddleware: AsyncMiddleware {
    func respond(to request: Request, chainingTo next: any AsyncResponder) async throws -> Response {
        do {
            return try await next.respond(to: request)
        } catch let abort as any AbortError {
            let res = Response(status: abort.status)
            try? res.content.encode(["error": ["code": abort.status.reasonPhrase, "message": abort.reason]], as: .json)
            return res
        } catch {
            request.logger.report(error: error)
            let res = Response(status: .internalServerError)
            try? res.content.encode(["error": ["code": "INTERNAL_ERROR", "message": "Something went wrong"]], as: .json)
            return res
        }
    }
}


