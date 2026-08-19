import Foundation

enum FlaggedSeverity: String, CaseIterable, Identifiable, Sendable, Equatable, Hashable, Codable {
    case low
    case moderate
    case high
    case info

    var id: String { rawValue }

    var title: String {
        switch self {
        case .low: return "Low"
        case .moderate: return "Moderate"
        case .high: return "High"
        case .info: return "Info"
        }
    }
}

struct FlaggedValue: Equatable, Hashable, Identifiable, Sendable, Codable {
    var name: String
    var value: String
    var referenceRange: String?
    var severity: FlaggedSeverity
    var explanation: String

    var id: String { name }

    func identity(at index: Int) -> String {
        "\(index)|\(name)|\(value)"
    }
}

struct ReportAnalysis: Equatable, Hashable, Sendable, Codable {
    var summary: String
    var flaggedValues: [FlaggedValue]
    var questionsForDoctor: [String]
    var model: String
    var analyzedAt: Date
}

struct AiInsightListItem: Identifiable, Equatable, Hashable, Sendable, Codable {
    var id: String
    var recordId: String
    var recordTitle: String
    var recordType: String
    var summary: String
    var flaggedCount: Int
    var model: String
    var createdAt: Date
}

struct AiInsightDetail: Identifiable, Equatable, Hashable, Sendable, Codable {
    var id: String
    var recordId: String
    var recordTitle: String
    var recordType: String
    var summary: String
    var flaggedCount: Int
    var model: String
    var createdAt: Date
    var flaggedValues: [FlaggedValue]
    var questionsForDoctor: [String]
    var sourceExcerpt: String?

    var listItem: AiInsightListItem {
        AiInsightListItem(
            id: id,
            recordId: recordId,
            recordTitle: recordTitle,
            recordType: recordType,
            summary: summary,
            flaggedCount: flaggedCount,
            model: model,
            createdAt: createdAt
        )
    }
}

enum Copy {
    static let aiDisclaimer =
        "This is an AI-generated summary for educational purposes only and does not replace professional medical advice."

    /// Prototype honesty — do not claim “only you have the key.”
    static let prototypeHonesty =
        "Files are encrypted on your iPhone before upload. The service stores ciphertext and a wrapped key. Only you and people you grant can unlock."
}
