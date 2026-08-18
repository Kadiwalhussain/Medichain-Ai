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
}
