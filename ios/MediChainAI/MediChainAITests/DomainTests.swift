import XCTest
@testable import MediChainAI

final class DomainTests: XCTestCase {
    func testRoleCasesMatchWeb() {
        XCTAssertEqual(Role.allCases.map(\.rawValue), ["PATIENT", "DOCTOR", "HOSPITAL_ADMIN"])
        XCTAssertEqual(try JSONDecoder().decode(Role.self, from: Data("\"PATIENT\"".utf8)), .patient)
        XCTAssertEqual(Role.patient.title, "Patient")
        XCTAssertEqual(Role.doctor.title, "Doctor")
        XCTAssertEqual(Role.hospitalAdmin.title, "Hospital admin")
    }

    func testRecordTypeCasesMatchPatientTS() {
        XCTAssertEqual(
            RecordType.allCases.map(\.rawValue),
            ["prescription", "lab", "imaging", "discharge", "other"]
        )
    }

    func testRecordStatusIncludesWebAndWireValues() {
        let raw = Set(RecordStatus.allCases.map(\.rawValue))
        XCTAssertEqual(raw, ["ready", "pending", "processing", "pending_chain", "confirmed", "failed"])
    }

    func testUploadStepsMatchWebCapsule() {
        XCTAssertEqual(
            UploadStep.allCases.map(\.rawValue),
            ["idle", "encrypting", "uploading", "saving", "confirming", "done", "error"]
        )
    }

    func testMedicalRecordMatchesPatientShape() {
        let record = MedicalRecord(
            id: "seed_rec_ayesha_lipid",
            title: "Lipid panel — Mar 2026",
            type: .lab,
            date: Date(timeIntervalSince1970: 1_723_636_800),
            facility: "City Diagnostics",
            provider: "Lab Corp Network",
            summary: "LDL and triglycerides elevated vs target; HDL adequate.",
            status: .confirmed,
            fileName: "lipid-panel-2026-03-10.txt",
            fileSize: 412,
            mimeType: "text/plain",
            ipfsCid: "bafydev",
            ipfsCidHash: "0xabc",
            onChainRecordId: "0xdef",
            patientWallet: "0x1111111111111111111111111111111111111111",
            txHash: "0x1111",
            chainId: 80002,
            gatewayUrl: nil
        )
        XCTAssertEqual(record.type, .lab)
        XCTAssertEqual(record.status, .confirmed)
        XCTAssertEqual(record.chainId, 80002)
    }

    func testActivityAndHealthAndSummary() {
        let activity = ActivityItem(
            id: "a1",
            title: "Granted access",
            description: "Vault-wide",
            type: .permission,
            timestamp: .now
        )
        let reading = HealthReading(date: .now, systolic: 122, diastolic: 78, glucose: 98)
        let summary = PatientSummary(
            totalRecords: 7,
            activePermissions: 1,
            lastAiInsight: "Your recent lipid panel shows…",
            emergencyCardActive: true
        )
        XCTAssertEqual(activity.type, .permission)
        XCTAssertEqual(reading.systolic, 122)
        XCTAssertTrue(summary.emergencyCardActive)
    }

    func testAiTypesMatchAiTS() {
        let flagged = FlaggedValue(
            name: "LDL",
            value: "142 mg/dL",
            referenceRange: "< 100",
            severity: .high,
            explanation: "Often discussed with a clinician; not a diagnosis."
        )
        let detail = AiInsightDetail(
            id: "seed_insight_ayesha_lipid",
            recordId: "seed_rec_ayesha_lipid",
            recordTitle: "Lipid panel — Mar 2026",
            recordType: "lab",
            summary: "Your recent lipid panel shows…",
            flaggedCount: 1,
            model: "mistral-small-latest",
            createdAt: .now,
            flaggedValues: [flagged],
            questionsForDoctor: ["Should we repeat lipids in 12 weeks?"],
            sourceExcerpt: "CITY DIAGNOSTICS"
        )
        XCTAssertEqual(detail.listItem.flaggedCount, 1)
        XCTAssertEqual(FlaggedSeverity.allCases.map(\.rawValue), ["low", "moderate", "high", "info"])
        XCTAssertTrue(Copy.aiDisclaimer.contains("does not replace professional medical advice"))
    }

    func testLandingStatsAreVerbatim() {
        XCTAssertEqual(WelcomeCopy.stats.map(\.label), [
            "Patient-owned records",
            "Roles supported",
            "Access is logged",
            "Guesswork required"
        ])
        XCTAssertEqual(WelcomeCopy.stats.map(\.value), ["100%", "3", "100%", "0"])
        XCTAssertEqual(WelcomeCopy.stats.map(\.sublabel), [
            "You decide who gets access",
            "Patients · Doctors · Hospitals",
            "See activity anytime",
            "Plain language + clear controls"
        ])
        XCTAssertTrue(Copy.prototypeHonesty.contains("encrypted on your iPhone"))
        XCTAssertFalse(Copy.prototypeHonesty.localizedCaseInsensitiveContains("only you have the key"))
        XCTAssertEqual(AuthValidation.demoPassword, "Demo1234")
    }

    func testAuditFilterUsesTimestampQueryFields() {
        XCTAssertEqual(AuditEventType.allCases.map(\.rawValue), [
            "all", "upload", "grant", "revoke", "emergency", "view", "critical_update"
        ])
        let day = Date(timeIntervalSince1970: 1_776_297_600)
        let filter = AuditFilter.make(
            eventType: .grant,
            provider: " 0x2222 ",
            from: day,
            to: day,
            q: " HbA1c "
        )
        XCTAssertEqual(filter.eventType, "grant")
        XCTAssertEqual(filter.provider, "0x2222")
        XCTAssertEqual(filter.from, MCFormat.yyyyMMdd(day))
        XCTAssertEqual(filter.to, MCFormat.yyyyMMdd(day))
        XCTAssertEqual(filter.q, "hba1c")
        XCTAssertFalse(filter.isUnfiltered)
        XCTAssertTrue(AuditFilter().isUnfiltered)
        XCTAssertEqual(GrantScope.vault.title, "Vault")
        XCTAssertEqual(PermissionScopeID.allRecords, "ALL_RECORDS")
    }

    func testAuditFromToUsesLocalCalendarDay() {
        var plusFive = Calendar(identifier: .gregorian)
        plusFive.timeZone = TimeZone(secondsFromGMT: 5 * 3600)!
        let localMidnight = plusFive.date(from: DateComponents(year: 2026, month: 8, day: 18))!
        XCTAssertEqual(MCFormat.yyyyMMdd(localMidnight, calendar: plusFive), "2026-08-18")
        let filter = AuditFilter.make(from: localMidnight, to: localMidnight, calendar: plusFive)
        XCTAssertEqual(filter.from, "2026-08-18")
        XCTAssertEqual(filter.to, "2026-08-18")

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        XCTAssertEqual(MCFormat.yyyyMMdd(localMidnight, calendar: utc), "2026-08-17")
    }

    func testRevokeRecordIdDoesNotWidenScopedGrant() {
        let now = Date()
        let vault = PermissionGrantDTO(
            id: "g1",
            providerWallet: "0x2222222222222222222222222222222222222221",
            providerName: "Hassan",
            providerEmail: nil,
            recordId: PermissionScopeID.allRecords,
            recordTitle: "All records (vault-wide)",
            scope: .vault,
            active: true,
            meta: nil,
            txHash: nil,
            createdAt: now
        )
        XCTAssertEqual(vault.revokeRecordId, PermissionScopeID.allRecords)

        let scoped = PermissionGrantDTO(
            id: "g2",
            providerWallet: "0x2222222222222222222222222222222222222222",
            providerName: "Fatima",
            providerEmail: nil,
            recordId: FixtureIDs.hba1c,
            recordTitle: "HbA1c",
            scope: .record,
            active: true,
            meta: nil,
            txHash: nil,
            createdAt: now
        )
        XCTAssertEqual(scoped.revokeRecordId, FixtureIDs.hba1c)

        let missing = PermissionGrantDTO(
            id: "g3",
            providerWallet: "0x2222222222222222222222222222222222222222",
            providerName: "Fatima",
            providerEmail: nil,
            recordId: nil,
            recordTitle: nil,
            scope: .record,
            active: true,
            meta: nil,
            txHash: nil,
            createdAt: now
        )
        XCTAssertNil(missing.revokeRecordId)
    }
}
