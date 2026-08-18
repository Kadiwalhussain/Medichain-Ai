import CryptoKit
import Foundation
import os
import Security

/// AES-256-GCM envelope matching `lib/crypto/aes-client.ts`.
/// `ciphertext` is Base64(ciphertext ∥ 16-byte GCM tag). Never persist the raw key.
struct EncryptedPayload: Codable, Equatable, Sendable {
    var v: Int
    var alg: String
    var iv: String
    var ciphertext: String
    var mimeType: String
    var fileName: String
}

enum RecordCryptoError: Error, Equatable, LocalizedError {
    case invalidEnvelope
    case invalidKey
    case invalidIV
    case encryptFailed
    case decryptFailed
    case plaintextTooLarge
    case envelopeTooLarge

    var errorDescription: String? {
        switch self {
        case .invalidEnvelope: return "Invalid encrypted payload"
        case .invalidKey: return "Invalid AES key"
        case .invalidIV: return "Invalid AES-GCM IV"
        case .encryptFailed: return "Could not encrypt this file."
        case .decryptFailed: return "Could not decrypt this file."
        case .plaintextTooLarge: return "File must be 20 MB or smaller."
        case .envelopeTooLarge: return "Encrypted envelope exceeds 30 MB."
        }
    }
}

struct RecordCrypto: Sendable {
    static let version = 1
    static let algorithm = "AES-GCM"
    static let ivByteCount = 12
    static let tagByteCount = 16
    static let keyByteCount = 32
    static let maxPlaintextBytes = 20 * 1024 * 1024
    static let maxEnvelopeBytes = 30 * 1024 * 1024
    static let cellularWarnBytes = 15 * 1024 * 1024

    private static let log = Logger(subsystem: "ai.medichain", category: "crypto")

    func generateKey() -> SymmetricKey {
        SymmetricKey(size: .bits256)
    }

    func exportKeyRawBase64(_ key: SymmetricKey) -> String {
        key.withUnsafeBytes { Data($0).base64EncodedString() }
    }

    func importKeyRawBase64(_ raw: String) throws -> SymmetricKey {
        guard let data = Data(base64Encoded: raw), data.count == Self.keyByteCount else {
            throw RecordCryptoError.invalidKey
        }
        return SymmetricKey(data: data)
    }

    func encrypt(
        plaintext: Data,
        mimeType: String,
        fileName: String,
        key: SymmetricKey? = nil
    ) throws -> (payload: EncryptedPayload, keyRawBase64: String, envelope: Data) {
        guard plaintext.count <= Self.maxPlaintextBytes else {
            throw RecordCryptoError.plaintextTooLarge
        }
        let key = key ?? generateKey()
        let iv = try randomIV()
        let sealed: AES.GCM.SealedBox
        do {
            sealed = try AES.GCM.seal(plaintext, using: key, nonce: AES.GCM.Nonce(data: iv))
        } catch {
            Self.log.error("AES-GCM seal failed")
            throw RecordCryptoError.encryptFailed
        }
        // WebCrypto returns ciphertext||tag as one buffer; CryptoKit splits them.
        let combined = sealed.ciphertext + sealed.tag
        let payload = EncryptedPayload(
            v: Self.version,
            alg: Self.algorithm,
            iv: iv.base64EncodedString(),
            ciphertext: combined.base64EncodedString(),
            mimeType: mimeType.isEmpty ? "application/octet-stream" : mimeType,
            fileName: fileName
        )
        let envelope = try encode(payload)
        return (payload, exportKeyRawBase64(key), envelope)
    }

    func decrypt(payload: EncryptedPayload, keyRawBase64: String) throws -> Data {
        guard payload.v == Self.version, payload.alg == Self.algorithm, !payload.ciphertext.isEmpty else {
            throw RecordCryptoError.invalidEnvelope
        }
        let key = try importKeyRawBase64(keyRawBase64)
        guard let iv = Data(base64Encoded: payload.iv), iv.count == Self.ivByteCount else {
            throw RecordCryptoError.invalidIV
        }
        guard let combined = Data(base64Encoded: payload.ciphertext),
              combined.count >= Self.tagByteCount
        else {
            throw RecordCryptoError.invalidEnvelope
        }
        let ciphertext = Data(combined.dropLast(Self.tagByteCount))
        let tag = Data(combined.suffix(Self.tagByteCount))
        do {
            let box = try AES.GCM.SealedBox(
                nonce: AES.GCM.Nonce(data: iv),
                ciphertext: ciphertext,
                tag: tag
            )
            return try AES.GCM.open(box, using: key)
        } catch {
            Self.log.error("AES-GCM open failed")
            throw RecordCryptoError.decryptFailed
        }
    }

    func decrypt(envelope: Data, keyRawBase64: String) throws -> Data {
        try decrypt(payload: parse(envelope), keyRawBase64: keyRawBase64)
    }

    func parse(_ data: Data) throws -> EncryptedPayload {
        guard data.first == UInt8(ascii: "{") else {
            throw RecordCryptoError.invalidEnvelope
        }
        let payload: EncryptedPayload
        do {
            payload = try JSONDecoder().decode(EncryptedPayload.self, from: data)
        } catch {
            throw RecordCryptoError.invalidEnvelope
        }
        guard payload.v == Self.version, payload.alg == Self.algorithm, !payload.ciphertext.isEmpty else {
            throw RecordCryptoError.invalidEnvelope
        }
        return payload
    }

    func encode(_ payload: EncryptedPayload) throws -> Data {
        let data = try JSONEncoder().encode(payload)
        guard data.count <= Self.maxEnvelopeBytes else {
            throw RecordCryptoError.envelopeTooLarge
        }
        guard data.first == UInt8(ascii: "{") else {
            throw RecordCryptoError.invalidEnvelope
        }
        return data
    }

    private func randomIV() throws -> Data {
        var bytes = [UInt8](repeating: 0, count: Self.ivByteCount)
        let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        guard status == errSecSuccess else { throw RecordCryptoError.invalidIV }
        return Data(bytes)
    }
}
