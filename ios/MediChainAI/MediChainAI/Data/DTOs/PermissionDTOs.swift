import Foundation

enum GrantScope: String, Codable, Sendable, Equatable {
    case vault
    case record
    case emergency

    var title: String {
        switch self {
        case .vault: return "Vault"
        case .record: return "Record"
        case .emergency: return "Emergency"
        }
    }
}

enum PermissionScopeID {
    static let allRecords = "ALL_RECORDS"
}

struct PermissionGrantDTO: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var providerWallet: String
    var providerName: String?
    var providerEmail: String?
    var recordId: String?
    var recordTitle: String?
    var scope: GrantScope
    var active: Bool
    var meta: String?
    var txHash: String?
    var createdAt: Date

    /// Wire `recordId` for revoke. Nil/empty scoped rows must not become vault-wide.
    var revokeRecordId: String? {
        if scope == .vault || recordId == PermissionScopeID.allRecords {
            return PermissionScopeID.allRecords
        }
        guard let recordId, !recordId.isEmpty else { return nil }
        return recordId
    }
}

struct PermissionDoctorDTO: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var name: String
    var email: String
    var walletAddress: String?
}

struct PermissionRecordDTO: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var title: String
    var type: String
    var onChainRecordId: String
}

struct PermissionsResponse: Codable, Equatable, Sendable {
    var grants: [PermissionGrantDTO]
    var doctors: [PermissionDoctorDTO]
    var records: [PermissionRecordDTO]
    var contractsConfigured: Bool
}

struct PermissionActionRequest: Encodable, Equatable, Sendable {
    var action: String
    var providerWallet: String
    var recordId: String
    var meta: String?
}

struct PermissionActionResponse: Decodable, Equatable, Sendable {
    var ok: Bool
    var action: String
    var providerWallet: String
    var recordId: String
    var hybrid: Bool
    var message: String
}
