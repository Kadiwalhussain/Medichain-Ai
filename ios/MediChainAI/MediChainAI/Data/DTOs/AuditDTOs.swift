import Foundation

enum AuditSource: String, Codable, Sendable, Equatable {
    case db
    case chain
}

struct AuditFilter: Encodable, Equatable, Sendable {
    var eventType: String?
    var provider: String?
    var from: String?
    var to: String?
    var q: String?
}

struct AuditEventDTO: Decodable, Equatable, Sendable, Identifiable {
    var id: String
    var source: AuditSource
    var eventType: String
    var actorWallet: String
    var provider: String?
    var recordId: String?
    var txHash: String?
    var chainId: Int?
    var timestamp: Date
    var explorerUrl: String?
    var meta: String?
}
