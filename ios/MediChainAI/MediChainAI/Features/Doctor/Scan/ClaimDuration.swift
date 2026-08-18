import Foundation

enum ClaimDuration: Int, CaseIterable, Identifiable, Equatable, Sendable {
    case oneMinute = 60
    case fiveMinutes = 300
    case oneHour = 3600
    case oneDay = 86400
    case sevenDays = 604800

    static let `default` = ClaimDuration.oneHour

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .oneMinute: return "1 minute"
        case .fiveMinutes: return "5 minutes"
        case .oneHour: return "1 hour"
        case .oneDay: return "1 day"
        case .sevenDays: return "7 days"
        }
    }

    var accessibilityLabel: String { "Claim duration \(title)" }
}
