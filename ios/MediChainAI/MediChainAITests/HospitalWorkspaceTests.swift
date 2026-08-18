import XCTest
@testable import MediChainAI

final class HospitalWorkspaceTests: XCTestCase {
    func testUnpublishedPHIIsBlankedEvenIfPayloadLeaks() {
        let leaked = HospitalPatient(
            id: "p-hidden",
            name: "Hidden Patient",
            email: "hidden@demo.medichain",
            bloodGroup: "AB-",
            conditions: "Should never paint",
            walletAddress: "0x1111111111111111111111111111111111111119",
            records: 2,
            insights: 1,
            emergencyPublished: false,
            createdAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
        XCTAssertEqual(HospitalPublishedPHI.bloodGroup(for: leaked), "—")
        XCTAssertEqual(HospitalPublishedPHI.conditions(for: leaked), "—")
    }

    func testPublishedPHIRendersServerValues() {
        let published = HospitalPatient(
            id: "p-ayesha",
            name: "Ayesha Khan",
            email: "patient@demo.medichain",
            bloodGroup: "B+",
            conditions: "Type 2 diabetes, Mild hypertension",
            walletAddress: "0x1111111111111111111111111111111111111111",
            records: 7,
            insights: 3,
            emergencyPublished: true,
            createdAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
        XCTAssertEqual(HospitalPublishedPHI.bloodGroup(for: published), "B+")
        XCTAssertEqual(HospitalPublishedPHI.conditions(for: published), "Type 2 diabetes, Mild hypertension")
    }

    func testPublishedEmptyFieldsStayEmDash() {
        let published = HospitalPatient(
            id: "p-empty",
            name: "Empty Card",
            email: "empty@demo.medichain",
            bloodGroup: "  ",
            conditions: "",
            walletAddress: nil,
            records: 0,
            insights: 0,
            emergencyPublished: true,
            createdAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
        XCTAssertEqual(HospitalPublishedPHI.bloodGroup(for: published), "—")
        XCTAssertEqual(HospitalPublishedPHI.conditions(for: published), "—")
    }

    func testHospitalFeaturesReadPHIOnlyThroughHelper() throws {
        let hospitalDir = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("MediChainAI/Features/Hospital")
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: hospitalDir.path),
            "Missing Hospital sources at \(hospitalDir.path)"
        )

        let files = try FileManager.default.contentsOfDirectory(
            at: hospitalDir,
            includingPropertiesForKeys: nil
        ).filter { $0.pathExtension == "swift" }
        XCTAssertFalse(files.isEmpty)

        let rawPHI = try NSRegularExpression(
            pattern: #"(?<!HospitalPublishedPHI)\.(bloodGroup|conditions)\b"#
        )
        var offenders: [String] = []
        for file in files {
            var source = try String(contentsOf: file, encoding: .utf8)
            if file.lastPathComponent == "HospitalWorkspaceModel.swift" {
                source = Self.strippingHospitalPublishedPHI(from: source)
            }
            let range = NSRange(source.startIndex..., in: source)
            if rawPHI.firstMatch(in: source, range: range) != nil {
                offenders.append(file.lastPathComponent)
            }
        }
        XCTAssertEqual(
            offenders.sorted(),
            [],
            "Features/Hospital must read bloodGroup/conditions only inside HospitalPublishedPHI"
        )
    }

    func testPolicyBadgeToneMapsStatus() {
        XCTAssertEqual(HospitalPolicyChrome.badgeTone(for: "enforced"), .success)
        XCTAssertEqual(HospitalPolicyChrome.badgeTone(for: "Enforced"), .success)
        XCTAssertEqual(HospitalPolicyChrome.badgeTone(for: "review"), .warning)
        XCTAssertEqual(HospitalPolicyChrome.badgeTone(for: "draft"), .neutral)
    }

    private static func strippingHospitalPublishedPHI(from source: String) -> String {
        guard let start = source.range(of: "enum HospitalPublishedPHI") else { return source }
        var depth = 0
        var seenBrace = false
        var index = start.lowerBound
        var end: String.Index?
        while index < source.endIndex {
            let character = source[index]
            if character == "{" {
                depth += 1
                seenBrace = true
            } else if character == "}" {
                depth -= 1
                if seenBrace && depth == 0 {
                    end = source.index(after: index)
                    break
                }
            }
            index = source.index(after: index)
        }
        guard let end else { return source }
        return String(source[..<start.lowerBound]) + String(source[end...])
    }
}
