import XCTest
@testable import MediChainAI

final class AccessibilityTests: XCTestCase {
    func testDynamicTypeCapsAtXxxLarge() {
        XCTAssertEqual(MCAccessibility.maxDynamicType, .xxxLarge)
    }

    func testAppearancePreferenceMapsColorScheme() {
        XCTAssertEqual(AppearancePreference.allCases.map(\.rawValue), ["system", "light", "dark"])
        XCTAssertNil(AppearancePreference.system.colorScheme)
        XCTAssertEqual(AppearancePreference.light.colorScheme, .light)
        XCTAssertEqual(AppearancePreference.dark.colorScheme, .dark)
        XCTAssertEqual(AppearancePreference(rawValue: "colorScheme"), nil)
        XCTAssertEqual(AppearancePreference.system.title, "System")
    }

    func testAPIErrorCodesMatchDesign() {
        XCTAssertEqual(APIError.unauthorized(nil).userFacingCode, "MC-401")
        XCTAssertEqual(APIError.forbidden(nil).userFacingCode, "MC-403-ACCESS")
        XCTAssertEqual(APIError.notFound("MC-IPFS").userFacingCode, "MC-IPFS")
        XCTAssertEqual(APIError.transport("MC-IPFS · pin failed").userFacingCode, "MC-IPFS")
        XCTAssertNil(APIError.badRequest("Invalid body").userFacingCode)

        XCTAssertEqual(APIError.unauthorized("Please sign in again.").displayMessage, "MC-401 · Please sign in again.")
        XCTAssertEqual(APIError.forbidden("You do not have access.").displayMessage, "MC-403-ACCESS · You do not have access.")
        XCTAssertEqual(APIError.notFound("MC-IPFS").displayMessage, "MC-IPFS")
        XCTAssertEqual(
            APIError.unauthorized("MC-401 · Please sign in again.").displayMessage,
            "MC-401 · Please sign in again."
        )
        XCTAssertEqual(APIError.badRequest("Invalid body").displayMessage, "Invalid body")
        XCTAssertEqual(
            APIError.unauthorized("Please sign in again.").medichainDisplay,
            "MC-401 · Please sign in again."
        )
    }

    func testHospitalSourcesNeverDecryptOrClaim() throws {
        let hospitalDir = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("MediChainAI/Features/Hospital")
        XCTAssertTrue(FileManager.default.fileExists(atPath: hospitalDir.path), hospitalDir.path)

        guard let enumerator = FileManager.default.enumerator(
            at: hospitalDir,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else {
            return XCTFail("Could not enumerate \(hospitalDir.path)")
        }
        let files = enumerator.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        XCTAssertFalse(files.isEmpty)

        let forbidden = [
            ".decryptKey(",
            "decryptKey(recordId",
            "claimEmergency(",
            "revealEmergency(",
            "SecureViewer(",
            "RecordCrypto(",
            "QRScannerView(",
            "DoctorScanView("
        ]
        var offenders: [String] = []
        for file in files {
            let source = try String(contentsOf: file, encoding: .utf8)
            for token in forbidden where source.contains(token) {
                offenders.append("\(file.lastPathComponent): \(token)")
            }
        }
        XCTAssertEqual(offenders, [], "Hospital UI must not decrypt or claim emergency access")
    }

    func testDemoPasswordAndAccounts() {
        XCTAssertEqual(AuthValidation.demoPassword, "Demo1234")
        XCTAssertTrue(WelcomeCopy.demoHint.contains("no Node"))
        XCTAssertEqual(Role.patient.title, "Patient")
        XCTAssertEqual(Role.doctor.title, "Doctor")
        XCTAssertEqual(Role.hospitalAdmin.title, "Hospital admin")
    }

    @MainActor
    func testXcconfigKeysAreNamedInAppConfig() {
        let debug = AppConfig.debugDefaults
        XCTAssertEqual(debug.backend, .fixture)
        XCTAssertTrue(debug.allowLocalhost)
        XCTAssertEqual(debug.apiBaseURL.absoluteString, "http://127.0.0.1:3000")
        XCTAssertEqual(AppConfig.releaseDefaults.backend, .next)
        XCTAssertFalse(AppConfig.releaseDefaults.allowLocalhost)
        XCTAssertEqual(APIBackend.allCases.map(\.rawValue), ["fixture", "next", "mongo"])
    }
}
