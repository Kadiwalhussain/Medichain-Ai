import Foundation
import Observation

@MainActor
@Observable
final class AuditViewModel {
    var events: [AuditEventDTO] = []
    var eventType: AuditEventType = .all
    var provider = ""
    var query = ""
    var dateFrom: Date?
    var dateTo: Date?
    var isLoading = false
    var errorMessage: String?
    var needsWallet = false
    var cachedAt: Date?

    var filter: AuditFilter {
        AuditFilter.make(
            eventType: eventType,
            provider: provider,
            from: dateFrom,
            to: dateTo,
            q: query
        )
    }

    var filterKey: String {
        [
            eventType.rawValue,
            provider,
            query,
            dateFrom.map { MCFormat.yyyyMMdd($0) } ?? "",
            dateTo.map { MCFormat.yyyyMMdd($0) } ?? ""
        ].joined(separator: "|")
    }

    func load(_ environment: AppEnvironment) async {
        let ownerId = environment.session.user?.id
        if filter.isUnfiltered, let ownerId, let hit = environment.cache.audit(for: ownerId) {
            events = hit.value
            cachedAt = hit.fetchedAt
            needsWallet = false
        }
        guard environment.path.isSatisfied else {
            isLoading = false
            return
        }
        isLoading = events.isEmpty
        errorMessage = nil
        defer { isLoading = false }
        do {
            let list = try await environment.api.audit(filter)
            events = list
            cachedAt = environment.clock.now
            needsWallet = false
            if filter.isUnfiltered, let ownerId {
                environment.cache.saveAudit(list, ownerUserId: ownerId)
            }
        } catch {
            if (error as? APIError)?.isMissingWallet == true {
                events = []
                needsWallet = true
                errorMessage = nil
                return
            }
            if events.isEmpty {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }
}
