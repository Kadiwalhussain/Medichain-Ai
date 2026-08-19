import Foundation
import Observation

@MainActor
@Observable
final class DoctorWorkspaceViewModel {
    var workspace: DoctorWorkspaceDTO?
    var isLoading = false
    var errorMessage: String?
    var cachedAt: Date?

    var doctor: DoctorInfo? { workspace?.doctor }
    var stats: DoctorStats? { workspace?.stats }
    var patients: [ProviderPatientDTO] { workspace?.patients ?? [] }
    var activity: [WorkspaceActivity] { workspace?.recentActivity ?? [] }

    func patient(id: String) -> ProviderPatientDTO? {
        patients.first { $0.id == id }
    }

    func load(_ environment: AppEnvironment) async {
        let ownerId = environment.session.user?.id
        paintCache(environment, ownerId: ownerId)
        guard environment.path.isSatisfied else {
            isLoading = false
            if workspace == nil {
                errorMessage = Self.offlineUnavailableMessage
            } else {
                errorMessage = nil
            }
            return
        }
        isLoading = workspace == nil
        errorMessage = nil
        defer { isLoading = false }
        do {
            let live = try await environment.api.doctorWorkspace()
            workspace = live
            cachedAt = environment.clock.now
            if let ownerId, let data = try? MediChainJSON.encoder().encode(live) {
                environment.cache.saveWorkspace(
                    key: Self.cacheKey(ownerId),
                    ownerUserId: ownerId,
                    data: data
                )
            }
        } catch {
            if workspace == nil {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    /// Offline with no cache — distinct from an online 200 with `patients: []`.
    static let offlineUnavailableMessage =
        "You're offline. Shared patients appear when the path is satisfied."

    /// Design §12: `doctor:{id}` / `hospital:{id}`.
    static func cacheKey(_ ownerUserId: String) -> String {
        "doctor:\(ownerUserId)"
    }

    private func paintCache(_ environment: AppEnvironment, ownerId: String?) {
        guard let ownerId, let hit = environment.cache.workspace(key: Self.cacheKey(ownerId)),
              let cached = try? MediChainJSON.decode(DoctorWorkspaceDTO.self, from: hit.value)
        else { return }
        workspace = cached
        cachedAt = hit.fetchedAt
    }
}

extension ProviderPatientDTO {
    var hasActiveEmergency: Bool { emergencyClaim?.active == true }
    var hasActiveVault: Bool { grants.contains { $0.scope == .vault && $0.active } }
    var activeGrantCount: Int { grants.filter(\.active).count }
    var sortedGrants: [ProviderGrantDTO] {
        grants.sorted { lhs, rhs in
            if lhs.active != rhs.active { return lhs.active && !rhs.active }
            return lhs.createdAt > rhs.createdAt
        }
    }

    var initials: String {
        let parts = name.split(separator: " ").filter { $0.lowercased() != "dr." }
        let letters = parts.compactMap { $0.first.map(String.init) }
        return letters.prefix(2).joined().uppercased()
    }
}

extension ProviderGrantDTO {
    var scopeTitle: String {
        switch scope {
        case .vault: return "Vault-wide"
        case .emergency: return "Emergency"
        case .record: return meta.flatMap { $0.isEmpty ? nil : $0 } ?? "Record grant"
        }
    }
}

extension ProviderRecordDTO {
    var recordType: RecordType { RecordType(rawValue: type) ?? .other }
    var recordStatus: RecordStatus { RecordStatus(rawValue: status) ?? .confirmed }
}

extension WorkspaceActivity {
    var systemImage: String {
        switch type {
        case "emergency": return "light.beacon.max"
        case "grant": return "key"
        case "view": return "eye"
        default: return "clock"
        }
    }
}

extension RecordDetailRecord {
    var asMedicalRecordDTO: MedicalRecordDTO {
        MedicalRecordDTO(
            id: id,
            title: title,
            type: type,
            facility: facility,
            provider: provider,
            summary: summary,
            mimeType: mimeType,
            fileName: fileName,
            fileSize: fileSize,
            ipfsCid: ipfsCid,
            ipfsCidHash: ipfsCidHash,
            onChainRecordId: onChainRecordId,
            patientWallet: patientWallet,
            status: status,
            txHash: txHash,
            chainId: chainId,
            createdAt: createdAt
        )
    }
}
