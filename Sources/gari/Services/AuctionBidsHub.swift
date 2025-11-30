import Vapor

// Actor to manage WebSocket clients per auction and broadcast messages safely
actor AuctionBidsHub {
    static let shared = AuctionBidsHub()

    // auctionId -> set of WebSocket identifiers to sockets (with associated userId)
    private struct ClientInfo { let socket: WebSocket; let userId: UUID }
    private var auctionIdToSockets: [UUID: [ObjectIdentifier: ClientInfo]] = [:]

    // Rate limiting: auctionId -> userId -> last bid time
    private var lastBidAtByAuctionAndUser: [UUID: [UUID: Date]] = [:]

    func join(auctionId: UUID, socket: WebSocket, userId: UUID) {
        let key = ObjectIdentifier(socket)
        var map = auctionIdToSockets[auctionId] ?? [:]
        map[key] = ClientInfo(socket: socket, userId: userId)
        auctionIdToSockets[auctionId] = map
    }

    func leave(auctionId: UUID, socket: WebSocket) {
        let key = ObjectIdentifier(socket)
        guard var map = auctionIdToSockets[auctionId] else { return }
        map.removeValue(forKey: key)
        if map.isEmpty {
            auctionIdToSockets.removeValue(forKey: auctionId)
        } else {
            auctionIdToSockets[auctionId] = map
        }
    }

    func broadcast(auctionId: UUID, text: String) async {
        guard let map = auctionIdToSockets[auctionId] else { return }
        for (_, info) in map {
            do {
                try await info.socket.send(text)
            } catch {
                // Ignore send errors for individual sockets
            }
        }
    }

    func shouldAllowBid(auctionId: UUID, userId: UUID, minIntervalMs: Int) -> Bool {
        let now = Date()
        var userMap = lastBidAtByAuctionAndUser[auctionId] ?? [:]
        if let last = userMap[userId] {
            if now.timeIntervalSince(last) * 1000.0 < Double(minIntervalMs) {
                return false
            }
        }
        userMap[userId] = now
        lastBidAtByAuctionAndUser[auctionId] = userMap
        return true
    }
}


