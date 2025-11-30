import Vapor
import Fluent

struct RealtimeBidsController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        routes.webSocket("ws", "auctions", ":auctionId", onUpgrade: onUpgrade)
    }

    private func onUpgrade(req: Request, ws: WebSocket) {
        guard let auctionIdStr = req.parameters.get("auctionId"), let auctionId = UUID(uuidString: auctionIdStr) else {
            ws.close(promise: nil)
            return
        }

        // Require JWT via Authorization header or token query param
        let token:
            String? = req.headers.bearerAuthorization?.token ?? req.query[String.self, at: "token"]
        guard let jwt = token else {
            ws.send("{\"type\":\"error\",\"reason\":\"Missing token\"}")
            ws.close(promise: nil)
            return
        }
        let payload: AccessTokenPayload
        do {
            payload = try req.jwt.verify(jwt, as: AccessTokenPayload.self)
        } catch {
            ws.send("{\"type\":\"error\",\"reason\":\"Invalid token\"}")
            ws.close(promise: nil)
            return
        }
        guard let userId = UUID(uuidString: payload.subject.value) else {
            ws.close(promise: nil)
            return
        }

        Task { await AuctionBidsHub.shared.join(auctionId: auctionId, socket: ws, userId: userId) }

        ws.onClose.whenComplete { _ in
            Task { await AuctionBidsHub.shared.leave(auctionId: auctionId, socket: ws) }
        }

        // Incoming messages are bid attempts
        ws.onText { _, text in
            Task {
                await handleIncomingBid(req: req, auctionId: auctionId, userId: userId, text: text)
            }
        }

        // Notify join
        Task { await AuctionBidsHub.shared.broadcast(auctionId: auctionId, text: "{\"type\":\"join\"}") }
    }

    private func handleIncomingBid(req: Request, auctionId: UUID, userId: UUID, text: String) async {
        struct IncomingBid: Content { let amount: Double }
        do {
            // Validate auction exists and is active
            guard let auction = try await Auction.find(auctionId, on: req.db) else { return }
            guard auction.status == "active", auction.endTime > Date() else { return }

            // Decode bid
            guard let data = text.data(using: .utf8) else { return }
            let incoming = try JSONDecoder().decode(IncomingBid.self, from: data)

            // Find current highest bid
            let currentHighest = try await Bid.query(on: req.db)
                .filter(\.$auction.$id == auctionId)
                .sort(\.$amount, .descending)
                .first()
            let base = max(auction.startingBid, (currentHighest?.amount ?? auction.startingBid))
            let increment = Double(Environment.get("MIN_BID_INCREMENT") ?? "100") ?? 100
            let minAcceptable = base + increment
            guard incoming.amount > minAcceptable else {
                let msg = "{\"type\":\"reject\",\"reason\":\"Bid must exceed \(minAcceptable)\"}"
                await AuctionBidsHub.shared.broadcast(auctionId: auctionId, text: msg)
                return
            }

            // Rate limit per user
            let rateLimitMs = Int(Environment.get("BID_RATE_LIMIT_MS") ?? "500") ?? 500
            let allowed = await AuctionBidsHub.shared.shouldAllowBid(auctionId: auctionId, userId: userId, minIntervalMs: rateLimitMs)
            guard allowed else {
                await AuctionBidsHub.shared.broadcast(auctionId: auctionId, text: "{\"type\":\"reject\",\"reason\":\"Rate limited\"}")
                return
            }

            // Persist bid
            let bid = Bid()
            bid.id = UUID()
            bid.$auction.id = auctionId
            bid.$bidder.id = userId
            bid.amount = incoming.amount
            try await bid.save(on: req.db)

            // Broadcast accepted bid
            let payload = "{\"type\":\"bid\",\"amount\":\(incoming.amount),\"bidderId\":\"\(userId.uuidString)\"}"
            await AuctionBidsHub.shared.broadcast(auctionId: auctionId, text: payload)
        } catch {
            req.logger.report(error: error)
            await AuctionBidsHub.shared.broadcast(auctionId: auctionId, text: "{\"type\":\"error\"}")
        }
    }
}


