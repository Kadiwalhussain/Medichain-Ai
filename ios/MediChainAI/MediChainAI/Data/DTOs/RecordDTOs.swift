import Foundation

enum AccessReason: String, Codable, Sendable, Equatable {
    case owner
    case granted
    case offline_grant
    case denied
    case no_wallet
    case no_contract
}

struct MedicalRecordDTO: Codable, Equatable, Sendable, Identifiable {
    var id: String
    var title: String
    var type: RecordType
    var facility: String?
    var provider: String?
    var summary: String?
    var mimeType: String
    var fileName: String
    var fileSize: Int
    var ipfsCid: String
    var ipfsCidHash: String
    var onChainRecordId: String
    var patientWallet: String
    var status: RecordStatus
    var txHash: String?
    var chainId: Int?
    var createdAt: Date
}

struct RecordDetailRecord: Codable, Equatable, Sendable {
    var id: String
    var userId: String
    var title: String
    var type: RecordType
    var facility: String?
    var provider: String?
    var summary: String?
    var mimeType: String
    var fileName: String
    var fileSize: Int
    var ipfsCid: String
    var ipfsCidHash: String
    var onChainRecordId: String
    var patientWallet: String
    var status: RecordStatus
    var txHash: String?
    var chainId: Int?
    var createdAt: Date
}

struct RecordDetailResponse: Decodable, Equatable, Sendable {
    var record: RecordDetailRecord
    var access: AccessReason
}

struct CreateRecordRequest: Encodable, Equatable, Sendable {
    var title: String
    var type: RecordType
    var facility: String?
    var provider: String?
    var summary: String?
    var mimeType: String
    var fileName: String
    var fileSize: Int
    var ipfsCid: String
    var aesKeyRawBase64: String
    var iv: String
    var patientWallet: String
}

struct PatchRecordRequest: Encodable, Equatable, Sendable {
    var status: RecordStatus?
    var txHash: String?
    var chainId: Int?
}

struct PatchedRecordDTO: Decodable, Equatable, Sendable {
    var id: String
    var status: String
    var txHash: String?
    var chainId: Int?
    var ipfsCid: String
    var onChainRecordId: String
    var ipfsCidHash: String
}

struct DecryptKeyResponse: Decodable, Equatable, Sendable {
    var aesKeyRawBase64: String
    var ipfsCid: String
    var mimeType: String
    var fileName: String
    var iv: String
    var access: AccessReason
}

struct IPFSUploadResponse: Decodable, Equatable, Sendable {
    var cid: String
    var gatewayUrl: String
    var provider: String
    var pinataConfigured: Bool
}

extension MedicalRecordDTO {
    var asDomain: MedicalRecord {
        MedicalRecord(
            id: id,
            title: title,
            type: type,
            date: createdAt,
            facility: facility ?? "Patient vault",
            provider: provider,
            summary: summary,
            status: status,
            fileName: fileName,
            fileSize: fileSize,
            mimeType: mimeType,
            ipfsCid: ipfsCid,
            ipfsCidHash: ipfsCidHash,
            onChainRecordId: onChainRecordId,
            patientWallet: patientWallet,
            txHash: txHash,
            chainId: chainId,
            gatewayUrl: "/api/ipfs/\(ipfsCid)"
        )
    }
}
