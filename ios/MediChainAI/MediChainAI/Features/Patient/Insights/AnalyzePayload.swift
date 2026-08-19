import Foundation

enum AnalyzeInput {
    static let unsupportedMessage = "Export text or a photo of the page."
    /// Server max is 200_000; stay well under that.
    static let maxTextCharacters = 180_000
    static let maxImageBase64Characters = 8_000_000

    enum Classification: Equatable, Sendable {
        case text(String)
        case image(base64: String, mediaType: String)
        case unsupported
    }

    static func classify(mimeType: String, data: Data, fileName: String = "") -> Classification {
        if isExplicitlyUnsupported(mimeType: mimeType, fileName: fileName, data: data) {
            return .unsupported
        }
        let mime = normalizedMime(mimeType, fileName: fileName)
        if mime.hasPrefix("text/") || mime == "application/json" {
            guard let raw = String(data: data, encoding: .utf8) else { return .unsupported }
            return .text(cappedText(raw))
        }
        if mime == "image/jpeg" {
            return imageClassification(data, mediaType: "image/jpeg")
        }
        if mime == "image/png" {
            return imageClassification(data, mediaType: "image/png")
        }
        return .unsupported
    }

    static func request(
        _ classification: Classification,
        title: String?,
        recordType: String?,
        recordId: String?
    ) -> Result<AnalyzeReportRequest, APIError> {
        switch classification {
        case .unsupported:
            return .failure(.badRequest(unsupportedMessage))
        case .text(let text):
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                return .failure(.badRequest("Paste report text or choose a jpeg/png photo."))
            }
            return .success(
                AnalyzeReportRequest(
                    text: cappedText(trimmed),
                    title: trimmedTitle(title),
                    recordType: recordType,
                    recordId: recordId,
                    imageBase64: nil,
                    imageMediaType: nil,
                    persist: true
                )
            )
        case .image(let base64, let mediaType):
            guard mediaType == "image/jpeg" || mediaType == "image/png" else {
                return .failure(.badRequest(unsupportedMessage))
            }
            guard !base64.hasPrefix("data:") else {
                return .failure(.badRequest(unsupportedMessage))
            }
            guard base64.count <= maxImageBase64Characters else {
                return .failure(.badRequest("Image is too large to analyze. Use a smaller jpeg or png."))
            }
            return .success(
                AnalyzeReportRequest(
                    text: nil,
                    title: trimmedTitle(title),
                    recordType: recordType,
                    recordId: recordId,
                    imageBase64: base64,
                    imageMediaType: mediaType,
                    persist: true
                )
            )
        }
    }

    static func cappedText(_ text: String) -> String {
        guard text.count > maxTextCharacters else { return text }
        return String(text.prefix(maxTextCharacters))
    }

    static func normalizedMime(_ raw: String, fileName: String = "") -> String {
        let mime = raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if !mime.isEmpty && mime != "application/octet-stream" {
            if mime == "image/jpg" { return "image/jpeg" }
            return mime
        }
        switch (fileName as NSString).pathExtension.lowercased() {
        case "txt", "text", "md", "csv": return "text/plain"
        case "json": return "application/json"
        case "jpg", "jpeg": return "image/jpeg"
        case "png": return "image/png"
        case "pdf": return "application/pdf"
        case "gif": return "image/gif"
        case "webp": return "image/webp"
        default: return mime
        }
    }

    /// GIF / WebP / PDF must not be jpeg-transcoded. HEIC / camera stills may be.
    static func shouldTranscodePhoto(mimeType: String, fileName: String = "", data: Data? = nil) -> Bool {
        if isExplicitlyUnsupported(mimeType: mimeType, fileName: fileName, data: data) { return false }
        let mime = normalizedMime(mimeType, fileName: fileName)
        if mime.hasPrefix("text/") || mime == "application/json" { return false }
        return true
    }

    static func isExplicitlyUnsupported(mimeType: String, fileName: String = "", data: Data? = nil) -> Bool {
        let mime = normalizedMime(mimeType, fileName: fileName)
        if mime == "application/pdf" || mime == "image/gif" || mime == "image/webp" {
            return true
        }
        switch (fileName as NSString).pathExtension.lowercased() {
        case "pdf", "gif", "webp": return true
        default: break
        }
        if let data, looksLikeUnsupportedPayload(data) { return true }
        return false
    }

    static func looksLikeUnsupportedPayload(_ data: Data) -> Bool {
        if data.starts(with: [0x47, 0x49, 0x46]) { return true }
        if data.starts(with: [0x25, 0x50, 0x44, 0x46]) { return true }
        guard data.count >= 12 else { return false }
        let header = Array(data.prefix(12))
        return header.starts(with: [0x52, 0x49, 0x46, 0x46])
            && header[8...11].elementsEqual([0x57, 0x45, 0x42, 0x50])
    }

    static func previewSummary(_ text: String, limit: Int = 140) -> String {
        let stripped = text
            .replacingOccurrences(of: #"[#*_`>~\[\]]"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return MCFormat.truncate(stripped, limit: limit)
    }

    static let sampleLabTitle = "Sample comprehensive metabolic & lipid panel"

    static let sampleLabReport = """
    CITY DIAGNOSTICS — Comprehensive Metabolic Panel & Lipids
    Patient: Demo Patient
    Collected: 2026-03-15 07:42
    Fasting: Yes

    Glucose (fasting)     118 mg/dL     Ref: 70–99      H
    BUN                   14 mg/dL      Ref: 7–20
    Creatinine            0.9 mg/dL     Ref: 0.6–1.2
    eGFR                  92 mL/min     Ref: > 60
    Sodium                139 mmol/L    Ref: 136–145
    Potassium             4.1 mmol/L    Ref: 3.5–5.1
    Chloride              102 mmol/L    Ref: 98–107
    CO2                   25 mmol/L     Ref: 22–29
    Calcium               9.4 mg/dL     Ref: 8.6–10.2
    AST                   22 U/L        Ref: 10–40
    ALT                   19 U/L        Ref: 7–56

    Lipid Panel
    Total cholesterol     212 mg/dL     Ref: < 200     H
    HDL                   48 mg/dL      Ref: > 40
    LDL                   138 mg/dL     Ref: < 100     H
    Triglycerides         155 mg/dL     Ref: < 150     H

    HbA1c                 6.1 %         Ref: < 5.7     H

    Interpretation notes: Mildly elevated fasting glucose and lipids. Clinical correlation recommended.
    """

    private static func imageClassification(_ data: Data, mediaType: String) -> Classification {
        .image(base64: data.base64EncodedString(), mediaType: mediaType)
    }

    private static func trimmedTitle(_ title: String?) -> String? {
        guard let title else { return nil }
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(200))
    }
}

enum InsightChatRules {
    static let minimumQuestionCount = 3
    static let maximumQuestionCount = 2000
    static let sseErrorCode = "MC-SSE"

    static func trimmedQuestion(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func isValidQuestion(_ raw: String) -> Bool {
        let count = trimmedQuestion(raw).count
        return count >= minimumQuestionCount && count <= maximumQuestionCount
    }

    static func validationMessage(_ raw: String) -> String? {
        let count = trimmedQuestion(raw).count
        if count < minimumQuestionCount {
            return "Ask at least \(minimumQuestionCount) characters."
        }
        if count > maximumQuestionCount {
            return "Keep questions to \(maximumQuestionCount) characters."
        }
        return nil
    }

    static func banner(sse message: String) -> String {
        "\(sseErrorCode) · \(message)"
    }

    static func banner(thrown error: Error) -> String {
        guard let api = error as? APIError else {
            return (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
        let message = api.errorDescription ?? "Something went wrong. Please try again."
        switch api {
        case .unauthorized:
            return "MC-401 · \(message)"
        case .forbidden:
            return "MC-403-ACCESS · \(message)"
        case .notFound, .badRequest, .conflict, .server, .decoding, .transport, .notConfigured, .notImplemented:
            return message
        }
    }
}

enum InsightChatSession {
    enum Result: Equatable, Sendable {
        case appended
        case done
        case failed(String)
    }

    static func apply(
        _ event: ChatSSEEvent,
        to messages: inout [InsightChatMessage],
        assistantID: UUID
    ) -> Result {
        switch event {
        case .text(let chunk):
            if let index = messages.firstIndex(where: { $0.id == assistantID }) {
                messages[index].content += chunk
            }
            return .appended
        case .done:
            if let index = messages.firstIndex(where: { $0.id == assistantID }) {
                messages[index].isStreaming = false
            }
            return .done
        case .error(let message):
            if let index = messages.firstIndex(where: { $0.id == assistantID }) {
                if messages[index].content.isEmpty {
                    messages[index].content = message
                }
                messages[index].isFailed = true
                messages[index].isStreaming = false
            }
            return .failed(message)
        }
    }
}

struct InsightChatMessage: Identifiable, Equatable, Sendable {
    enum Role: String, Sendable, Equatable {
        case user
        case assistant
    }

    var id: UUID
    var role: Role
    var content: String
    var isFailed: Bool
    var isStreaming: Bool

    init(
        id: UUID = UUID(),
        role: Role,
        content: String,
        isFailed: Bool = false,
        isStreaming: Bool = false
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.isFailed = isFailed
        self.isStreaming = isStreaming
    }
}
