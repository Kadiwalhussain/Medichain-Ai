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
        XCTAssertTrue(ayesha.records.isEmpty)
        XCTAssertNil(ayesha.criticalInfo)
        XCTAssertFalse(ayesha.hasActiveEmergency)
        XCTAssertTrue(ayesha.grants.contains { $0.recordId == FixtureIDs.hba1c && $0.active == false })

        let sara = try XCTUnwrap(model.patient(id: FixtureIDs.sara))
        XCTAssertEqual(sara.records.map(\.id), [FixtureIDs.saraThyroid])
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

    func testVisitPrepDisclaimerIsNonDismissibleComposition() {
        // Visit prep's first stack child is `Self.disclaimer` (`DoctorClinicalBriefView` body).
        let disclaimer = DoctorClinicalBriefView.disclaimer
        XCTAssertFalse(disclaimer.compact)
        XCTAssertEqual(
            Mirror(reflecting: disclaimer).children.compactMap(\.label),
            ["compact"],
            "MCAiDisclaimer must not grow a dismiss action"
        )
        XCTAssertEqual(
            Copy.aiDisclaimer,
            "This is an AI-generated summary for educational purposes only and does not replace professional medical advice."
        )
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
        XCTAssertEqual(DoctorWorkspaceViewModel.cacheKey("seed_user_hassan"), "doctor:seed_user_hassan")
    }

    func testOfflineWithoutCacheShowsBannerNotEmptyRoster() async throws {
        let environment = try await signedIn(email: "doctor@demo.medichain")
        environment.path.isSatisfied = false
        let model = DoctorWorkspaceViewModel()
        await model.load(environment)
        XCTAssertNil(model.workspace)
        XCTAssertTrue(model.patients.isEmpty)
        XCTAssertEqual(model.errorMessage, DoctorWorkspaceViewModel.offlineUnavailableMessage)
    }

    func testEmergencyClaimDoesNotAddRecordsToWorkspace() async throws {
        let environment = try await signedIn(email: "doctor2@demo.medichain")
        let model = DoctorWorkspaceViewModel()
        await model.load(environment)
        let before = try XCTUnwrap(model.patient(id: FixtureIDs.ayesha))
        XCTAssertTrue(before.records.isEmpty)
        XCTAssertNil(before.criticalInfo)
        XCTAssertNotEqual(before.emergencyClaim?.active, true)

        _ = try await environment.api.claimEmergency(
            EmergencyClaimRequest(
                token: FixtureIDs.ayeshaToken,
                providerWallet: "0x2222222222222222222222222222222222222222",
                durationSeconds: 3600,
                txHash: nil,
                chainId: nil
            )
        )
        await model.load(environment)
        let ayesha = try XCTUnwrap(model.patient(id: FixtureIDs.ayesha))
        XCTAssertEqual(ayesha.emergencyClaim?.active, true)
        XCTAssertNotNil(ayesha.criticalInfo)
        XCTAssertTrue(ayesha.records.isEmpty)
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
