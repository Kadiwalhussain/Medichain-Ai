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

struct AuditEventDTO: Codable, Equatable, Sendable, Identifiable {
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

    var activityKind: ActivityKind {
        switch eventType {
        case "grant", "revoke": return .permission
        case "upload": return .upload
        case "view": return .access
        case "emergency", "emergency_claim", "critical_update": return .emergency
        case "analyze", "insight": return .ai
        default: return .system
        }
    }

    var activityTitle: String {
        switch eventType {
        case "grant": return "Permission granted"
        case "revoke": return "Permission revoked"
        case "upload": return "Record uploaded"
        case "view": return "Record viewed"
        case "emergency", "emergency_claim": return "Emergency access"
        case "critical_update": return "Emergency card updated"
        default: return eventType.replacingOccurrences(of: "_", with: " ").capitalized
        }
    }
}
