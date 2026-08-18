import Foundation

struct AnalyzeReportRequest: Encodable, Equatable, Sendable {
    var text: String?
    var title: String?
    var recordType: String?
    var recordId: String?
    var imageBase64: String?
    var imageMediaType: String?
    var persist: Bool
}

struct AnalyzeReportResponse: Decodable, Equatable, Sendable {
    var analysis: ReportAnalysis
    var insightId: String?
    var aiConfigured: Bool
    var mistralConfigured: Bool?
    var claudeConfigured: Bool?
}

struct ClinicalBrief: Decodable, Equatable, Sendable {
    var headline: String
    var patientSnapshot: String
    var priorities: [String]
    var redFlags: [String]
    var suggestedQuestions: [String]
    var handoffNotes: String
    var model: String
    var generatedAt: Date
}

struct FacilityOpsBrief: Decodable, Equatable, Sendable {
    var headline: String
    var capacity: String
    var riskWatch: [String]
    var actionItems: [String]
    var complianceNotes: String
    var model: String
    var generatedAt: Date
}

struct ClinicalBriefResponse: Decodable, Equatable, Sendable {
    var brief: ClinicalBrief
    var aiConfigured: Bool
}

struct FacilityOpsResponse: Decodable, Equatable, Sendable {
    var brief: FacilityOpsBrief
    var aiConfigured: Bool
}

struct ClinicalBriefRequest: Encodable, Equatable, Sendable {
    var patientId: String
}

struct ChatRequest: Encodable, Equatable, Sendable {
    var insightId: String
    var question: String
}
