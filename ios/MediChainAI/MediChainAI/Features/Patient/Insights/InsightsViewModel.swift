import Foundation
import Observation

@MainActor
@Observable
final class InsightsViewModel {
    var insights: [AiInsightListItem] = []
    var isLoading = false
    var errorMessage: String?
    var cachedAt: Date?
    var showAnalyze = false
    var pendingDetail: AiInsightListItem?

    func load(_ environment: AppEnvironment) async {
        let ownerId = environment.session.user?.id
        if let ownerId, let hit = environment.cache.insights(for: ownerId) {
            insights = hit.value.sorted { $0.createdAt > $1.createdAt }
            cachedAt = hit.fetchedAt
        }
        guard environment.path.isSatisfied else {
            isLoading = false
            return
        }
        isLoading = insights.isEmpty
        errorMessage = nil
        defer { isLoading = false }
        do {
            let list = try await environment.api.listInsights().sorted { $0.createdAt > $1.createdAt }
            insights = list
            cachedAt = environment.clock.now
            if let ownerId {
                environment.cache.saveInsights(list, ownerUserId: ownerId)
            }
        } catch {
            if insights.isEmpty {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func prepend(_ item: AiInsightListItem, environment: AppEnvironment) {
        insights.removeAll { $0.id == item.id }
        insights.insert(item, at: 0)
        insights.sort { $0.createdAt > $1.createdAt }
        if let ownerId = environment.session.user?.id {
            environment.cache.saveInsights(insights, ownerUserId: ownerId)
        }
        pendingDetail = item
    }
}
