import Foundation
import Observation

@MainActor
@Observable
final class PermissionsViewModel {
    var grants: [PermissionGrantDTO] = []
    var doctors: [PermissionDoctorDTO] = []
    var records: [PermissionRecordDTO] = []
    var contractsConfigured = false
    var isLoading = false
    var isMutating = false
    var errorMessage: String?
    var statusMessage: String?
    var needsWallet = false
    var cachedAt: Date?
    var didLoad = false
    var showGrant = false
    var pendingRevoke: PermissionGrantDTO?

    func load(_ environment: AppEnvironment) async {
        let ownerId = environment.session.user?.id
        if let ownerId, let hit = environment.cache.permissions(for: ownerId) {
            apply(hit.value)
            cachedAt = hit.fetchedAt
        }
        guard environment.path.isSatisfied else {
            isLoading = false
            return
        }
        isLoading = grants.isEmpty
        errorMessage = nil
        defer { isLoading = false }
        do {
            let response = try await environment.api.listPermissions()
            apply(response)
            cachedAt = environment.clock.now
            needsWallet = false
            if let ownerId {
                environment.cache.savePermissions(response, ownerUserId: ownerId)
            }
        } catch {
            if (error as? APIError)?.isMissingWallet == true {
                grants = []
                needsWallet = true
                errorMessage = nil
                return
            }
            if grants.isEmpty {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func submit(_ request: PermissionActionRequest, environment: AppEnvironment) async -> String? {
        guard environment.path.isSatisfied else {
            return "You're offline. Grant and revoke are disabled until the path is satisfied."
        }
        isMutating = true
        defer { isMutating = false }
        do {
            let response = try await environment.api.updatePermission(request)
            statusMessage = response.message
            await load(environment)
            return nil
        } catch {
            return (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func revokePending(_ environment: AppEnvironment) async {
        guard let grant = pendingRevoke else { return }
        pendingRevoke = nil
        guard let recordId = grant.revokeRecordId else {
            errorMessage = "This grant has no record id, so revoke was not sent."
            return
        }
        let error = await submit(
            PermissionActionRequest(
                action: "revoke",
                providerWallet: grant.providerWallet,
                recordId: recordId,
                meta: nil
            ),
            environment: environment
        )
        if let error {
            errorMessage = error
        }
    }

    private func apply(_ response: PermissionsResponse) {
        grants = response.grants
        doctors = response.doctors
        records = response.records
        contractsConfigured = response.contractsConfigured
        needsWallet = false
        didLoad = true
    }
}
