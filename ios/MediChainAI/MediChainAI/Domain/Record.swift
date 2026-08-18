import Foundation

enum RecordType: String, CaseIterable, Identifiable, Sendable, Equatable, Hashable, Codable {
    case prescription
    case lab
    case imaging
    case discharge
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .prescription: return "Prescription"
        case .lab: return "Lab"
        case .imaging: return "Imaging"
        case .discharge: return "Discharge"
        case .other: return "Other"
        }
    }

    var systemImage: String {
        switch self {
        case .prescription: return "pills"
        case .lab: return "flask"
        case .imaging: return "xray"
        case .discharge: return "door.left.hand.open"
        case .other: return "doc.text"
        }
    }
}

enum RecordStatus: String, CaseIterable, Identifiable, Sendable, Equatable, Hashable, Codable {
    case ready
    case pending
    case processing
    case pendingChain = "pending_chain"
    case confirmed
    case failed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ready: return "Ready"
        case .pending: return "Pending"
        case .processing: return "Processing"
        case .pendingChain: return "Pending chain"
        case .confirmed: return "Confirmed"
        case .failed: return "Failed"
        }
    }
}

enum UploadStep: String, CaseIterable, Identifiable, Sendable, Equatable, Hashable {
    case idle
    case encrypting
    case uploading
    case saving
    case confirming
    case done
    case error

    var id: String { rawValue }

    var title: String {
        switch self {
        case .idle: return "Ready"
        case .encrypting: return "Encrypt"
        case .uploading: return "Upload"
        case .saving: return "Save"
        case .confirming: return "Confirm"
        case .done: return "Done"
        case .error: return "Error"
        }
    }
}

struct MedicalRecord: Identifiable, Equatable, Hashable, Sendable {
    var id: String
    var title: String
    var type: RecordType
    var date: Date
    var facility: String
    var provider: String?
    var summary: String?
    var status: RecordStatus
    var fileName: String?
    var fileSize: Int?
    var mimeType: String?
    var ipfsCid: String?
    var ipfsCidHash: String?
    var onChainRecordId: String?
    var patientWallet: String?
    var txHash: String?
    var chainId: Int?
    var gatewayUrl: String?
}
