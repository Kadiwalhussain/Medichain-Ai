import Foundation
import Observation
import SwiftData

enum CacheFreshness: Equatable, Sendable {
    case fresh
    case staleWhileRevalidate
    case expired
}

struct CacheHit<Value>: Sendable {
    var value: Value
    var fetchedAt: Date
    var freshness: CacheFreshness
}

enum CachePolicy: String, Sendable {
    case records
    case workspace
    case permissions
    case audit
    case insights
    case emergency
    case cid

    /// Honor server Cache-Control from design §12.
    var maxAge: TimeInterval {
        switch self {
        case .records, .permissions, .audit, .insights, .emergency: return 15
        case .workspace: return 10
        case .cid: return 60
        }
    }

    var staleWhileRevalidate: TimeInterval {
        switch self {
        case .records, .permissions, .insights, .emergency: return 30
        case .workspace: return 20
        case .audit: return 15
        case .cid: return 0
        }
    }

    func freshness(fetchedAt: Date, now: Date) -> CacheFreshness {
        let age = now.timeIntervalSince(fetchedAt)
        if age < maxAge { return .fresh }
        if age < maxAge + staleWhileRevalidate { return .staleWhileRevalidate }
        return .expired
    }
}

@Model
final class CachedRecordList {
    @Attribute(.unique) var ownerUserId: String
    var payload: Data
    var fetchedAt: Date

    init(ownerUserId: String, payload: Data, fetchedAt: Date) {
        self.ownerUserId = ownerUserId
        self.payload = payload
        self.fetchedAt = fetchedAt
    }
}

@Model
final class CachedWorkspace {
    @Attribute(.unique) var cacheKey: String
    var ownerUserId: String
    var payload: Data
    var fetchedAt: Date

    init(cacheKey: String, ownerUserId: String, payload: Data, fetchedAt: Date) {
        self.cacheKey = cacheKey
        self.ownerUserId = ownerUserId
        self.payload = payload
        self.fetchedAt = fetchedAt
    }
}

@Model
final class CachedPermissions {
    @Attribute(.unique) var ownerUserId: String
    var payload: Data
    var fetchedAt: Date

    init(ownerUserId: String, payload: Data, fetchedAt: Date) {
        self.ownerUserId = ownerUserId
        self.payload = payload
        self.fetchedAt = fetchedAt
    }
}

@Model
final class CachedAudit {
    @Attribute(.unique) var ownerUserId: String
    var payload: Data
    var fetchedAt: Date

    init(ownerUserId: String, payload: Data, fetchedAt: Date) {
        self.ownerUserId = ownerUserId
        self.payload = payload
        self.fetchedAt = fetchedAt
    }
}

@Model
final class CachedInsightList {
    @Attribute(.unique) var ownerUserId: String
    var payload: Data
    var fetchedAt: Date

    init(ownerUserId: String, payload: Data, fetchedAt: Date) {
        self.ownerUserId = ownerUserId
        self.payload = payload
        self.fetchedAt = fetchedAt
    }
}

@Model
final class CachedEmergency {
    @Attribute(.unique) var ownerUserId: String
    var payload: Data
    var fetchedAt: Date

    init(ownerUserId: String, payload: Data, fetchedAt: Date) {
        self.ownerUserId = ownerUserId
        self.payload = payload
        self.fetchedAt = fetchedAt
    }
}

@Model
final class CachedCID {
    @Attribute(.unique) var cid: String
    var payload: Data
    var fetchedAt: Date

    init(cid: String, payload: Data, fetchedAt: Date) {
        self.cid = cid
        self.payload = payload
        self.fetchedAt = fetchedAt
    }
}

private struct RecordsCacheBox: Codable {
    var records: [MedicalRecordDTO]
}

private struct InsightsCacheBox: Codable {
    var insights: [AiInsightListItem]
}

private struct AuditCacheBox: Codable {
    var events: [AuditEventDTO]
}

private struct EmergencyCacheBox: Codable {
    var published: Bool
}

@MainActor
@Observable
final class MetadataStore {
    private let context: ModelContext
    private let clock: any Clock

    init(inMemory: Bool = false, clock: any Clock = SystemClock()) {
        let schema = Schema([
            CachedRecordList.self,
            CachedWorkspace.self,
            CachedPermissions.self,
            CachedAudit.self,
            CachedInsightList.self,
            CachedEmergency.self,
            CachedCID.self
        ])
        let name = inMemory ? "MediChainMetadata-\(UUID().uuidString)" : "MediChainMetadata"
        let configuration = ModelConfiguration(name, schema: schema, isStoredInMemoryOnly: inMemory)
        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            self.context = ModelContext(container)
        } catch {
            let fallback = ModelConfiguration(
                "MediChainMetadata-memory-\(UUID().uuidString)",
                schema: schema,
                isStoredInMemoryOnly: true
            )
            let container = try! ModelContainer(for: schema, configurations: [fallback])
            self.context = ModelContext(container)
        }
        self.clock = clock
    }

    // MARK: Records

    func records(for ownerUserId: String) -> CacheHit<[MedicalRecordDTO]>? {
        hit(CachedRecordList.self, ownerUserId: ownerUserId, policy: .records) { row in
            try MediChainJSON.decode(RecordsCacheBox.self, from: row.payload).records
        }
    }

    func saveRecords(_ records: [MedicalRecordDTO], ownerUserId: String) {
        upsert(
            CachedRecordList.self,
            ownerUserId: ownerUserId,
            payload: encode(RecordsCacheBox(records: records))
        ) { existing in
            existing ?? CachedRecordList(ownerUserId: ownerUserId, payload: Data(), fetchedAt: clock.now)
        }
    }

    // MARK: Permissions

    func permissions(for ownerUserId: String) -> CacheHit<PermissionsResponse>? {
        hit(CachedPermissions.self, ownerUserId: ownerUserId, policy: .permissions) { row in
            try MediChainJSON.decode(PermissionsResponse.self, from: row.payload)
        }
    }

    func savePermissions(_ response: PermissionsResponse, ownerUserId: String) {
        upsert(
            CachedPermissions.self,
            ownerUserId: ownerUserId,
            payload: encode(response)
        ) { existing in
            existing ?? CachedPermissions(ownerUserId: ownerUserId, payload: Data(), fetchedAt: clock.now)
        }
    }

    // MARK: Insights

    func insights(for ownerUserId: String) -> CacheHit<[AiInsightListItem]>? {
        hit(CachedInsightList.self, ownerUserId: ownerUserId, policy: .insights) { row in
            try MediChainJSON.decode(InsightsCacheBox.self, from: row.payload).insights
        }
    }

    func saveInsights(_ insights: [AiInsightListItem], ownerUserId: String) {
        upsert(
            CachedInsightList.self,
            ownerUserId: ownerUserId,
            payload: encode(InsightsCacheBox(insights: insights))
        ) { existing in
            existing ?? CachedInsightList(ownerUserId: ownerUserId, payload: Data(), fetchedAt: clock.now)
        }
    }

    // MARK: Audit

    func audit(for ownerUserId: String) -> CacheHit<[AuditEventDTO]>? {
        hit(CachedAudit.self, ownerUserId: ownerUserId, policy: .audit) { row in
            try MediChainJSON.decode(AuditCacheBox.self, from: row.payload).events
        }
    }

    func emergency(for ownerUserId: String) -> CacheHit<Bool>? {
        hit(CachedEmergency.self, ownerUserId: ownerUserId, policy: .emergency) { row in
            try MediChainJSON.decode(EmergencyCacheBox.self, from: row.payload).published
        }
    }

    func saveEmergency(published: Bool, ownerUserId: String) {
        upsert(
            CachedEmergency.self,
            ownerUserId: ownerUserId,
            payload: encode(EmergencyCacheBox(published: published))
        ) { existing in
            existing ?? CachedEmergency(ownerUserId: ownerUserId, payload: Data(), fetchedAt: clock.now)
        }
    }

    func saveAudit(_ events: [AuditEventDTO], ownerUserId: String) {
        upsert(
            CachedAudit.self,
            ownerUserId: ownerUserId,
            payload: encode(AuditCacheBox(events: events))
        ) { existing in
            existing ?? CachedAudit(ownerUserId: ownerUserId, payload: Data(), fetchedAt: clock.now)
        }
    }

    // MARK: Workspace

    func workspace(key: String) -> CacheHit<Data>? {
        let now = clock.now
        let descriptor = FetchDescriptor<CachedWorkspace>(
            predicate: #Predicate { $0.cacheKey == key }
        )
        guard let row = try? context.fetch(descriptor).first else { return nil }
        return CacheHit(value: row.payload, fetchedAt: row.fetchedAt, freshness: CachePolicy.workspace.freshness(fetchedAt: row.fetchedAt, now: now))
    }

    func saveWorkspace(key: String, ownerUserId: String, data: Data) {
        let descriptor = FetchDescriptor<CachedWorkspace>(
            predicate: #Predicate { $0.cacheKey == key }
        )
        let row = (try? context.fetch(descriptor).first) ?? CachedWorkspace(
            cacheKey: key,
            ownerUserId: ownerUserId,
            payload: data,
            fetchedAt: clock.now
        )
        row.ownerUserId = ownerUserId
        row.payload = data
        row.fetchedAt = clock.now
        context.insert(row)
        try? context.save()
    }

    // MARK: CID ciphertext (never keys / plaintext)

    func cid(_ cid: String) -> CacheHit<Data>? {
        let now = clock.now
        let descriptor = FetchDescriptor<CachedCID>(
            predicate: #Predicate { $0.cid == cid }
        )
        guard let row = try? context.fetch(descriptor).first else { return nil }
        return CacheHit(value: row.payload, fetchedAt: row.fetchedAt, freshness: CachePolicy.cid.freshness(fetchedAt: row.fetchedAt, now: now))
    }

    func saveCID(_ cid: String, data: Data) {
        let descriptor = FetchDescriptor<CachedCID>(
            predicate: #Predicate { $0.cid == cid }
        )
        let row = (try? context.fetch(descriptor).first) ?? CachedCID(cid: cid, payload: data, fetchedAt: clock.now)
        row.payload = data
        row.fetchedAt = clock.now
        context.insert(row)
        try? context.save()
    }

    func deleteCID(_ cid: String) {
        let descriptor = FetchDescriptor<CachedCID>(
            predicate: #Predicate { $0.cid == cid }
        )
        for row in (try? context.fetch(descriptor)) ?? [] {
            context.delete(row)
        }
        try? context.save()
    }

    /// Sign-out wipe: owner-scoped rows plus every CID blob (CID is not user-keyed).
    func wipe(ownerUserId: String?) {
        if let ownerUserId {
            deleteAll(CachedRecordList.self) { $0.ownerUserId == ownerUserId }
            deleteAll(CachedPermissions.self) { $0.ownerUserId == ownerUserId }
            deleteAll(CachedAudit.self) { $0.ownerUserId == ownerUserId }
            deleteAll(CachedInsightList.self) { $0.ownerUserId == ownerUserId }
            deleteAll(CachedEmergency.self) { $0.ownerUserId == ownerUserId }
            deleteAll(CachedWorkspace.self) { $0.ownerUserId == ownerUserId }
        }
        deleteAll(CachedCID.self) { _ in true }
        try? context.save()
    }

    // MARK: Internals

    private func hit<Model: PersistentModel, Value>(
        _ type: Model.Type,
        ownerUserId: String,
        policy: CachePolicy,
        decode: (Model) throws -> Value
    ) -> CacheHit<Value>? {
        let descriptor = FetchDescriptor<Model>()
        guard let row = try? context.fetch(descriptor).first(where: { ownerId(of: $0) == ownerUserId }),
              let value = try? decode(row)
        else { return nil }
        let fetchedAt = fetchedAt(of: row) ?? .distantPast
        return CacheHit(
            value: value,
            fetchedAt: fetchedAt,
            freshness: policy.freshness(fetchedAt: fetchedAt, now: clock.now)
        )
    }

    private func upsert<Model: PersistentModel>(
        _ type: Model.Type,
        ownerUserId: String,
        payload: Data?,
        make: (Model?) -> Model
    ) {
        guard let payload else { return }
        let descriptor = FetchDescriptor<Model>()
        let existing = (try? context.fetch(descriptor))?.first(where: { ownerId(of: $0) == ownerUserId })
        let row = make(existing)
        setPayload(payload, on: row)
        setFetchedAt(clock.now, on: row)
        context.insert(row)
        try? context.save()
    }

    private func deleteAll<Model: PersistentModel>(_ type: Model.Type, where match: (Model) -> Bool) {
        let rows = (try? context.fetch(FetchDescriptor<Model>())) ?? []
        for row in rows where match(row) {
            context.delete(row)
        }
    }

    private func encode<T: Encodable>(_ value: T) -> Data? {
        try? MediChainJSON.encoder().encode(value)
    }

    private func ownerId(of model: any PersistentModel) -> String? {
        switch model {
        case let row as CachedRecordList: return row.ownerUserId
        case let row as CachedPermissions: return row.ownerUserId
        case let row as CachedAudit: return row.ownerUserId
        case let row as CachedInsightList: return row.ownerUserId
        case let row as CachedEmergency: return row.ownerUserId
        case let row as CachedWorkspace: return row.ownerUserId
        default: return nil
        }
    }

    private func fetchedAt(of model: any PersistentModel) -> Date? {
        switch model {
        case let row as CachedRecordList: return row.fetchedAt
        case let row as CachedPermissions: return row.fetchedAt
        case let row as CachedAudit: return row.fetchedAt
        case let row as CachedInsightList: return row.fetchedAt
        case let row as CachedEmergency: return row.fetchedAt
        case let row as CachedWorkspace: return row.fetchedAt
        case let row as CachedCID: return row.fetchedAt
        default: return nil
        }
    }

    private func setPayload(_ payload: Data, on model: any PersistentModel) {
        switch model {
        case let row as CachedRecordList: row.payload = payload
        case let row as CachedPermissions: row.payload = payload
        case let row as CachedAudit: row.payload = payload
        case let row as CachedInsightList: row.payload = payload
        case let row as CachedEmergency: row.payload = payload
        case let row as CachedWorkspace: row.payload = payload
        case let row as CachedCID: row.payload = payload
        default: break
        }
    }

    private func setFetchedAt(_ date: Date, on model: any PersistentModel) {
        switch model {
        case let row as CachedRecordList: row.fetchedAt = date
        case let row as CachedPermissions: row.fetchedAt = date
        case let row as CachedAudit: row.fetchedAt = date
        case let row as CachedInsightList: row.fetchedAt = date
        case let row as CachedEmergency: row.fetchedAt = date
        case let row as CachedWorkspace: row.fetchedAt = date
        case let row as CachedCID: row.fetchedAt = date
        default: break
        }
    }
}
