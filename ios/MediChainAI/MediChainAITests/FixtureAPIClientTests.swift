import XCTest
@testable import MediChainAI

final class FixtureAPIClientTests: XCTestCase {
    private let password = AuthValidation.demoPassword

    func testKeccak256MatchesEthereum() {
        XCTAssertEqual(
            Keccak256.hex(""),
            "0xc5d2460186f7233c927e7db2dcc703c0e500b653ca82273b7bfad8045d85a470"
        )
        XCTAssertEqual(
            Keccak256.hex("abc"),
            "0x4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45"
        )
    }

    func testSevenDemoAccountsLogin() async throws {
        let emails = [
            "patient@demo.medichain",
            "patient2@demo.medichain",
            "client@demo.medichain",
            "doctor@demo.medichain",
            "doctor2@demo.medichain",
            "hospital@demo.medichain",
            "hospital2@demo.medichain"
        ]
        for email in emails {
            let (client, _) = try await signedIn(email: email)
            let me = try await client.me()
            XCTAssertEqual(me.user.email, email)
            XCTAssertNotNil(me.user.walletAddress)
        }
    }

    func testWrongPasswordIsUnauthorized() async {
        let client = FixtureAPIClient()
        do {
            _ = try await client.login(email: "patient@demo.medichain", password: "nope")
            XCTFail("Expected unauthorized")
        } catch let error as APIError {
            XCTAssertTrue(error.isUnauthorized)
        } catch {
            XCTFail("Unexpected \(error)")
        }
    }

    func testAyeshaVaultAndLipidKeyFromKeysJSON() async throws {
        let (client, _) = try await signedIn(email: "patient@demo.medichain")
        let records = try await client.listRecords()
        XCTAssertEqual(records.count, 7)
        XCTAssertTrue(records.contains { $0.id == FixtureIDs.lipid })

        let key = try await client.decryptKey(recordId: FixtureIDs.lipid)
        XCTAssertEqual(key.access, .owner)
        XCTAssertEqual(key.aesKeyRawBase64, bundledKey(FixtureIDs.lipid))
        XCTAssertNotEqual(key.aesKeyRawBase64, ProcessInfo.processInfo.environment["RECORD_KEK"] ?? "RECORD_KEK")
    }

    func testGrantThenRevoke() async throws {
        let (client, box) = try await signedIn(email: "patient@demo.medichain")
        let fatimaWallet = "0x2222222222222222222222222222222222222222"

        _ = try await client.updatePermission(
            PermissionActionRequest(
                action: "grant",
                providerWallet: fatimaWallet,
                recordId: FixtureIDs.lipid,
                meta: "test grant lipid"
            )
        )

        try await switchUser(client, box, email: "doctor2@demo.medichain")
        let granted = try await client.decryptKey(recordId: FixtureIDs.lipid)
        XCTAssertEqual(granted.access, .offline_grant)

        try await switchUser(client, box, email: "patient@demo.medichain")
        _ = try await client.updatePermission(
            PermissionActionRequest(
                action: "revoke",
                providerWallet: fatimaWallet,
                recordId: FixtureIDs.lipid,
                meta: "test revoke lipid"
            )
        )

        try await switchUser(client, box, email: "doctor2@demo.medichain")
        do {
            _ = try await client.decryptKey(recordId: FixtureIDs.lipid)
            XCTFail("Revoked grant should deny decrypt")
        } catch let error as APIError {
            guard case .forbidden = error else {
                return XCTFail("Expected forbidden, got \(error)")
            }
        }
    }

    func testOnChainRecordIdGrantMatches() async throws {
        let (client, box) = try await signedIn(email: "patient@demo.medichain")
        let detail = try await client.getRecord(id: FixtureIDs.lipid)
        XCTAssertTrue(detail.record.onChainRecordId.hasPrefix("0x"))
        XCTAssertEqual(detail.record.onChainRecordId.count, 66)
        XCTAssertEqual(
            detail.record.onChainRecordId,
            FixtureDigest.onChainRecordId(FixtureIDs.lipid, wallet: "0x1111111111111111111111111111111111111111")
        )

        _ = try await client.updatePermission(
            PermissionActionRequest(
                action: "grant",
                providerWallet: "0x2222222222222222222222222222222222222222",
                recordId: detail.record.onChainRecordId,
                meta: "grant by on-chain id"
            )
        )

        try await switchUser(client, box, email: "doctor2@demo.medichain")
        let key = try await client.decryptKey(recordId: FixtureIDs.lipid)
        XCTAssertEqual(key.access, .offline_grant)
    }

    func testEmergencyClaimNeverUnlocksFiles() async throws {
        let box = TokenBox()
        let client = FixtureAPIClient(tokenProvider: { box.current() })
        _ = try await client.register(
            RegisterRequest(
                name: "Dr ER Only",
                email: "er-only@demo.medichain",
                password: password,
                confirmPassword: password,
                role: .doctor
            )
        )
        let session = try await client.login(email: "er-only@demo.medichain", password: password)
        box.set(session.token)
        let linked = try await client.linkWallet(address: "0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")
        if let token = linked.token { box.set(token) }

        _ = try await client.claimEmergency(
            EmergencyClaimRequest(
                token: FixtureIDs.ayeshaToken,
                providerWallet: "0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
                durationSeconds: 3600,
                txHash: nil,
                chainId: nil
            )
        )

        let workspace = try await client.doctorWorkspace()
        let ayesha = workspace.patients.first { $0.id == FixtureIDs.ayesha }
        XCTAssertEqual(ayesha?.emergencyClaim?.active, true)
        XCTAssertTrue(ayesha?.records.isEmpty ?? true, "ER must not add visibleRecords")

        do {
            _ = try await client.decryptKey(recordId: FixtureIDs.lipid)
            XCTFail("Emergency must not unlock files")
        } catch let error as APIError {
            guard case .forbidden = error else {
                return XCTFail("Expected forbidden, got \(error)")
            }
        }
    }

    func testFatimaHba1cGrantViewRevokeLifecycle() async throws {
        let (client, box) = try await signedIn(email: "patient@demo.medichain")
        let fatimaWallet = "0x2222222222222222222222222222222222222222"

        let permissions = try await client.listPermissions()
        XCTAssertFalse(permissions.contractsConfigured)
        XCTAssertTrue(permissions.doctors.contains { $0.id == FixtureIDs.fatima })
        XCTAssertTrue(permissions.records.contains { $0.id == FixtureIDs.hba1c })
        let hba1cGrant = try XCTUnwrap(
            permissions.grants.first {
                $0.recordId == FixtureIDs.hba1c && $0.providerWallet == fatimaWallet
            }
        )
        XCTAssertFalse(hba1cGrant.active, "Seed revoke must dim the Fatima HbA1c grant")
        XCTAssertEqual(hba1cGrant.scope, .record)
        let vault = try XCTUnwrap(permissions.grants.first { $0.recordId == PermissionScopeID.allRecords })
        XCTAssertTrue(vault.active)
        XCTAssertEqual(vault.scope, .vault)

        let filtered = try await client.audit(
            AuditFilter(eventType: nil, provider: fatimaWallet, from: nil, to: nil, q: FixtureIDs.hba1c)
        )
        let lifecycle = filtered
            .filter { ["grant", "view", "revoke"].contains($0.eventType) && $0.recordId == FixtureIDs.hba1c }
            .sorted { $0.timestamp < $1.timestamp }
        XCTAssertEqual(lifecycle.map(\.eventType), ["grant", "view", "revoke"])
        XCTAssertTrue(lifecycle[0].timestamp < lifecycle[1].timestamp)
        XCTAssertTrue(lifecycle[1].timestamp < lifecycle[2].timestamp)
        XCTAssertEqual(lifecycle.map(\.provider), [fatimaWallet, fatimaWallet, fatimaWallet])

        let grantsOnly = try await client.audit(AuditFilter(eventType: "grant"))
        XCTAssertFalse(grantsOnly.isEmpty)
        XCTAssertTrue(grantsOnly.allSatisfy { $0.eventType == "grant" })

        let day = MCFormat.yyyyMMdd(lifecycle[0].timestamp)
        let onGrantDay = try await client.audit(AuditFilter(from: day, to: day))
        XCTAssertTrue(onGrantDay.contains { $0.id == lifecycle[0].id })

        try await switchUser(client, box, email: "doctor2@demo.medichain")
        do {
            _ = try await client.decryptKey(recordId: FixtureIDs.hba1c)
            XCTFail("Fatima HbA1c grant is revoked")
        } catch let error as APIError {
            guard case .forbidden = error else {
                return XCTFail("Expected forbidden, got \(error)")
            }
        }
    }

    func testFatimaHba1cRevokedAndSaraThyroidGranted() async throws {
        let (fatima, _) = try await signedIn(email: "doctor2@demo.medichain")
        do {
            _ = try await fatima.decryptKey(recordId: FixtureIDs.hba1c)
            XCTFail("Fatima HbA1c grant is revoked")
        } catch let error as APIError {
            guard case .forbidden = error else {
                return XCTFail("Expected forbidden, got \(error)")
            }
        }

        let thyroid = try await fatima.decryptKey(recordId: FixtureIDs.saraThyroid)
        XCTAssertEqual(thyroid.access, .offline_grant)
    }

    func testHassanVaultBilalCBCAndActiveER() async throws {
        let (hassan, _) = try await signedIn(email: "doctor@demo.medichain")
        let workspace = try await hassan.doctorWorkspace()
        XCTAssertEqual(workspace.patients.count, 2)

        let ayesha = try XCTUnwrap(workspace.patients.first { $0.id == FixtureIDs.ayesha })
        XCTAssertEqual(ayesha.records.count, 7)
        XCTAssertEqual(ayesha.emergencyClaim?.active, true)
        XCTAssertNotNil(ayesha.criticalInfo)

        let bilal = try XCTUnwrap(workspace.patients.first { $0.id == FixtureIDs.bilal })
        XCTAssertEqual(bilal.records.map(\.id), [FixtureIDs.bilalCBC])
        XCTAssertNil(bilal.criticalInfo)

        let lipid = try await hassan.decryptKey(recordId: FixtureIDs.lipid)
        XCTAssertEqual(lipid.access, .offline_grant)
        let cbc = try await hassan.decryptKey(recordId: FixtureIDs.bilalCBC)
        XCTAssertEqual(cbc.access, .offline_grant)
    }

    func testHospitalCannotDecrypt() async throws {
        let (hospital, _) = try await signedIn(email: "hospital@demo.medichain")
        do {
            _ = try await hospital.decryptKey(recordId: FixtureIDs.lipid)
            XCTFail("Hospital must not decrypt")
        } catch let error as APIError {
            guard case .forbidden = error else {
                return XCTFail("Expected forbidden, got \(error)")
            }
        }

        let city = try await hospital.hospitalWorkspace()
        XCTAssertEqual(city.facility.code, "CGH-01")

        let (riverside, _) = try await signedIn(email: "hospital2@demo.medichain")
        let clinic = try await riverside.hospitalWorkspace()
        XCTAssertEqual(clinic.facility.code, "RIV-01")
    }

    func testUploadThenGrantOnChainIdDecrypts() async throws {
        let (client, box) = try await signedIn(email: "patient@demo.medichain")
        let envelope = try XCTUnwrap(
            #"{"v":1,"alg":"AES-GCM","iv":"AAAAAAAAAAAA","ciphertext":"AAAA","mimeType":"text/plain","fileName":"note.txt"}"#
                .data(using: .utf8)
        )
        let uploaded = try await client.uploadEncryptedEnvelope(envelope, fileName: "note.txt.enc.json")
        let created = try await client.createRecord(
            CreateRecordRequest(
                title: "In-session note",
                type: .other,
                facility: "Patient upload",
                provider: nil,
                summary: nil,
                mimeType: "text/plain",
                fileName: "note.txt",
                fileSize: 12,
                ipfsCid: uploaded.cid,
                aesKeyRawBase64: "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=",
                iv: "AAAAAAAAAAAA",
                patientWallet: "0x1111111111111111111111111111111111111111"
            )
        )
        XCTAssertTrue(created.id.hasPrefix("rec_"))
        XCTAssertEqual(
            created.onChainRecordId,
            FixtureDigest.onChainRecordId(created.id, wallet: "0x1111111111111111111111111111111111111111")
        )

        _ = try await client.updatePermission(
            PermissionActionRequest(
                action: "grant",
                providerWallet: "0x2222222222222222222222222222222222222221",
                recordId: created.onChainRecordId,
                meta: nil
            )
        )

        try await switchUser(client, box, email: "doctor@demo.medichain")
        let key = try await client.decryptKey(recordId: created.id)
        XCTAssertEqual(key.access, .offline_grant)
        XCTAssertEqual(key.aesKeyRawBase64, "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=")
    }

    func testLinkWalletRejectsTakenDemoAddress() async throws {
        let box = TokenBox()
        let client = FixtureAPIClient(tokenProvider: { box.current() })
        _ = try await client.register(
            RegisterRequest(
                name: "Dr Copycat",
                email: "copycat@demo.medichain",
                password: password,
                confirmPassword: password,
                role: .doctor
            )
        )
        try await switchUser(client, box, email: "copycat@demo.medichain")
        do {
            _ = try await client.linkWallet(address: "0x2222222222222222222222222222222222222221")
            XCTFail("Hassan's wallet must stay unique")
        } catch let error as APIError {
            guard case .conflict = error else {
                return XCTFail("Expected conflict, got \(error)")
            }
        }
    }

    func testCannotGrantToOwnWallet() async throws {
        let (client, _) = try await signedIn(email: "patient@demo.medichain")
        do {
            _ = try await client.updatePermission(
                PermissionActionRequest(
                    action: "grant",
                    providerWallet: "0x1111111111111111111111111111111111111111",
                    recordId: PermissionScopeID.allRecords,
                    meta: nil
                )
            )
            XCTFail("Cannot grant to self")
        } catch let error as APIError {
            guard case .badRequest = error else {
                return XCTFail("Expected badRequest, got \(error)")
            }
        }
    }

    func testAyeshaInsightsAreOwnerScoped() async throws {
        let (patient, _) = try await signedIn(email: "patient@demo.medichain")
        let insights = try await patient.listInsights()
        XCTAssertEqual(insights.count, 3)
        XCTAssertTrue(insights.contains { $0.id == FixtureIDs.ayeshaLipidInsight })

        let lipid = try await patient.getInsight(id: FixtureIDs.ayeshaLipidInsight)
        XCTAssertFalse(lipid.flaggedValues.isEmpty)
        XCTAssertFalse(lipid.questionsForDoctor.isEmpty)
        XCTAssertEqual(lipid.recordTitle, "Lipid panel — Mar 2026")

        let (doctor, _) = try await signedIn(email: "doctor@demo.medichain")
        do {
            _ = try await doctor.getInsight(id: FixtureIDs.ayeshaLipidInsight)
            XCTFail("Doctor must not read a patient-owned insight")
        } catch let error as APIError {
            guard case .notFound = error else {
                return XCTFail("Expected notFound, got \(error)")
            }
        }
    }

    func testChatRequiresOwnerAndMinimumQuestion() async throws {
        let (patient, _) = try await signedIn(email: "patient@demo.medichain")
        do {
            _ = try await collect(patient.streamChat(insightId: FixtureIDs.ayeshaLipidInsight, question: "hi"))
            XCTFail("question < 3 must fail")
        } catch let error as APIError {
            guard case .badRequest = error else {
                return XCTFail("Expected badRequest, got \(error)")
            }
        }

        let events = try await collect(
            patient.streamChat(insightId: FixtureIDs.ayeshaLipidInsight, question: "What does high LDL mean?")
        )
        XCTAssertTrue(events.contains { if case .text = $0 { return true }; return false })
        XCTAssertEqual(events.last, .done)
        XCTAssertFalse(events.contains { if case .error = $0 { return true }; return false })

        let (doctor, _) = try await signedIn(email: "doctor@demo.medichain")
        do {
            _ = try await collect(
                doctor.streamChat(insightId: FixtureIDs.ayeshaLipidInsight, question: "What does high LDL mean?")
            )
            XCTFail("Doctor must not chat on a patient insight")
        } catch let error as APIError {
            guard case .notFound = error else {
                return XCTFail("Expected notFound, got \(error)")
            }
        }
    }

    func testAnalyzePersistsTextInsight() async throws {
        let (patient, _) = try await signedIn(email: "patient@demo.medichain")
        guard case .success(let body) = AnalyzeInput.request(
            .text(AnalyzeInput.sampleLabReport),
            title: AnalyzeInput.sampleLabTitle,
            recordType: "lab",
            recordId: nil
        ) else {
            return XCTFail("sample lab request should succeed")
        }
        XCTAssertEqual(body.persist, true)
        let response = try await patient.analyzeReport(body)
        XCTAssertNotNil(response.insightId)
        XCTAssertFalse(response.analysis.questionsForDoctor.isEmpty)
        let list = try await patient.listInsights()
        XCTAssertEqual(list.count, 4)
    }

    func testEmptyRecordIdIsValidationError() async throws {
        let (client, _) = try await signedIn(email: "patient@demo.medichain")
        do {
            _ = try await client.updatePermission(
                PermissionActionRequest(
                    action: "grant",
                    providerWallet: "0x2222222222222222222222222222222222222221",
                    recordId: "",
                    meta: nil
                )
            )
            XCTFail("Empty recordId must not become ALL_RECORDS")
        } catch let error as APIError {
            guard case .badRequest = error else {
                return XCTFail("Expected badRequest, got \(error)")
            }
        }
    }

    func testRegrantAfterRevokeShowsInWorkspace() async throws {
        let (client, box) = try await signedIn(email: "patient@demo.medichain")
        _ = try await client.updatePermission(
            PermissionActionRequest(
                action: "grant",
                providerWallet: "0x2222222222222222222222222222222222222222",
                recordId: FixtureIDs.hba1c,
                meta: "re-grant after seed revoke"
            )
        )
        try await switchUser(client, box, email: "doctor2@demo.medichain")
        let key = try await client.decryptKey(recordId: FixtureIDs.hba1c)
        XCTAssertEqual(key.access, .offline_grant)
        let workspace = try await client.doctorWorkspace()
        let ayesha = try XCTUnwrap(workspace.patients.first { $0.id == FixtureIDs.ayesha })
        XCTAssertTrue(ayesha.records.contains { $0.id == FixtureIDs.hba1c })
        XCTAssertTrue(ayesha.grants.contains { $0.recordId == FixtureIDs.hba1c && $0.active })
    }

    func testEmergencyClaimExpiresWithClock() async throws {
        let box = TokenBox()
        let clock = TestClock()
        let client = FixtureAPIClient(tokenProvider: { box.current() }, clock: { clock.now })
        try await switchUser(client, box, email: "doctor@demo.medichain")
        let live = try await client.doctorWorkspace()
        XCTAssertEqual(live.patients.first { $0.id == FixtureIDs.ayesha }?.emergencyClaim?.active, true)

        clock.advance(4_000)
        let expired = try await client.doctorWorkspace()
        XCTAssertEqual(expired.patients.first { $0.id == FixtureIDs.ayesha }?.emergencyClaim?.active, false)
        let lipid = try await client.decryptKey(recordId: FixtureIDs.lipid)
        XCTAssertEqual(lipid.access, .offline_grant, "Vault grant still decrypts after ER expires")
    }

    func testDoctorClaimRevealIsCriticalCardOnly() async throws {
        let box = TokenBox()
        let client = FixtureAPIClient(tokenProvider: { box.current() })
        try await switchUser(client, box, email: "doctor2@demo.medichain")
        let claimed = try await client.claimEmergency(
            EmergencyClaimRequest(
                token: FixtureIDs.ayeshaToken,
                providerWallet: "0x2222222222222222222222222222222222222222",
                durationSeconds: 300,
                txHash: nil,
                chainId: nil
            )
        )
        XCTAssertEqual(claimed.durationSeconds, 300)
        let reveal = try await client.revealEmergency(
            token: FixtureIDs.ayeshaToken,
            providerWallet: "0x2222222222222222222222222222222222222222"
        )
        XCTAssertEqual(reveal.critical.bloodGroup, "B+")
        XCTAssertEqual(reveal.critical.allergies, "Penicillin, Peanuts")
        XCTAssertNotNil(reveal.claim)

        do {
            _ = try await client.decryptKey(recordId: FixtureIDs.lipid)
            XCTFail("Emergency must not unlock lipid")
        } catch let error as APIError {
            guard case .forbidden = error else {
                return XCTFail("Expected forbidden for lipid, got \(error)")
            }
        }
        do {
            _ = try await client.decryptKey(recordId: FixtureIDs.hba1c)
            XCTFail("Emergency must not unlock HbA1c")
        } catch let error as APIError {
            guard case .forbidden = error else {
                return XCTFail("Expected forbidden for HbA1c, got \(error)")
            }
        }

        let workspace = try await client.doctorWorkspace()
        let ayesha = try XCTUnwrap(workspace.patients.first { $0.id == FixtureIDs.ayesha })
        XCTAssertEqual(ayesha.emergencyClaim?.active, true)
        XCTAssertFalse(ayesha.records.contains { $0.id == FixtureIDs.lipid })
        XCTAssertFalse(ayesha.records.contains { $0.id == FixtureIDs.hba1c })
    }

    func testEmergencyTeaserIsPublicAndRevealRequiresBearer() async throws {
        let anonymous = FixtureAPIClient()
        let teaser = try await anonymous.getEmergencyTeaser(token: FixtureIDs.ayeshaToken)
        XCTAssertEqual(teaser.token, FixtureIDs.ayeshaToken)
        XCTAssertEqual(teaser.patientName, "Ayesha")
        XCTAssertTrue(teaser.criticalPublished)

        do {
            _ = try await anonymous.revealEmergency(
                token: FixtureIDs.ayeshaToken,
                providerWallet: "0x2222222222222222222222222222222222222221"
            )
            XCTFail("Reveal must require a signed-in provider")
        } catch let error as APIError {
            XCTAssertTrue(error.isUnauthorized)
        }
    }

    func testCriticalInfoDraftSetsPublishedFalse() async throws {
        let (client, _) = try await signedIn(email: "patient@demo.medichain")
        let saved = try await client.putCriticalInfo(
            CriticalInfoRequest(
                bloodGroup: "B+",
                allergies: "Penicillin, Peanuts",
                chronicConditions: "Type 2 diabetes, Mild hypertension",
                currentMedications: "Metformin 500mg BID; Lisinopril 10mg daily",
                emergencyContact: "Imran Khan · +92 300 1234567",
                notes: "Prefers Urdu/English.",
                published: false
            )
        )
        XCTAssertEqual(saved.info?.published, false)
        XCTAssertEqual(saved.token?.token, FixtureIDs.ayeshaToken)
        let teaser = try await client.getEmergencyTeaser(token: FixtureIDs.ayeshaToken)
        XCTAssertFalse(teaser.criticalPublished)
    }

    @MainActor
    func testEmergencyCardViewModelAlwaysSendsPublished() {
        let model = EmergencyCardViewModel()
        model.bloodGroup = "B+"
        model.allergies = "Penicillin"
        model.chronicConditions = "Type 2 diabetes"
        model.currentMedications = "Metformin"
        XCTAssertFalse(model.request(published: false).published)
        XCTAssertTrue(model.request(published: true).published)
        XCTAssertEqual(model.request(published: true).emergencyContact, "")
        XCTAssertEqual(model.request(published: true).notes, "")
    }

    func testResetRestoresSeededGraphAfterUpload() async throws {
        let (client, box) = try await signedIn(email: "patient@demo.medichain")
        let envelope = try XCTUnwrap(
            #"{"v":1,"alg":"AES-GCM","iv":"AAAAAAAAAAAA","ciphertext":"AAAA","mimeType":"text/plain","fileName":"note.txt"}"#
                .data(using: .utf8)
        )
        let uploaded = try await client.uploadEncryptedEnvelope(envelope, fileName: "note.txt.enc.json")
        _ = try await client.createRecord(
            CreateRecordRequest(
                title: "Scratch note",
                type: .other,
                facility: "Patient upload",
                provider: nil,
                summary: nil,
                mimeType: "text/plain",
                fileName: "note.txt",
                fileSize: 12,
                ipfsCid: uploaded.cid,
                aesKeyRawBase64: "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=",
                iv: "AAAAAAAAAAAA",
                patientWallet: "0x1111111111111111111111111111111111111111"
            )
        )
        let afterUpload = try await client.listRecords()
        XCTAssertEqual(afterUpload.count, 8)

        await client.reset()
        try await switchUser(client, box, email: "patient@demo.medichain")
        let restored = try await client.listRecords()
        XCTAssertEqual(restored.count, 7)
        XCTAssertTrue(restored.contains { $0.id == FixtureIDs.lipid })
    }

    @MainActor
    func testEnterDemoForcesFixtureBackendWithoutNode() async {
        var config = AppConfig.debugDefaults
        config.backend = .next
        let environment = AppEnvironment(
            config: config,
            session: SessionStore(persisting: InMemorySessionStore())
        )
        await environment.enterDemoAndWait(role: .patient)
        XCTAssertEqual(environment.config.backend, .fixture)
        XCTAssertTrue(environment.api is FixtureAPIClient)
        XCTAssertEqual(environment.session.user?.email, "patient@demo.medichain")
        XCTAssertEqual(environment.route, .roleShell(.patient))
        XCTAssertNil(environment.demoError)
    }

    @MainActor
    func testTryDemoLogsInAgainstFixture() async throws {
        let environment = AppEnvironment(
            config: .debugDefaults,
            session: SessionStore(persisting: InMemorySessionStore())
        )
        await environment.enterDemoAndWait(role: .patient)
        XCTAssertEqual(environment.session.user?.email, "patient@demo.medichain")
        XCTAssertEqual(environment.route, .roleShell(.patient))
        XCTAssertNil(environment.demoError)
    }

    @MainActor
    func testDemoErrorClearsWhenLeavingWelcome() async throws {
        let environment = AppEnvironment(
            config: .debugDefaults,
            session: SessionStore(persisting: InMemorySessionStore())
        )
        environment.demoError = "MC-401 · Please sign in again."
        environment.openAuth(.login)
        XCTAssertNil(environment.demoError)

        environment.demoError = "stale"
        environment.openWelcome()
        XCTAssertNil(environment.demoError)

        environment.demoError = "stale"
        environment.signOut()
        XCTAssertNil(environment.demoError)
        XCTAssertEqual(environment.route, .welcome)

        environment.demoError = "stale"
        let session = try await environment.api.login(
            email: "patient@demo.medichain",
            password: password
        )
        environment.applyAuthenticated(session)
        XCTAssertNil(environment.demoError)
        XCTAssertEqual(environment.route, .roleShell(.patient))
    }

    private func signedIn(email: String) async throws -> (FixtureAPIClient, TokenBox) {
        let box = TokenBox()
        let client = FixtureAPIClient(tokenProvider: { box.current() })
        try await switchUser(client, box, email: email)
        return (client, box)
    }

    private func switchUser(_ client: FixtureAPIClient, _ box: TokenBox, email: String) async throws {
        let session = try await client.login(email: email, password: password)
        box.set(session.token)
    }

    private func collect(_ stream: AsyncThrowingStream<ChatSSEEvent, Error>) async throws -> [ChatSSEEvent] {
        var events: [ChatSSEEvent] = []
        for try await event in stream {
            events.append(event)
        }
        return events
    }

    private func bundledKey(_ recordId: String) -> String {
        let bundle = Bundle(for: FixtureAPIClientTests.self)
        let candidates = [
            bundle.url(forResource: "keys", withExtension: "json", subdirectory: "Fixtures"),
            bundle.url(forResource: "keys", withExtension: "json")
        ]
        guard let url = candidates.compactMap({ $0 }).first,
              let data = try? Data(contentsOf: url),
              let map = try? JSONDecoder().decode([String: String].self, from: data),
              let key = map[recordId]
        else {
            return "TWVkaUNoYWluQUktbGlwaWQtZml4dHVyZS1rZXkzMiE="
        }
        return key
    }
}

private final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var date: Date

    init(_ date: Date = Date()) {
        self.date = date
    }

    var now: Date {
        lock.lock()
        defer { lock.unlock() }
        return date
    }

    func advance(_ seconds: TimeInterval) {
        lock.lock()
        date.addTimeInterval(seconds)
        lock.unlock()
    }
}
