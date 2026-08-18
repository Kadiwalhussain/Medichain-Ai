import XCTest
@testable import MediChainAI

final class InsightsTests: XCTestCase {
    func testClassifyAcceptsUTF8TextAndJpegPng() {
        let text = AnalyzeInput.classify(
            mimeType: "text/plain",
            data: Data("LDL 142".utf8),
            fileName: "lipid.txt"
        )
        XCTAssertEqual(text, .text("LDL 142"))

        let jpeg = Data([0xFF, 0xD8, 0xFF, 0xD9])
        if case .image(_, let media) = AnalyzeInput.classify(mimeType: "image/jpeg", data: jpeg) {
            XCTAssertEqual(media, "image/jpeg")
        } else {
            XCTFail("jpeg must classify as image")
        }

        let png = Data([0x89, 0x50, 0x4E, 0x47])
        if case .image(_, let media) = AnalyzeInput.classify(mimeType: "image/png", data: png, fileName: "scan.png") {
            XCTAssertEqual(media, "image/png")
        } else {
            XCTFail("png must classify as image")
        }
    }

    func testClassifyRejectsPDFGifAndWebP() {
        XCTAssertEqual(
            AnalyzeInput.classify(mimeType: "application/pdf", data: Data("%PDF-1.4".utf8), fileName: "lab.pdf"),
            .unsupported
        )
        XCTAssertEqual(
            AnalyzeInput.classify(mimeType: "image/gif", data: Data([0x47, 0x49, 0x46]), fileName: "scan.gif"),
            .unsupported
        )
        XCTAssertEqual(
            AnalyzeInput.classify(mimeType: "image/webp", data: Data([0x52, 0x49, 0x46, 0x46]), fileName: "scan.webp"),
            .unsupported
        )
        XCTAssertEqual(
            AnalyzeInput.classify(mimeType: "application/octet-stream", data: Data([0x00, 0x01]), fileName: "blob.bin"),
            .unsupported
        )
        XCTAssertEqual(AnalyzeInput.unsupportedMessage, "Export text or a photo of the page.")
    }

    func testRequestSendsPersistTrueAndOmitsOppositePayload() throws {
        guard case .success(let text) = AnalyzeInput.request(
            .text("Glucose 118"),
            title: "CMP",
            recordType: "lab",
            recordId: nil
        ) else {
            return XCTFail("text request should succeed")
        }
        XCTAssertEqual(text.persist, true)
        XCTAssertEqual(text.text, "Glucose 118")
        XCTAssertNil(text.imageBase64)

        let encoded = try MediChainJSON.encoder().encode(text)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        XCTAssertEqual(object["persist"] as? Bool, true)
        XCTAssertNil(object["imageBase64"])
        XCTAssertNil(object["imageMediaType"])

        let jpeg = Data([0xFF, 0xD8, 0xFF, 0xD9]).base64EncodedString()
        guard case .success(let image) = AnalyzeInput.request(
            .image(base64: jpeg, mediaType: "image/jpeg"),
            title: "Photo",
            recordType: "imaging",
            recordId: nil
        ) else {
            return XCTFail("jpeg request should succeed")
        }
        XCTAssertEqual(image.persist, true)
        XCTAssertNil(image.text)
        XCTAssertEqual(image.imageMediaType, "image/jpeg")
        XCTAssertFalse(image.imageBase64?.hasPrefix("data:") ?? true)
    }

    func testRequestRejectsDataURLPrefixAndUnsupportedImageTypes() {
        let dataURL = AnalyzeInput.request(
            .image(base64: "data:image/jpeg;base64,AAAA", mediaType: "image/jpeg"),
            title: nil,
            recordType: nil,
            recordId: nil
        )
        XCTAssertEqual(dataURL, .failure(.badRequest(AnalyzeInput.unsupportedMessage)))

        let gif = AnalyzeInput.request(
            .image(base64: "AAAA", mediaType: "image/gif"),
            title: nil,
            recordType: nil,
            recordId: nil
        )
        XCTAssertEqual(gif, .failure(.badRequest(AnalyzeInput.unsupportedMessage)))

        let oversized = String(repeating: "A", count: AnalyzeInput.maxImageBase64Characters + 1)
        if case .failure(let error) = AnalyzeInput.request(
            .image(base64: oversized, mediaType: "image/png"),
            title: nil,
            recordType: nil,
            recordId: nil
        ) {
            XCTAssertTrue((error.errorDescription ?? "").contains("too large"))
        } else {
            XCTFail("oversized png should fail")
        }
    }

    func testQuestionMinimumIsThreeCharacters() {
        XCTAssertFalse(InsightChatRules.isValidQuestion("hi"))
        XCTAssertFalse(InsightChatRules.isValidQuestion("  ab  "))
        XCTAssertTrue(InsightChatRules.isValidQuestion("LDL"))
        XCTAssertTrue(InsightChatRules.isValidQuestion("What does high LDL mean?"))
        XCTAssertEqual(InsightChatRules.minimumQuestionCount, 3)
    }

    func testChatSessionSurfacesSSEErrorAsFailedBubble() {
        let assistantID = UUID()
        var messages = [
            InsightChatMessage(role: .user, content: "What does high LDL mean?"),
            InsightChatMessage(id: assistantID, role: .assistant, content: "", isStreaming: true)
        ]
        XCTAssertEqual(
            InsightChatSession.apply(.text("LDL is"), to: &messages, assistantID: assistantID),
            .appended
        )
        XCTAssertEqual(messages.last?.content, "LDL is")
        XCTAssertEqual(
            InsightChatSession.apply(.error("Stream failed"), to: &messages, assistantID: assistantID),
            .failed("Stream failed")
        )
        XCTAssertEqual(messages.last?.content, "LDL is")
        XCTAssertEqual(messages.last?.isFailed, true)
        XCTAssertEqual(InsightChatRules.banner(for: "Stream failed"), "MC-SSE · Stream failed")

        var empty = [InsightChatMessage(id: assistantID, role: .assistant, content: "", isStreaming: true)]
        XCTAssertEqual(
            InsightChatSession.apply(.error("Stream failed"), to: &empty, assistantID: assistantID),
            .failed("Stream failed")
        )
        XCTAssertEqual(empty.last?.content, "Stream failed")
        XCTAssertEqual(empty.last?.isFailed, true)
    }

    func testTextCapStaysUnderServerLimit() {
        let long = String(repeating: "a", count: AnalyzeInput.maxTextCharacters + 40)
        if case .text(let capped) = AnalyzeInput.classify(mimeType: "text/plain", data: Data(long.utf8)) {
            XCTAssertEqual(capped.count, AnalyzeInput.maxTextCharacters)
            XCTAssertLessThan(capped.count, 200_000)
        } else {
            XCTFail("text should classify")
        }
    }
}
