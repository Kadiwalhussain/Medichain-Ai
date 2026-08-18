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

    private var loadGeneration = 0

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
        loadGeneration += 1
        let generation = loadGeneration
        let requested = filter
        let ownerId = environment.session.user?.id

        if requested.isUnfiltered, let ownerId, let hit = environment.cache.audit(for: ownerId) {
            events = hit.value
            cachedAt = hit.fetchedAt
            needsWallet = false
        } else if !requested.isUnfiltered {
            events = []
        }

        guard environment.path.isSatisfied else {
            isLoading = false
            return
        }

        isLoading = true
        errorMessage = nil
        defer {
            if generation == loadGeneration {
                isLoading = false
            }
        }

        do {
            let list = try await environment.api.audit(requested)
            guard generation == loadGeneration else { return }
            events = list
            cachedAt = environment.clock.now
            needsWallet = false
            if requested.isUnfiltered, let ownerId {
                environment.cache.saveAudit(list, ownerUserId: ownerId)
            }
        } catch is CancellationError {
            return
        } catch {
            guard generation == loadGeneration else { return }
            if (error as? APIError)?.isMissingWallet == true {
                events = []
                needsWallet = true
                errorMessage = nil
                return
            }
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
