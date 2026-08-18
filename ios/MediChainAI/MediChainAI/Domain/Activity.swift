import Foundation

enum ActivityKind: String, CaseIterable, Identifiable, Sendable, Equatable, Hashable {
    case access
    case upload
    case permission
    case ai
    case emergency
    case system

    var id: String { rawValue }

    var title: String {
        switch self {
        case .access: return "Access"
        case .upload: return "Upload"
        case .permission: return "Permission"
        case .ai: return "AI"
        case .emergency: return "Emergency"
        case .system: return "System"
        }
    }

    var systemImage: String {
        switch self {
        case .access: return "eye"
        case .upload: return "arrow.up.doc"
        case .permission: return "key"
        case .ai: return "brain.head.profile"
        case .emergency: return "light.beacon.max"
        case .system: return "gearshape"
        }
    }
}

struct ActivityItem: Identifiable, Equatable, Hashable, Sendable {
    var id: String
    var title: String
    var description: String
    var type: ActivityKind
    var timestamp: Date
}
