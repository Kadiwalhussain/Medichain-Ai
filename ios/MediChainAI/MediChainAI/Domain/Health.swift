import Foundation

struct HealthReading: Equatable, Hashable, Identifiable, Sendable {
    var date: Date
    var systolic: Int
    var diastolic: Int
    var glucose: Int

    var id: Date { date }
}

struct PatientSummary: Equatable, Hashable, Sendable {
    var totalRecords: Int
    var activePermissions: Int
    var lastAiInsight: String
    var emergencyCardActive: Bool
}
