import Foundation

struct DoctorWorkspaceDTO: Decodable, Equatable, Sendable {
    var doctor: DoctorInfo
    var patients: [ProviderPatientDTO]
    var stats: DoctorStats
    var recentActivity: [WorkspaceActivity]
}

struct DoctorInfo: Decodable, Equatable, Sendable {
    var id: String
    var name: String?
    var email: String?
    var walletAddress: String?
    var specialty: String
}

struct DoctorStats: Decodable, Equatable, Sendable {
    var sharedPatients: Int
    var activeGrants: Int
    var emergencyClaims: Int
    var recordsAccessible: Int
    var pendingReviews: Int
}

struct ProviderPatientDTO: Decodable, Equatable, Sendable, Identifiable {
    var id: String
    var name: String
    var email: String
    var walletAddress: String?
    var grants: [ProviderGrantDTO]
    var records: [ProviderRecordDTO]
    var insights: [ProviderInsightDTO]
    var criticalInfo: CriticalSubset?
    var emergencyClaim: ProviderEmergencyClaim?
    var lastActivityAt: Date?
}

struct ProviderGrantDTO: Decodable, Equatable, Sendable {
    var recordId: String?
    var meta: String?
    var createdAt: Date
    var active: Bool
    var scope: GrantScope
}

struct ProviderRecordDTO: Decodable, Equatable, Sendable, Identifiable {
    var id: String
    var title: String
    var type: String
    var facility: String?
    var summary: String?
    var createdAt: Date
    var status: String
}

struct ProviderInsightDTO: Decodable, Equatable, Sendable, Identifiable {
    var id: String
    var recordTitle: String
    var summary: String
    var model: String
    var flaggedCount: Int
    var createdAt: Date
}

struct ProviderEmergencyClaim: Decodable, Equatable, Sendable {
    var id: String
    var expiresAt: Date
    var durationSeconds: Int
    var active: Bool
}

struct WorkspaceActivity: Decodable, Equatable, Sendable, Identifiable {
    var id: String
    var title: String
    var type: String
    var meta: String?
    var createdAt: Date
}

struct HospitalWorkspaceDTO: Decodable, Equatable, Sendable {
    var facility: HospitalFacility
    var stats: HospitalStats
    var providers: [HospitalProvider]
    var departments: [HospitalDepartment]
    var policies: [HospitalPolicy]
    var recentPatients: [HospitalPatient]
    var emergencyClaims: [HospitalEmergencyClaim]
    var recentAudit: [HospitalAuditRow]
}

struct HospitalFacility: Decodable, Equatable, Sendable {
    var name: String
    var code: String
    var region: String
    var network: String
    var adminName: String?
    var adminEmail: String?
    var beds: Int
}

struct HospitalStats: Decodable, Equatable, Sendable {
    var patients: Int
    var providers: Int
    var records: Int
    var activeGrants: Int
    var emergencyClaims: Int
    var aiInsights: Int
    var avgOccupancy: Int
}

struct HospitalProvider: Decodable, Equatable, Sendable, Identifiable {
    var id: String
    var name: String
    var email: String
    var specialty: String
    var status: String
    var walletAddress: String?
    var activeGrants: Int
    var views: Int
}

struct HospitalDepartment: Decodable, Equatable, Sendable {
    var name: String
    var beds: Int
    var occupancy: Double
    var staff: Int
}

struct HospitalPolicy: Decodable, Equatable, Sendable, Identifiable {
    var id: String
    var title: String
    var detail: String
    var status: String
}

struct HospitalPatient: Decodable, Equatable, Sendable, Identifiable {
    var id: String
    var name: String
    var email: String
    var bloodGroup: String
    var conditions: String
    var walletAddress: String?
    var records: Int
    var insights: Int
    var emergencyPublished: Bool
    var createdAt: Date
}

struct HospitalEmergencyClaim: Decodable, Equatable, Sendable, Identifiable {
    var id: String
    var patientWallet: String
    var providerName: String
    var expiresAt: Date
    var createdAt: Date
    var active: Bool
    var durationSeconds: Int
}

struct HospitalAuditRow: Decodable, Equatable, Sendable, Identifiable {
    var id: String
    var eventType: String
    var patientWallet: String
    var actorWallet: String
    var meta: String?
    var createdAt: Date
}
