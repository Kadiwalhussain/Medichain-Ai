import XCTest
@testable import MediChainAI

final class EmergencyLinkParserTests: XCTestCase {
    private let token = FixtureIDs.ayeshaToken

    func testParsesOriginPathQueryAndBareToken() {
        let samples = [
            "https://demo.medichain.local/emergency/\(token)",
            "http://127.0.0.1:3000/emergency/\(token)",
            "https://medichain.ai/emergency/\(token)/",
            "https://medichain.ai/emergency/\(token)?ref=qr",
            "/emergency/\(token)",
            "emergency/\(token)",
            token
        ]
        for sample in samples {
            XCTAssertEqual(EmergencyLinkParser.token(from: sample), token, sample)
        }
    }

    func testRejectsShortOrGarbageInput() {
        XCTAssertNil(EmergencyLinkParser.token(from: ""))
        XCTAssertNil(EmergencyLinkParser.token(from: "short"))
        XCTAssertNil(EmergencyLinkParser.token(from: "https://medichain.ai/records/abc"))
        XCTAssertNil(EmergencyLinkParser.token(from: "https://medichain.ai/emergency/"))
        XCTAssertNil(EmergencyLinkParser.token(from: "not a token"))
    }

    func testHospitalAdminCannotOpenClaimSheet() {
        let decision = EmergencyLinkParser.decide(token: token, role: .hospitalAdmin, ownToken: nil)
        XCTAssertEqual(decision.action, .teaserOnly)
        XCTAssertFalse(decision.allowsClaim)
        XCTAssertEqual(decision.message, EmergencyCopy.hospitalNoClaim)
    }

    func testDoctorOpensClaimSheet() {
        let decision = EmergencyLinkParser.decide(token: token, role: .doctor, ownToken: nil)
        XCTAssertEqual(decision.action, .doctorClaim)
        XCTAssertTrue(decision.allowsClaim)
        XCTAssertNil(decision.message)
    }

    func testPatientOwnTokenIsPreviewOtherwiseTeaser() {
        let own = EmergencyLinkParser.decide(token: token, role: .patient, ownToken: token)
        XCTAssertEqual(own.action, .ownCardPreview)
        XCTAssertFalse(own.allowsClaim)

        let other = EmergencyLinkParser.decide(token: token, role: .patient, ownToken: "demo-emergency-token-bilal")
        XCTAssertEqual(other.action, .teaserOnly)
        XCTAssertEqual(other.message, EmergencyCopy.signInAsDoctor)
        XCTAssertFalse(other.allowsClaim)
    }

    func testSignedOutIsTeaserOnly() {
        let decision = EmergencyLinkParser.decide(token: token, role: nil, ownToken: nil)
        XCTAssertFalse(decision.allowsClaim)
        XCTAssertEqual(decision.message, EmergencyCopy.signInAsDoctor)
    }

    @MainActor
    func testScanViewModelRefusesHospitalClaim() async {
        let environment = AppEnvironment(
            config: .debugDefaults,
            session: SessionStore(persisting: InMemorySessionStore())
        )
        let model = DoctorScanViewModel()
        await model.applyRaw(token, role: .hospitalAdmin, ownToken: nil, using: environment)
        XCTAssertFalse(model.showsClaimControls)
        XCTAssertEqual(model.decision?.action, .teaserOnly)
        await model.claimAndReveal(using: environment)
        XCTAssertNil(model.reveal)
        XCTAssertEqual(model.error, EmergencyCopy.hospitalNoClaim)
    }

    @MainActor
    func testClaimRefusesMismatchedTeaserToken() async {
        let environment = AppEnvironment(
            config: .debugDefaults,
            session: SessionStore(persisting: InMemorySessionStore())
        )
        let model = DoctorScanViewModel()
        model.decision = EmergencyLinkParser.decide(token: token, role: .doctor, ownToken: nil)
        model.teaser = EmergencyTeaser(
            token: "demo-emergency-token-bilal",
            patientWallet: "0x1111111111111111111111111111111111111112",
            patientName: "Bilal",
            criticalPublished: true
        )
        await model.claimAndReveal(using: environment)
        XCTAssertNil(model.claim)
        XCTAssertNil(model.reveal)
        XCTAssertEqual(model.error, "Token lookup is out of date. Scan or paste again.")
    }

    @MainActor
    func testClaimUsesDecisionMessageForPatient() async {
        let environment = AppEnvironment(
            config: .debugDefaults,
            session: SessionStore(persisting: InMemorySessionStore())
        )
        let model = DoctorScanViewModel()
        await model.applyRaw(token, role: .patient, ownToken: "demo-emergency-token-bilal", using: environment)
        await model.claimAndReveal(using: environment)
        XCTAssertNil(model.reveal)
        XCTAssertEqual(model.error, EmergencyCopy.signInAsDoctor)
    }

    @MainActor
    func testInvalidPasteClearsSupersededLoadingFlag() async {
        let environment = AppEnvironment(
            config: .debugDefaults,
            session: SessionStore(persisting: InMemorySessionStore())
        )
        let model = DoctorScanViewModel()
        model.isLoadingTeaser = true
        await model.applyRaw("short", role: .doctor, ownToken: nil, using: environment)
        XCTAssertFalse(model.isLoadingTeaser)
        XCTAssertNil(model.teaser)
        XCTAssertNil(model.decision)
        XCTAssertEqual(model.error, "Enter a valid emergency token or /emergency/{token} URL.")
    }
}

final class EmergencyQRTests: XCTestCase {
    private var token: EmergencyTokenDTO {
        EmergencyTokenDTO(
            token: FixtureIDs.ayeshaToken,
            active: true,
            patientWallet: "0x1111111111111111111111111111111111111111"
        )
    }

    func testQRUsesPublicOriginAndTokenObject() {
        var config = AppConfig.debugDefaults
        config.backend = .next
        config.publicOrigin = URL(static: "http://127.0.0.1:3000")
        XCTAssertEqual(
            EmergencyQR.url(token: token, config: config).absoluteString,
            "http://127.0.0.1:3000/emergency/\(FixtureIDs.ayeshaToken)"
        )
        XCTAssertEqual(
            EmergencyQR.payload(token: token, config: config),
            "\(config.publicOrigin.absoluteString)/emergency/\(token.token)"
        )
    }

    func testFixtureQRUsesDemoOrigin() {
        var config = AppConfig.debugDefaults
        config.backend = .fixture
        XCTAssertEqual(
            EmergencyQR.url(token: token, config: config).absoluteString,
            "https://demo.medichain.local/emergency/\(FixtureIDs.ayeshaToken)"
        )
    }

    func testQRImageEncodesPayload() {
        XCTAssertNotNil(EmergencyQR.image(payload: "https://demo.medichain.local/emergency/\(FixtureIDs.ayeshaToken)"))
    }
}

final class ClaimDurationTests: XCTestCase {
    func testPickerValuesAndDefault() {
        XCTAssertEqual(ClaimDuration.allCases.map(\.rawValue), [60, 300, 3600, 86400, 604800])
        XCTAssertEqual(ClaimDuration.default, .oneHour)
        XCTAssertEqual(ClaimDuration.oneHour.rawValue, 3600)
        XCTAssertEqual(ClaimDuration.sevenDays.rawValue, 7 * 24 * 3600)
    }
}

final class CriticalInfoRequestTests: XCTestCase {
    func testPublishedIsAlwaysEncoded() throws {
        let draft = CriticalInfoRequest(
            bloodGroup: "B+",
            allergies: "Penicillin",
            chronicConditions: "Type 2 diabetes",
            currentMedications: "Metformin",
            emergencyContact: "Imran Khan",
            notes: nil,
            published: false
        )
        let draftJSON = try JSONSerialization.jsonObject(
            with: MediChainJSON.encoder().encode(draft)
        ) as? [String: Any]
        XCTAssertEqual(draftJSON?["published"] as? Bool, false)

        let live = CriticalInfoRequest(
            bloodGroup: "B+",
            allergies: "Penicillin",
            chronicConditions: "Type 2 diabetes",
            currentMedications: "Metformin",
            emergencyContact: nil,
            notes: nil,
            published: true
        )
        let liveJSON = try JSONSerialization.jsonObject(
            with: MediChainJSON.encoder().encode(live)
        ) as? [String: Any]
        XCTAssertEqual(liveJSON?["published"] as? Bool, true)
        XCTAssertNotNil(liveJSON?["published"])
        XCTAssertEqual(liveJSON?["emergencyContact"] as? String, "")
        XCTAssertEqual(liveJSON?["notes"] as? String, "")
        XCTAssertTrue(liveJSON?.keys.contains("emergencyContact") == true)
        XCTAssertTrue(liveJSON?.keys.contains("notes") == true)
    }
}
