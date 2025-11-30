import Vapor
@_exported import GariShared

// DTOs now come from GariShared package
// Extend them with Content conformance for Vapor

extension PaginationDTO: Content {}
extension UserDTO: Content {}
extension LookupItemDTO: Content {}
extension CarDTO: Content {}
extension CarListResponseDTO: Content {}
extension AuctionDTO: Content {}
extension BidDTO: Content {}
extension PaymentDTO: Content {}
extension AssetDTO: Content {}
extension CommentDTO: Content {}
extension AuctionListResponseDTO: Content {}
extension CommentListResponseDTO: Content {}
extension SearchResponseDTO: Content {}


