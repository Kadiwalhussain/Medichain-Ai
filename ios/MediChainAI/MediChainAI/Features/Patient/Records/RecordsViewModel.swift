import Foundation
import Observation

@MainActor
@Observable
final class RecordsViewModel {
    var records: [MedicalRecordDTO] = []
    var search = ""
    var typeFilter: RecordType?
    var dateFrom: Date?
    var dateTo: Date?
    var isLoading = false
    var errorMessage: String?
    var cachedAt: Date?
    var showUpload = false

    var filtered: [MedicalRecordDTO] {
        RecordListFilter.apply(
            records: records,
            search: search,
            type: typeFilter,
            from: dateFrom,
            to: dateTo
        )
    }

    func load(_ environment: AppEnvironment) async {
        let ownerId = environment.session.user?.id
        if let ownerId, let hit = environment.cache.records(for: ownerId) {
            records = hit.value.sorted { $0.createdAt > $1.createdAt }
            cachedAt = hit.fetchedAt
        }
        guard environment.path.isSatisfied else {
            isLoading = false
            return
        }
        isLoading = records.isEmpty
        errorMessage = nil
        defer { isLoading = false }
        do {
            let list = try await environment.api.listRecords().sorted { $0.createdAt > $1.createdAt }
            records = list
            cachedAt = environment.clock.now
            if let ownerId {
                environment.cache.saveRecords(list, ownerUserId: ownerId)
            }
        } catch {
            if records.isEmpty {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func upsert(_ record: MedicalRecordDTO, environment: AppEnvironment) {
        if let index = records.firstIndex(where: { $0.id == record.id }) {
            records[index] = record
        } else {
            records.insert(record, at: 0)
        }
        records.sort { $0.createdAt > $1.createdAt }
        if let ownerId = environment.session.user?.id {
            environment.cache.saveRecords(records, ownerUserId: ownerId)
        }
    }
}
