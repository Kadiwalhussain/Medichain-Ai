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

enum DemoHealth {
    /// Bundled `mockHealthTrends`. Not clinical-device data. Card title is "Demo trends".
    static let trends: [HealthReading] = [
        reading(2026, 1, 5, 128, 82, 112),
        reading(2026, 1, 12, 126, 80, 108),
        reading(2026, 1, 19, 132, 84, 118),
        reading(2026, 1, 26, 124, 78, 104),
        reading(2026, 2, 2, 122, 76, 101),
        reading(2026, 2, 9, 130, 81, 110),
        reading(2026, 2, 16, 121, 75, 98),
        reading(2026, 2, 23, 119, 74, 96),
        reading(2026, 3, 2, 125, 79, 105),
        reading(2026, 3, 9, 118, 73, 94),
        reading(2026, 3, 16, 120, 74, 97),
        reading(2026, 3, 23, 117, 72, 92)
    ]

    private static func reading(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        _ systolic: Int,
        _ diastolic: Int,
        _ glucose: Int
    ) -> HealthReading {
        var components = DateComponents()
        components.calendar = Calendar(identifier: .gregorian)
        components.timeZone = TimeZone(secondsFromGMT: 0)
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12
        return HealthReading(
            date: components.date ?? Date(timeIntervalSince1970: 0),
            systolic: systolic,
            diastolic: diastolic,
            glucose: glucose
        )
    }
}
