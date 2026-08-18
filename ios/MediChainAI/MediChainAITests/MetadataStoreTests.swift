import XCTest
@testable import MediChainAI

@MainActor
final class MetadataStoreTests: XCTestCase {
    func testRecordsAreScopedByOwnerAndHonorTTL() throws {
        let clock = ControllableClock(Date(timeIntervalSince1970: 1_700_000_000))
        let store = MetadataStore(inMemory: true, clock: clock)
        let ayesha = sampleRecord(id: "r1")
        store.saveRecords([ayesha], ownerUserId: "user-a")
        store.saveRecords([sampleRecord(id: "r2")], ownerUserId: "user-b")

        let hitA = try XCTUnwrap(store.records(for: "user-a"))
        XCTAssertEqual(hitA.value.map(\.id), ["r1"])
        XCTAssertEqual(hitA.freshness, .fresh)
        XCTAssertEqual(store.records(for: "user-b")?.value.map(\.id), ["r2"])

        clock.advance(16)
        XCTAssertEqual(store.records(for: "user-a")?.freshness, .staleWhileRevalidate)
        clock.advance(30)
        XCTAssertEqual(store.records(for: "user-a")?.freshness, .expired)
    }

    func testWipeRemovesOwnerRowsAndAllCIDs() {
        let store = MetadataStore(inMemory: true)
        store.saveRecords([sampleRecord(id: "r1")], ownerUserId: "user-a")
        store.saveRecords([sampleRecord(id: "r2")], ownerUserId: "user-b")
        store.saveCID("bafy1", data: Data("{}".utf8))
        store.savePermissions(
            PermissionsResponse(grants: [], doctors: [], records: [], contractsConfigured: false),
            ownerUserId: "user-a"
        )

        store.saveEmergency(published: true, ownerUserId: "user-a")
        store.wipe(ownerUserId: "user-a")
        XCTAssertNil(store.records(for: "user-a"))
        XCTAssertNil(store.permissions(for: "user-a"))
        XCTAssertNil(store.emergency(for: "user-a"))
        XCTAssertNil(store.cid("bafy1"))
        XCTAssertEqual(store.records(for: "user-b")?.value.map(\.id), ["r2"])
    }

    func testEmergencyCardIsCachedAndCIDCanBeEvicted() {
        let store = MetadataStore(inMemory: true)
        store.saveEmergency(published: true, ownerUserId: "user-a")
        XCTAssertEqual(store.emergency(for: "user-a")?.value, true)
        store.saveCID("bafy-bad", data: Data("not-json".utf8))
        XCTAssertNotNil(store.cid("bafy-bad"))
        store.deleteCID("bafy-bad")
        XCTAssertNil(store.cid("bafy-bad"))
    }

    func testAudit400IsMissingWallet() {
        XCTAssertTrue(APIError.badRequest("No wallet linked").isMissingWallet)
        XCTAssertFalse(APIError.badRequest("Validation failed").isMissingWallet)
        XCTAssertFalse(APIError.unauthorized("nope").isMissingWallet)
    }

    func testRecordFilterSearchTypeAndDates() {
        let calendar = Calendar(identifier: .gregorian)
        let day: (Int) -> Date = { offset in
            calendar.date(from: DateComponents(year: 2026, month: 3, day: offset, hour: 12))!
        }
        let records = [
            sampleRecord(id: "a", title: "Lipid panel", type: .lab, createdAt: day(10), facility: "City Diagnostics"),
            sampleRecord(id: "b", title: "Metformin refill", type: .prescription, createdAt: day(18), facility: "Harbor"),
            sampleRecord(id: "c", title: "Chest X-ray", type: .imaging, createdAt: day(3), facility: "Riverside")
        ]
        XCTAssertEqual(
            RecordListFilter.apply(records: records, search: "lipid", type: nil, from: nil, to: nil, calendar: calendar).map(\.id),
            ["a"]
        )
        XCTAssertEqual(
            RecordListFilter.apply(records: records, search: "", type: .prescription, from: nil, to: nil, calendar: calendar).map(\.id),
            ["b"]
        )
        XCTAssertEqual(
            RecordListFilter.apply(records: records, search: "", type: nil, from: day(9), to: day(12), calendar: calendar).map(\.id),
            ["a"]
        )
    }

    func testDemoTrendsMatchWebMock() {
        XCTAssertEqual(DemoHealth.trends.count, 12)
        XCTAssertEqual(DemoHealth.trends.first?.systolic, 128)
        XCTAssertEqual(DemoHealth.trends.last?.glucose, 92)
    }

    func testPathMonitorDistinguishesUnknownFromOffline() {
        let offline = PathMonitor(live: false, isSatisfied: false)
        XCTAssertTrue(offline.hasResolved)
        XCTAssertTrue(offline.isOffline)

        let online = PathMonitor(live: false, isSatisfied: true)
        XCTAssertTrue(online.hasResolved)
        XCTAssertTrue(online.isSatisfied)
        XCTAssertFalse(online.isOffline)
    }

    func testCachePolicyMatchesDesign() {
        XCTAssertEqual(CachePolicy.records.maxAge, 15)
        XCTAssertEqual(CachePolicy.records.staleWhileRevalidate, 30)
        XCTAssertEqual(CachePolicy.permissions.maxAge, 15)
        XCTAssertEqual(CachePolicy.permissions.staleWhileRevalidate, 30)
        XCTAssertEqual(CachePolicy.insights.maxAge, 15)
        XCTAssertEqual(CachePolicy.insights.staleWhileRevalidate, 30)
        XCTAssertEqual(CachePolicy.audit.maxAge, 15)
        XCTAssertEqual(CachePolicy.audit.staleWhileRevalidate, 15)
        XCTAssertEqual(CachePolicy.emergency.maxAge, 15)
        XCTAssertEqual(CachePolicy.emergency.staleWhileRevalidate, 30)
        XCTAssertEqual(CachePolicy.workspace.maxAge, 10)
        XCTAssertEqual(CachePolicy.workspace.staleWhileRevalidate, 20)
        XCTAssertEqual(CachePolicy.cid.maxAge, 60)
    }

    private func sampleRecord(
        id: String,
        title: String = "Lab",
        type: RecordType = .lab,
        createdAt: Date = Date(timeIntervalSince1970: 1_700_000_000),
        facility: String = "City"
    ) -> MedicalRecordDTO {
        MedicalRecordDTO(
            id: id,
            title: title,
            type: type,
            facility: facility,
            provider: nil,
            summary: nil,
            mimeType: "text/plain",
            fileName: "\(id).txt",
            fileSize: 12,
            ipfsCid: "bafydev\(id)xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
            ipfsCidHash: "0xabc",
            onChainRecordId: "0xdef",
            patientWallet: "0x1111111111111111111111111111111111111111",
            status: .confirmed,
            txHash: nil,
            chainId: 80_002,
            createdAt: createdAt
        )
    }
}
