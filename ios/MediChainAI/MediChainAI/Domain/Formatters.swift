import Foundation

enum MCFormat {
    static func fileSize(_ bytes: Int) -> String {
        if bytes < 1024 { return "\(bytes) B" }
        if bytes < 1024 * 1024 {
            return String(format: "%.1f KB", Double(bytes) / 1024)
        }
        return String(format: "%.1f MB", Double(bytes) / (1024 * 1024))
    }

    static func relative(_ date: Date, now: Date = Date()) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: now)
    }

    static func mediumDate(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .omitted)
    }

    static func mediumDateTime(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }

    static func longDate(_ date: Date) -> String {
        date.formatted(date: .complete, time: .omitted)
    }

    /// Audit `from`/`to` query values. UTC calendar so it matches `DateCodec.dayStart`.
    static func yyyyMMdd(_ date: Date, timeZone: TimeZone = TimeZone(secondsFromGMT: 0)!) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func truncate(_ text: String, limit: Int = 90) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > limit else { return trimmed }
        return String(trimmed.prefix(limit - 1)) + "…"
    }
}

enum RecordListFilter {
    static func apply(
        records: [MedicalRecordDTO],
        search: String,
        type: RecordType?,
        from: Date?,
        to: Date?,
        calendar: Calendar = .current
    ) -> [MedicalRecordDTO] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let start = from.map { calendar.startOfDay(for: $0) }
        let end = to.flatMap { calendar.date(byAdding: DateComponents(day: 1, second: -1), to: calendar.startOfDay(for: $0)) }
        return records.filter { record in
            if let type, record.type != type { return false }
            if let start, record.createdAt < start { return false }
            if let end, record.createdAt > end { return false }
            if query.isEmpty { return true }
            let haystack = [
                record.title,
                record.facility ?? "",
                record.provider ?? "",
                record.fileName,
                record.summary ?? ""
            ]
            .joined(separator: " ")
            .lowercased()
            return haystack.contains(query)
        }
    }
}

extension RecordStatus {
    var isPending: Bool { self == .pending || self == .pendingChain }
}
