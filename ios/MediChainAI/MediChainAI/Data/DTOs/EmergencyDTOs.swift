import Foundation

struct EmergencyTokenDTO: Codable, Equatable, Sendable {
    var token: String
    var active: Bool
    var patientWallet: String
}

struct CriticalInfoRecord: Codable, Equatable, Sendable {
    var id: String
    var userId: String
    var bloodGroup: String
    var allergies: String
    var chronicConditions: String
    var currentMedications: String
    var emergencyContact: String?
    var notes: String?
    var published: Bool
    var payloadHash: String?
    var updatedAt: Date
    var createdAt: Date
}

struct CriticalInfoHashes: Codable, Equatable, Sendable {
    var bloodGroupHash: String
    var allergiesHash: String
    var chronicConditionsHash: String
    var medicationsHash: String
    var payloadHash: String
}

struct CriticalInfoResponse: Decodable, Equatable, Sendable {
    var info: CriticalInfoRecord?
    var token: EmergencyTokenDTO?
    var hashes: CriticalInfoHashes?
}

struct CriticalInfoRequest: Encodable, Equatable, Sendable {
    var bloodGroup: String
    var allergies: String
    var chronicConditions: String
    var currentMedications: String
    var emergencyContact: String?
    var notes: String?
    var published: Bool

    /// Next `PUT` treats omitted optionals as "leave previous". Always send keys
    /// so a cleared contact/notes actually clears (`""`).
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(bloodGroup, forKey: .bloodGroup)
        try container.encode(allergies, forKey: .allergies)
        try container.encode(chronicConditions, forKey: .chronicConditions)
        try container.encode(currentMedications, forKey: .currentMedications)
        try container.encode(emergencyContact ?? "", forKey: .emergencyContact)
        try container.encode(notes ?? "", forKey: .notes)
        try container.encode(published, forKey: .published)
    }

    private enum CodingKeys: String, CodingKey {
        case bloodGroup, allergies, chronicConditions, currentMedications
        case emergencyContact, notes, published
    }
}

struct EmergencyTeaser: Decodable, Equatable, Sendable {
    var token: String
    var patientWallet: String
    var patientName: String
    var criticalPublished: Bool
}

struct EmergencyClaimRequest: Encodable, Equatable, Sendable {
    var token: String
    var providerWallet: String
    var durationSeconds: Int
    var txHash: String?
    var chainId: Int?
}

struct EmergencyClaimDTO: Decodable, Equatable, Sendable, Identifiable {
    var id: String
    var patientWallet: String
    var providerWallet: String
    var providerUserId: String?
    var durationSeconds: Int
    var expiresAt: Date
    var txHash: String?
    var chainId: Int?
    var createdAt: Date
}

struct RevealClaim: Decodable, Equatable, Sendable {
    var expiresAt: Date
    var txHash: String?
    var providerWallet: String
}

struct CriticalSubset: Codable, Equatable, Sendable {
    var bloodGroup: String
    var allergies: String
    var chronicConditions: String
    var currentMedications: String
    var emergencyContact: String?
    var notes: String?
}

struct EmergencyReveal: Decodable, Equatable, Sendable {
    var patientWallet: String
    var critical: CriticalSubset
    var claim: RevealClaim?
}

struct RevealEmergencyRequest: Encodable, Equatable, Sendable {
    var providerWallet: String
}
