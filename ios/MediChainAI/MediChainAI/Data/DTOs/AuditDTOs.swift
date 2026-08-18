import Foundation

enum AuditSource: String, Codable, Sendable, Equatable {
    case db
    case chain
}

enum AuditEventType: String, CaseIterable, Identifiable, Sendable, Equatable {
    case all
    case upload
    case grant
    case revoke
    case emergency
    case view
    case criticalUpdate = "critical_update"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "All types"
        default: return rawValue
        }
    }

    var queryValue: String? {
        self == .all ? nil : rawValue
    }
}

struct AuditFilter: Encodable, Equatable, Sendable {
    var eventType: String?
    var provider: String?
    var from: String?
    var to: String?
    var q: String?

    var isUnfiltered: Bool {
        (eventType == nil || eventType == AuditEventType.all.rawValue)
            && (provider?.isEmpty ?? true)
            && (from?.isEmpty ?? true)
            && (to?.isEmpty ?? true)
            && (q?.isEmpty ?? true)
    }

    static func make(
        eventType: AuditEventType = .all,
        provider: String = "",
        from: Date? = nil,
        to: Date? = nil,
        q: String = "",
        calendar: Calendar = .current
    ) -> AuditFilter {
        let trimmedProvider = provider.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let trimmedQuery = q.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return AuditFilter(
            eventType: eventType.queryValue,
            provider: trimmedProvider.isEmpty ? nil : trimmedProvider,
            from: from.map { MCFormat.yyyyMMdd($0, calendar: calendar) },
            to: to.map { MCFormat.yyyyMMdd($0, calendar: calendar) },
            q: trimmedQuery.isEmpty ? nil : trimmedQuery
        )
    }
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
