import Foundation
import Observation

@MainActor
@Observable
final class OverviewViewModel {
    var recordCount = 0
    var activeGrants = 0
    var lastInsight: String?
    var emergencyActive = false
    var events: [AuditEventDTO] = []
    var auditNeedsWallet = false
    var isLoading = false
    var errorMessage: String?
    var cachedAt: Date?
    var isStale = false

    func load(_ environment: AppEnvironment) async {
        let ownerId = environment.session.user?.id
        paintCache(environment, ownerId: ownerId)
        guard environment.path.isSatisfied else {
            isLoading = false
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        var latest: Date?
        do {
            let list = try await environment.api.listRecords()
            recordCount = list.count
            if let ownerId { environment.cache.saveRecords(list, ownerUserId: ownerId) }
            latest = environment.clock.now
        } catch {
            note(error)
        }

        do {
            let response = try await environment.api.listPermissions()
            activeGrants = response.grants.filter(\.active).count
            if let ownerId { environment.cache.savePermissions(response, ownerUserId: ownerId) }
            latest = environment.clock.now
        } catch {
            if (error as? APIError)?.isMissingWallet == true {
                activeGrants = 0
            } else {
                note(error)
            }
        }

        do {
            let list = try await environment.api.listInsights()
            lastInsight = list.first.map { MCFormat.truncate($0.summary) }
            if let ownerId { environment.cache.saveInsights(list, ownerUserId: ownerId) }
            latest = environment.clock.now
        } catch {
            note(error)
        }

        do {
            let response = try await environment.api.getCriticalInfo()
            emergencyActive = response.info?.published == true
            if let ownerId { environment.cache.saveEmergency(published: emergencyActive, ownerUserId: ownerId) }
            latest = environment.clock.now
        } catch {
            note(error)
        }

        do {
            let list = try await environment.api.audit(AuditFilter())
            events = list
            auditNeedsWallet = false
            if let ownerId { environment.cache.saveAudit(list, ownerUserId: ownerId) }
            latest = environment.clock.now
        } catch {
            if (error as? APIError)?.isMissingWallet == true {
                events = []
                auditNeedsWallet = true
            } else {
                note(error)
            }
        }

        if let latest {
            cachedAt = latest
            isStale = false
        }
    }

    private func paintCache(_ environment: AppEnvironment, ownerId: String?) {
        guard let ownerId else { return }
        var stamp: Date?
        var stale = false
        if let hit = environment.cache.records(for: ownerId) {
            recordCount = hit.value.count
            stamp = minDate(stamp, hit.fetchedAt)
            stale = stale || hit.freshness != .fresh
        }
        if let hit = environment.cache.permissions(for: ownerId) {
            activeGrants = hit.value.grants.filter(\.active).count
            stamp = minDate(stamp, hit.fetchedAt)
            stale = stale || hit.freshness != .fresh
        }
        if let hit = environment.cache.insights(for: ownerId) {
            lastInsight = hit.value.first.map { MCFormat.truncate($0.summary) }
            stamp = minDate(stamp, hit.fetchedAt)
            stale = stale || hit.freshness != .fresh
        }
        if let hit = environment.cache.emergency(for: ownerId) {
            emergencyActive = hit.value
            stamp = minDate(stamp, hit.fetchedAt)
            stale = stale || hit.freshness != .fresh
        }
        if let hit = environment.cache.audit(for: ownerId) {
            events = hit.value
            stamp = minDate(stamp, hit.fetchedAt)
            stale = stale || hit.freshness != .fresh
        }
        cachedAt = stamp
        isStale = stale
    }

    private func note(_ error: Error) {
        if errorMessage == nil {
            errorMessage = error.medichainDisplay
        }
    }

    private func minDate(_ lhs: Date?, _ rhs: Date) -> Date {
        guard let lhs else { return rhs }
        return min(lhs, rhs)
    }
}
