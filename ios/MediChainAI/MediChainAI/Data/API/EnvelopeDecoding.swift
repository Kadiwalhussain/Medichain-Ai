import Foundation

enum MediChainJSON {
    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let raw = try container.decode(String.self)
            if let date = DateCodec.date(from: raw) { return date }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unrecognized date: \(raw)"
            )
        }
        return decoder
    }

    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(DateCodec.string(from: date))
        }
        return encoder
    }

    static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try decoder().decode(type, from: data)
        } catch {
            throw APIError.decoding(String(describing: error))
        }
    }
}

/// Wire envelopes are decoded here once; protocol methods return the inner value.
enum EnvelopeDecoding {
    struct Records: Decodable { var records: [MedicalRecordDTO] }
    struct Record: Decodable { var record: MedicalRecordDTO }
    struct PatchedRecord: Decodable { var record: PatchedRecordDTO }
    struct Insights: Decodable { var insights: [AiInsightListItem] }
    struct Insight: Decodable { var insight: AiInsightDetail }
    struct Events: Decodable { var events: [AuditEventDTO] }
    struct Claim: Decodable { var claim: EmergencyClaimDTO }
}

enum DateCodec {
    private static let lock = NSLock()
    private static let fractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
    private static let basic: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    static func date(from raw: String) -> Date? {
        lock.lock()
        defer { lock.unlock() }
        return fractional.date(from: raw) ?? basic.date(from: raw)
    }

    static func string(from date: Date) -> String {
        lock.lock()
        defer { lock.unlock() }
        return fractional.string(from: date)
    }
}
