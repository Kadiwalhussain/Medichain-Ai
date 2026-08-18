import Foundation

enum Role: String, CaseIterable, Identifiable, Sendable, Equatable, Hashable, Codable {
    case patient = "PATIENT"
    case doctor = "DOCTOR"
    case hospitalAdmin = "HOSPITAL_ADMIN"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .patient: return "Patient"
        case .doctor: return "Doctor"
        case .hospitalAdmin: return "Hospital admin"
        }
    }

    var description: String {
        switch self {
        case .patient:
            return "Own your records, grant access, and get AI summaries of your health history."
        case .doctor:
            return "Request patient access, review shared records, and collaborate with care teams."
        case .hospitalAdmin:
            return "Manage facility access policies, staff linkage, and institutional workflows."
        }
    }

    var systemImage: String {
        switch self {
        case .patient: return "person.crop.circle"
        case .doctor: return "stethoscope"
        case .hospitalAdmin: return "building.2"
        }
    }
}
