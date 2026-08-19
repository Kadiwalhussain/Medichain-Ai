import XCTest
@testable import MediChainAI

@MainActor
final class WorkspaceTests: XCTestCase {
    func testHassanVaultBilalCBCAndActiveERViaViewModel() async throws {
        let environment = try await signedIn(email: "doctor@demo.medichain")
        let model = DoctorWorkspaceViewModel()
        await model.load(environment)

        XCTAssertNil(model.errorMessage)
        XCTAssertEqual(model.patients.count, 2)
        XCTAssertEqual(model.doctor?.specialty, "Internal Medicine · Cardiology consult")
        XCTAssertEqual(model.stats?.sharedPatients, 2)

        let ayesha = try XCTUnwrap(model.patient(id: FixtureIDs.ayesha))
        XCTAssertTrue(ayesha.hasActiveVault)
        XCTAssertTrue(ayesha.hasActiveEmergency)
        XCTAssertNotNil(ayesha.criticalInfo)
        XCTAssertEqual(ayesha.records.count, 7)
        XCTAssertTrue(ayesha.records.contains { $0.id == FixtureIDs.lipid })

        let bilal = try XCTUnwrap(model.patient(id: FixtureIDs.bilal))
        XCTAssertEqual(bilal.records.map(\.id), [FixtureIDs.bilalCBC])
        XCTAssertNil(bilal.criticalInfo)
        XCTAssertFalse(bilal.hasActiveEmergency)
    }

    func testFatimaRevokedHba1cStory() async throws {
        let environment = try await signedIn(email: "doctor2@demo.medichain")
        let model = DoctorWorkspaceViewModel()
        await model.load(environment)

        XCTAssertEqual(model.doctor?.specialty, "Endocrinology")

        let ayesha = try XCTUnwrap(model.patient(id: FixtureIDs.ayesha))
        XCTAssertFalse(ayesha.records.contains { $0.id == FixtureIDs.hba1c })
        XCTAssertTrue(ayesha.grants.contains { $0.recordId == FixtureIDs.hba1c && $0.active == false })

        let sara = try XCTUnwrap(model.patient(id: FixtureIDs.sara))
        XCTAssertTrue(sara.records.contains { $0.id == FixtureIDs.saraThyroid })
        XCTAssertFalse(sara.hasActiveEmergency)
    }

    func testClinicalBriefForSharedPatient() async throws {
        let environment = try await signedIn(email: "doctor@demo.medichain")
        let model = DoctorClinicalBriefViewModel()
        await model.generate(patientId: FixtureIDs.ayesha, environment: environment)

        let brief = try XCTUnwrap(model.brief)
        XCTAssertTrue(brief.headline.contains("Ayesha"))
        XCTAssertFalse(brief.priorities.isEmpty)
        XCTAssertFalse(brief.suggestedQuestions.isEmpty)
        XCTAssertFalse(model.response?.aiConfigured ?? true)
        XCTAssertTrue(Copy.aiDisclaimer.contains("does not replace professional medical advice"))
    }

    func testClinicalBriefRejectsUnknownPatient() async throws {
        let environment = try await signedIn(email: "doctor@demo.medichain")
        let model = DoctorClinicalBriefViewModel()
        await model.generate(patientId: "not-shared", environment: environment)
        XCTAssertNil(model.brief)
        XCTAssertNotNil(model.errorMessage)
    }

    func testGrantedRecordLoadsForHassanAndDeniesRevokedHba1c() async throws {
        let hassan = try await signedIn(email: "doctor@demo.medichain")
        let granted = DoctorGrantedRecordViewModel()
        await granted.load(recordId: FixtureIDs.lipid, environment: hassan)
        XCTAssertEqual(granted.record?.id, FixtureIDs.lipid)
        XCTAssertNil(granted.deniedMessage)

        let fatima = try await signedIn(email: "doctor2@demo.medichain")
        let revoked = DoctorGrantedRecordViewModel()
        await revoked.load(recordId: FixtureIDs.hba1c, environment: fatima)
        XCTAssertNil(revoked.record)
        XCTAssertNotNil(revoked.deniedMessage)
    }

    func testWorkspaceCachePaintsOffline() async throws {
        let environment = try await signedIn(email: "doctor@demo.medichain")
        let warm = DoctorWorkspaceViewModel()
        await warm.load(environment)
        XCTAssertEqual(warm.patients.count, 2)

        environment.path.isSatisfied = false
        let cold = DoctorWorkspaceViewModel()
        await cold.load(environment)
        XCTAssertEqual(cold.patients.count, 2)
        XCTAssertEqual(cold.patient(id: FixtureIDs.bilal)?.records.map(\.id), [FixtureIDs.bilalCBC])
        XCTAssertNil(cold.errorMessage)
    }

    func testEmergencyClaimDoesNotAddRecordsToWorkspace() async throws {
        let environment = try await signedIn(email: "doctor2@demo.medichain")
        _ = try await environment.api.claimEmergency(
            EmergencyClaimRequest(
                token: FixtureIDs.ayeshaToken,
                providerWallet: "0x2222222222222222222222222222222222222222",
                durationSeconds: 3600,
                txHash: nil,
                chainId: nil
            )
        )
        let model = DoctorWorkspaceViewModel()
        await model.load(environment)
        let ayesha = try XCTUnwrap(model.patient(id: FixtureIDs.ayesha))
        XCTAssertEqual(ayesha.emergencyClaim?.active, true)
        XCTAssertFalse(ayesha.records.contains { $0.id == FixtureIDs.lipid })
        XCTAssertFalse(ayesha.records.contains { $0.id == FixtureIDs.hba1c })
    }

    private func signedIn(email: String) async throws -> AppEnvironment {
        let environment = AppEnvironment(
            config: .debugDefaults,
            route: .roleShell(.doctor),
            session: SessionStore(persisting: InMemorySessionStore()),
            cache: MetadataStore(inMemory: true),
            path: PathMonitor(live: false, isSatisfied: true)
        )
        let tokenBox = environment.session.tokenBox
        environment.api = FixtureAPIClient(tokenProvider: { tokenBox.current() })
        let session = try await environment.api.login(email: email, password: AuthValidation.demoPassword)
        environment.session.persist(session)
        return environment
    }
}
