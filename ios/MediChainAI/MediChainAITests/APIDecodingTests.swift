import XCTest
@testable import MediChainAI

final class APIDecodingTests: XCTestCase {
    func testFractionalAndBasicISODates() throws {
        XCTAssertNotNil(DateCodec.date(from: "2026-09-17T12:00:00.000Z"))
        XCTAssertNotNil(DateCodec.date(from: "2026-09-17T12:00:00Z"))
        XCTAssertNil(DateCodec.date(from: "not-a-date"))
        XCTAssertNil(DateCodec.date(from: "2026-09-17"))
        let start = try XCTUnwrap(DateCodec.dayStart(from: "2026-09-17"))
        let end = try XCTUnwrap(DateCodec.dayEnd(from: "2026-09-17"))
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        XCTAssertEqual(MCFormat.yyyyMMdd(start, calendar: utc), "2026-09-17")
        XCTAssertEqual(MCFormat.yyyyMMdd(end, calendar: utc), "2026-09-17")
        XCTAssertGreaterThan(end, start)
        XCTAssertEqual(end.timeIntervalSince(start), 86_400 - 1, accuracy: 0.5)
    }

    func testAuthSessionMatchesAppendixA() throws {
        let json = """
        {
          "token": "compact.jwt",
          "expiresAt": "2026-09-17T12:00:00.000Z",
          "user": {
            "id": "clxuser0001",
            "name": "Ayesha Khan",
            "email": "patient@demo.medichain",
            "role": "PATIENT",
            "walletAddress": "0x1111111111111111111111111111111111111111"
          }
        }
        """.data(using: .utf8)!
        let session = try MediChainJSON.decode(AuthSession.self, from: json)
        XCTAssertEqual(session.user.role, .patient)
        XCTAssertEqual(session.user.walletAddress, "0x1111111111111111111111111111111111111111")
    }

    func testLinkWalletOptionalToken() throws {
        let json = """
        {
          "message": "Wallet linked successfully",
          "user": { "id": "clxuser0001", "walletAddress": "0x742d35cc6634c0532925a3b844bc9e7595f0beb0", "role": "PATIENT" },
          "token": "reissued",
          "expiresAt": "2026-09-17T12:00:00.000Z"
        }
        """.data(using: .utf8)!
        let response = try MediChainJSON.decode(LinkWalletResponse.self, from: json)
        XCTAssertEqual(response.token, "reissued")
        XCTAssertEqual(response.user.role, .patient)
    }

    func testUnwrapRecordsEnvelope() throws {
        let json = """
        {
          "records": [
            {
              "id": "seed_rec_ayesha_lipid",
              "title": "Lipid panel — Mar 2026",
              "type": "lab",
              "facility": "City Diagnostics",
              "provider": "Lab Corp Network",
              "summary": "LDL and triglycerides elevated vs target; HDL adequate.",
              "mimeType": "text/plain",
              "fileName": "lipid-panel-2026-03-10.txt",
              "fileSize": 412,
              "ipfsCid": "bafydevaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
              "ipfsCidHash": "0xabc",
              "onChainRecordId": "0xdef",
              "patientWallet": "0x1111111111111111111111111111111111111111",
              "status": "confirmed",
              "txHash": "0x1111",
              "chainId": 80002,
              "createdAt": "2026-08-14T10:00:00.000Z"
            }
          ]
        }
        """.data(using: .utf8)!
        let envelope = try MediChainJSON.decode(EnvelopeDecoding.Records.self, from: json)
        XCTAssertEqual(envelope.records.count, 1)
        XCTAssertEqual(envelope.records[0].type, .lab)
        XCTAssertEqual(envelope.records[0].status, .confirmed)
    }

    func testRecordDetailAccessIsStringReason() throws {
        let json = """
        {
          "record": {
            "id": "seed_rec_ayesha_lipid",
            "userId": "clxuser0001",
            "title": "Lipid panel — Mar 2026",
            "type": "lab",
            "facility": "City Diagnostics",
            "provider": "Lab Corp Network",
            "summary": "LDL",
            "mimeType": "text/plain",
            "fileName": "lipid.txt",
            "fileSize": 412,
            "ipfsCid": "bafydev",
            "ipfsCidHash": "0xabc",
            "onChainRecordId": "0xdef",
            "patientWallet": "0x1111111111111111111111111111111111111111",
            "status": "confirmed",
            "txHash": "0x1111",
            "chainId": 80002,
            "createdAt": "2026-08-14T10:00:00.000Z"
          },
          "access": "owner"
        }
        """.data(using: .utf8)!
        let detail = try MediChainJSON.decode(RecordDetailResponse.self, from: json)
        XCTAssertEqual(detail.access, .owner)
        XCTAssertEqual(detail.record.userId, "clxuser0001")
    }

    func testEmergencyTokenIsObject() throws {
        let json = """
        {
          "info": null,
          "token": {
            "token": "demo-emergency-token-ayesha",
            "active": true,
            "patientWallet": "0x1111111111111111111111111111111111111111"
          },
          "hashes": null
        }
        """.data(using: .utf8)!
        let response = try MediChainJSON.decode(CriticalInfoResponse.self, from: json)
        XCTAssertEqual(response.token?.token, "demo-emergency-token-ayesha")
    }

    func testAuditUsesTimestamp() throws {
        let json = """
        {
          "events": [
            {
              "id": "clxaud1",
              "source": "db",
              "eventType": "grant",
              "actorWallet": "0x1111111111111111111111111111111111111111",
              "provider": "0x2222222222222222222222222222222222222221",
              "recordId": "ALL_RECORDS",
              "txHash": null,
              "chainId": null,
              "timestamp": "2026-08-10T10:00:00.000Z",
              "explorerUrl": null,
              "meta": "Granted vault-wide"
            }
          ]
        }
        """.data(using: .utf8)!
        let envelope = try MediChainJSON.decode(EnvelopeDecoding.Events.self, from: json)
        XCTAssertEqual(envelope.events[0].source, .db)
        XCTAssertEqual(envelope.events[0].eventType, "grant")
        XCTAssertEqual(envelope.events[0].actorWallet, "0x1111111111111111111111111111111111111111")
        XCTAssertEqual(envelope.events[0].recordId, "ALL_RECORDS")
        XCTAssertEqual(envelope.events[0].timestamp, DateCodec.date(from: "2026-08-10T10:00:00.000Z"))
    }

    func testAuditRejectsCreatedAtInsteadOfTimestamp() {
        let json = """
        {
          "events": [
            {
              "id": "clxaud1",
              "source": "db",
              "eventType": "grant",
              "actorWallet": "0x1111111111111111111111111111111111111111",
              "provider": "0x2222222222222222222222222222222222222221",
              "recordId": "ALL_RECORDS",
              "txHash": null,
              "chainId": null,
              "createdAt": "2026-08-10T10:00:00.000Z",
              "explorerUrl": null,
              "meta": "Granted vault-wide"
            }
          ]
        }
        """.data(using: .utf8)!
        do {
            _ = try MediChainJSON.decode(EnvelopeDecoding.Events.self, from: json)
            XCTFail("createdAt-only event must not decode")
        } catch let error as APIError {
            guard case .decoding = error else {
                return XCTFail("Expected decoding, got \(error)")
            }
        } catch {
            XCTFail("Unexpected \(error)")
        }
    }

    func testAPIErrorMapping() {
        XCTAssertTrue(APIError.from(status: 401, body: APIErrorBody(error: "Unauthorized", message: nil, code: nil, reason: nil)).isUnauthorized)
        if case .conflict(let message) = APIError.from(status: 409, body: APIErrorBody(error: "An account with this email already exists.", message: nil, code: nil, reason: nil)) {
            XCTAssertEqual(message, "An account with this email already exists.")
        } else {
            XCTFail("Expected conflict")
        }
        XCTAssertEqual(APIError.notConfigured.errorDescription, "Mongo API is not configured.")
        XCTAssertEqual(APIError.notImplemented.errorDescription, "This action is not implemented.")
    }

    @MainActor
    func testSessionPersistAndLinkWalletRefresh() {
        let memory = InMemorySessionStore()
        let store = SessionStore(persisting: memory)
        let session = AuthSession(
            token: "old-token",
            expiresAt: Date(timeIntervalSince1970: 1_800_000_000),
            user: UserProfile(
                id: "u1",
                name: "Ayesha",
                email: "patient@demo.medichain",
                role: .patient,
                walletAddress: nil
            )
        )
        store.persist(session)
        XCTAssertEqual(store.tokenBox.current(), "old-token")

        store.applyLinkWallet(
            LinkWalletResponse(
                message: "ok",
                user: LinkWalletUser(id: "u1", walletAddress: "0x1111111111111111111111111111111111111111", role: .patient),
                token: "new-token",
                expiresAt: Date(timeIntervalSince1970: 1_800_000_100)
            )
        )
        XCTAssertEqual(store.current?.token, "new-token")
        XCTAssertEqual(store.current?.user.walletAddress, "0x1111111111111111111111111111111111111111")
        store.clear()
        XCTAssertNil(store.current)
        XCTAssertNil(store.tokenBox.current())
    }

    func testSSEParserDecodesUTF8Frames() {
        var buffer = Data()
        buffer.append(#"data: {"text":"LDL — 142 µg/dL"}"#.data(using: .utf8)!)
        buffer.append(contentsOf: [0x0A, 0x0A])
        XCTAssertEqual(SSEParser.popEvent(from: &buffer), .text("LDL — 142 µg/dL"))
        XCTAssertTrue(buffer.isEmpty)
    }

    func testSSEParserWaitsForCompleteUTF8ThenParses() {
        var buffer = Data()
        buffer.append(#"data: {"text":""#.data(using: .utf8)!)
        buffer.append(contentsOf: [0xE2, 0x80])
        XCTAssertNil(SSEParser.popEvent(from: &buffer))
        buffer.append(0x94)
        buffer.append(contentsOf: [0x22, 0x7D, 0x0A, 0x0A])
        XCTAssertEqual(SSEParser.popEvent(from: &buffer), .text("—"))
    }

    func testSSEParserSurfacesErrorAndDoneFrames() {
        var errorBuffer = Data()
        errorBuffer.append(#"data: {"error":"Stream failed"}"#.data(using: .utf8)!)
        errorBuffer.append(contentsOf: [0x0A, 0x0A])
        XCTAssertEqual(SSEParser.popEvent(from: &errorBuffer), .error("Stream failed"))
        XCTAssertTrue(errorBuffer.isEmpty)

        var lone = Data()
        lone.append(#"data: {"error":"Stream failed"}"#.data(using: .utf8)!)
        lone.append(0x0A)
        XCTAssertEqual(SSEParser.popEvent(from: &lone), .error("Stream failed"))

        var done = Data()
        done.append(#"data: {"done":true}"#.data(using: .utf8)!)
        done.append(contentsOf: [0x0A, 0x0A])
        XCTAssertEqual(SSEParser.popEvent(from: &done), .done)
    }

    @MainActor
    func testUnauthorizedIgnoresStaleToken() {
        let environment = AppEnvironment(
            session: SessionStore(persisting: InMemorySessionStore())
        )
        let first = AuthSession(
            token: "old",
            expiresAt: Date(timeIntervalSinceNow: 3_600),
            user: UserProfile(id: "u1", name: "A", email: "a@b.co", role: .patient, walletAddress: nil)
        )
        environment.applyAuthenticated(first)
        environment.applyAuthenticated(
            AuthSession(
                token: "new",
                expiresAt: Date(timeIntervalSinceNow: 3_600),
                user: UserProfile(id: "u1", name: "A", email: "a@b.co", role: .patient, walletAddress: "0x1111111111111111111111111111111111111111")
            )
        )
        environment.handleUnauthorized(forToken: "old")
        XCTAssertEqual(environment.session.token, "new")
        environment.handleUnauthorized(forToken: "new")
        XCTAssertNil(environment.session.current)
    }

    func testMongoStubThrowsNotConfigured() async {
        let mongo = MongoAPIClient()
        do {
            _ = try await mongo.login(email: "a@b.co", password: "x")
            XCTFail("Mongo should throw")
        } catch let error as APIError {
            XCTAssertEqual(error, .notConfigured)
        } catch {
            XCTFail("Unexpected \(error)")
        }
    }
}
