import XCTest
@testable import MediChainAI

final class CryptoTests: XCTestCase {
    private let crypto = RecordCrypto()

    func testDecryptFrozenLipidTriple() throws {
        let envelope = try crypto.parse(try fixture("lipid.enc", ext: "json"))
        XCTAssertEqual(envelope.v, 1)
        XCTAssertEqual(envelope.alg, "AES-GCM")
        XCTAssertEqual(envelope.mimeType, "text/plain")
        XCTAssertEqual(envelope.fileName, "lipid-panel-2026-03-10.txt")

        let iv = try XCTUnwrap(Data(base64Encoded: envelope.iv))
        XCTAssertEqual(iv.count, RecordCrypto.ivByteCount)

        let combined = try XCTUnwrap(Data(base64Encoded: envelope.ciphertext))
        XCTAssertGreaterThan(combined.count, RecordCrypto.tagByteCount)

        let key = String(decoding: try fixture("lipid.key", ext: "txt"), as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let plain = try crypto.decrypt(payload: envelope, keyRawBase64: key)
        let expected = try fixture("lipid.plain", ext: "txt")
        XCTAssertEqual(plain, expected)
        XCTAssertTrue(String(decoding: plain, as: UTF8.self).contains("CITY DIAGNOSTICS"))
    }

    func testEncryptThenDecryptRoundtrip() throws {
        let plaintext = Data("AES-GCM vault roundtrip — Ayesha lipid notes.\n".utf8)
        let result = try crypto.encrypt(
            plaintext: plaintext,
            mimeType: "text/plain",
            fileName: "roundtrip.txt"
        )
        XCTAssertEqual(result.payload.v, 1)
        XCTAssertEqual(result.payload.alg, "AES-GCM")
        XCTAssertEqual(result.envelope.first, UInt8(ascii: "{"))
        XCTAssertLessThanOrEqual(result.envelope.count, RecordCrypto.maxEnvelopeBytes)

        let iv = try XCTUnwrap(Data(base64Encoded: result.payload.iv))
        XCTAssertEqual(iv.count, 12)
        let combined = try XCTUnwrap(Data(base64Encoded: result.payload.ciphertext))
        XCTAssertGreaterThan(combined.count, 16)

        let opened = try crypto.decrypt(payload: result.payload, keyRawBase64: result.keyRawBase64)
        XCTAssertEqual(opened, plaintext)

        let parsed = try crypto.parse(result.envelope)
        XCTAssertEqual(try crypto.decrypt(payload: parsed, keyRawBase64: result.keyRawBase64), plaintext)
    }

    func testEmptyPlaintextRoundtrip() throws {
        let result = try crypto.encrypt(plaintext: Data(), mimeType: "text/plain", fileName: "empty.txt")
        let combined = try XCTUnwrap(Data(base64Encoded: result.payload.ciphertext))
        XCTAssertEqual(combined.count, RecordCrypto.tagByteCount)
        XCTAssertEqual(try crypto.decrypt(payload: result.payload, keyRawBase64: result.keyRawBase64), Data())
    }

    func testEnvelopeCapIs30MB() {
        let huge = EncryptedPayload(
            v: 1,
            alg: "AES-GCM",
            iv: "bGlwaWQtaXYtMTJi",
            ciphertext: String(repeating: "A", count: RecordCrypto.maxEnvelopeBytes),
            mimeType: "text/plain",
            fileName: "huge.txt"
        )
        XCTAssertThrowsError(try crypto.encode(huge)) { error in
            XCTAssertEqual(error as? RecordCryptoError, .envelopeTooLarge)
        }
    }

    func testIPFSMultipartFilePartIsFirstAndStartsWithBrace() {
        let envelope = Data("{\"v\":1}".utf8)
        let body = IPFSMultipart.encode(file: envelope, fileName: "note.txt.enc.json", boundary: "Boundary-test")
        let text = String(decoding: body, as: UTF8.self)
        XCTAssertTrue(text.hasPrefix("--Boundary-test\r\n"))
        XCTAssertTrue(text.contains("Content-Disposition: form-data; name=\"file\"; filename=\"note.txt.enc.json\""))
        XCTAssertNotNil(text.range(of: "name=\"file\""))
        XCTAssertNotNil(text.range(of: "name=\"fileName\""))
        let fileRange = text.range(of: "name=\"file\"")!
        let nameRange = text.range(of: "name=\"fileName\"")!
        XCTAssertLessThan(fileRange.lowerBound, nameRange.lowerBound)
        let headerEnd = "Content-Type: application/json\r\n\r\n"
        let afterHeader = text.range(of: headerEnd)!
        XCTAssertEqual(text[afterHeader.upperBound], "{")
    }

    func testRejectsInvalidEnvelopeAndKey() {
        XCTAssertThrowsError(try crypto.parse(Data("not-json".utf8))) { error in
            XCTAssertEqual(error as? RecordCryptoError, .invalidEnvelope)
        }
        let bad = EncryptedPayload(v: 2, alg: "AES-GCM", iv: "AA==", ciphertext: "AA==", mimeType: "text/plain", fileName: "x")
        XCTAssertThrowsError(try crypto.decrypt(payload: bad, keyRawBase64: "AA==")) { error in
            XCTAssertEqual(error as? RecordCryptoError, .invalidEnvelope)
        }
        XCTAssertThrowsError(try crypto.importKeyRawBase64("not-base64!!!")) { error in
            XCTAssertEqual(error as? RecordCryptoError, .invalidKey)
        }
    }

    func testPlaintextCapIs20MB() {
        let tooBig = Data(count: RecordCrypto.maxPlaintextBytes + 1)
        XCTAssertThrowsError(
            try crypto.encrypt(plaintext: tooBig, mimeType: "application/pdf", fileName: "huge.pdf")
        ) { error in
            XCTAssertEqual(error as? RecordCryptoError, .plaintextTooLarge)
        }
    }

    func testUploadThenDecryptMatchesPlaintext() async throws {
        let box = TokenBox()
        let client = FixtureAPIClient(tokenProvider: { box.current() })
        let session = try await client.login(email: "patient@demo.medichain", password: AuthValidation.demoPassword)
        box.set(session.token)
        let wallet = try XCTUnwrap(session.user.walletAddress)

        let plaintext = Data("CITY DIAGNOSTICS — upload decrypt proof\n".utf8)
        let encrypted = try crypto.encrypt(
            plaintext: plaintext,
            mimeType: "text/plain",
            fileName: "proof.txt"
        )
        XCTAssertEqual(encrypted.envelope.first, UInt8(ascii: "{"))

        let pin = try await client.uploadEncryptedEnvelope(encrypted.envelope, fileName: "proof.txt.enc.json")
        let created = try await client.createRecord(
            CreateRecordRequest(
                title: "Upload decrypt proof",
                type: .lab,
                facility: "Patient upload",
                provider: nil,
                summary: nil,
                mimeType: encrypted.payload.mimeType,
                fileName: encrypted.payload.fileName,
                fileSize: plaintext.count,
                ipfsCid: pin.cid,
                aesKeyRawBase64: encrypted.keyRawBase64,
                iv: encrypted.payload.iv,
                patientWallet: wallet
            )
        )
        let patched = try await client.patchRecord(
            id: created.id,
            PatchRecordRequest(status: .confirmed, txHash: nil, chainId: 80_002)
        )
        XCTAssertEqual(patched.status, RecordStatus.confirmed.rawValue)
        XCTAssertEqual(patched.chainId, 80_002)

        let key = try await client.decryptKey(recordId: created.id)
        XCTAssertEqual(key.access, .owner)
        let blob = try await client.fetchEncryptedBlob(cid: pin.cid)
        let opened = try crypto.decrypt(envelope: blob, keyRawBase64: key.aesKeyRawBase64)
        XCTAssertEqual(opened, plaintext)
    }

    private func fixture(_ name: String, ext: String) throws -> Data {
        let data = FixtureLoader.data(named: name, ext: ext, subdirectory: "Fixtures/envelopes")
            ?? FixtureLoader.data(named: name, ext: ext, subdirectory: "envelopes")
            ?? FixtureLoader.data(named: name, ext: ext)
        return try XCTUnwrap(data, "Missing fixture \(name).\(ext)")
    }
}
