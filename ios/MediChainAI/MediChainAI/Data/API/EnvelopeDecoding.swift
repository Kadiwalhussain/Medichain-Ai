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

    /// `YYYY-MM-DD` as UTC midnight, or a full ISO-8601 instant.
    static func dayStart(from raw: String) -> Date? {
        if let date = date(from: raw) { return date }
        lock.lock()
        defer { lock.unlock() }
        if let start = dayFormatter.date(from: raw) { return start }
        return fractional.date(from: raw + "T00:00:00Z") ?? basic.date(from: raw + "T00:00:00Z")
    }

    /// Inclusive end of a `YYYY-MM-DD` day (23:59:59 UTC). Full ISO-8601 instants are returned as-is.
    static func dayEnd(from raw: String) -> Date? {
        if raw.count <= 10, let start = dayStart(from: raw) {
            return start.addingTimeInterval(86_400 - 1)
        }
        return date(from: raw) ?? date(from: raw + "Z")
    }

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}
