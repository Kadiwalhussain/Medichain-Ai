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

    func testQuestionMaximumIs2000Characters() {
        let atLimit = String(repeating: "a", count: InsightChatRules.maximumQuestionCount)
        let tooLong = atLimit + "x"
        XCTAssertTrue(InsightChatRules.isValidQuestion(atLimit))
        XCTAssertFalse(InsightChatRules.isValidQuestion(tooLong))
        XCTAssertEqual(InsightChatRules.maximumQuestionCount, 2000)
        XCTAssertNil(InsightChatRules.validationMessage(atLimit))
        XCTAssertEqual(
            InsightChatRules.validationMessage(tooLong),
            "Keep questions to 2000 characters."
        )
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
        XCTAssertEqual(InsightChatRules.banner(sse: "Stream failed"), "MC-SSE · Stream failed")

        var empty = [InsightChatMessage(id: assistantID, role: .assistant, content: "", isStreaming: true)]
        XCTAssertEqual(
            InsightChatSession.apply(.error("Stream failed"), to: &empty, assistantID: assistantID),
            .failed("Stream failed")
        )
        XCTAssertEqual(empty.last?.content, "Stream failed")
        XCTAssertEqual(empty.last?.isFailed, true)
    }

    func testThrownHTTPErrorsDoNotUseMCSSEPrefix() {
        XCTAssertEqual(
            InsightChatRules.banner(thrown: APIError.unauthorized("Please sign in again.")),
            "MC-401 · Please sign in again."
        )
        XCTAssertEqual(
            InsightChatRules.banner(thrown: APIError.forbidden("You do not have access.")),
            "MC-403-ACCESS · You do not have access."
        )
        XCTAssertEqual(
            InsightChatRules.banner(thrown: APIError.notFound("Insight not found.")),
            "Insight not found."
        )
        XCTAssertEqual(
            InsightChatRules.banner(thrown: APIError.badRequest("Invalid body")),
            "Invalid body"
        )
        XCTAssertEqual(
            InsightChatRules.banner(thrown: APIError.transport("The Internet connection appears to be offline.")),
            "The Internet connection appears to be offline."
        )
        XCTAssertFalse(InsightChatRules.banner(thrown: APIError.badRequest("Invalid body")).contains("MC-SSE"))
    }

    func testDoesNotJpegTranscodeGifWebPOrPDF() {
        let gif = Data([0x47, 0x49, 0x46, 0x38, 0x39, 0x61])
        let webp = Data([
            0x52, 0x49, 0x46, 0x46, 0x00, 0x00, 0x00, 0x00,
            0x57, 0x45, 0x42, 0x50
        ])
        let pdf = Data("%PDF-1.4".utf8)
        XCTAssertFalse(AnalyzeInput.shouldTranscodePhoto(mimeType: "image/gif", fileName: "scan.gif", data: gif))
        XCTAssertFalse(AnalyzeInput.shouldTranscodePhoto(mimeType: "image/webp", fileName: "scan.webp", data: webp))
        XCTAssertFalse(AnalyzeInput.shouldTranscodePhoto(mimeType: "application/pdf", fileName: "lab.pdf", data: pdf))
        XCTAssertFalse(AnalyzeInput.shouldTranscodePhoto(mimeType: "", fileName: "photo", data: gif))
        XCTAssertTrue(AnalyzeInput.shouldTranscodePhoto(mimeType: "image/heic", fileName: "IMG_0001.HEIC"))
        XCTAssertEqual(AnalyzeInput.classify(mimeType: "image/jpeg", data: gif, fileName: "photo.jpg"), .unsupported)
    }

    func testFlaggedValueIdentityIncludesNameValueAndIndex() {
        let first = FlaggedValue(
            name: "LDL",
            value: "138 mg/dL",
            referenceRange: "< 100",
            severity: .high,
            explanation: "Discuss with a clinician."
        )
        let second = FlaggedValue(
            name: "LDL",
            value: "142 mg/dL",
            referenceRange: "< 100",
            severity: .high,
            explanation: "Repeat in 12 weeks."
        )
        XCTAssertNotEqual(first.identity(at: 0), second.identity(at: 1))
        XCTAssertNotEqual(first.identity(at: 0), first.identity(at: 1))
        XCTAssertEqual(first.identity(at: 0), "0|LDL|138 mg/dL")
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

    @MainActor
    func testUnsupportedAttachmentDisablesSubmitUntilRemoved() {
        let model = AnalyzeReportViewModel()
        model.text = "Glucose 118"
        model.applyTypedText()
        XCTAssertTrue(model.canSubmit)

        model.applyFile(data: Data("%PDF-1.4".utf8), mimeType: "application/pdf", fileName: "lab.pdf")
        XCTAssertFalse(model.canSubmit)
        XCTAssertEqual(model.unsupportedBanner, AnalyzeInput.unsupportedMessage)

        model.clearAttachment()
        XCTAssertTrue(model.canSubmit)
        if case .text(let text) = model.classification {
            XCTAssertEqual(text, "Glucose 118")
        } else {
            XCTFail("clearing an unsupported attachment should restore leftover text")
        }
    }

    @MainActor
    func testPhotoPathDoesNotTranscodeGif() {
        let model = AnalyzeReportViewModel()
        model.applyPhoto(
            data: Data([0x47, 0x49, 0x46, 0x38, 0x39, 0x61]),
            mimeType: "image/heic",
            fileName: "IMG_0001.HEIC"
        )
        XCTAssertFalse(model.canSubmit)
        XCTAssertEqual(model.classification, .unsupported)
        XCTAssertEqual(model.unsupportedBanner, AnalyzeInput.unsupportedMessage)
    }

    @MainActor
    func testDetailUsesAnalyzeResultAndKeepsListPreviewLoading() {
        let preview = sampleListItem(flaggedCount: 2)
        let flags = [
            FlaggedValue(name: "LDL", value: "138", referenceRange: "< 100", severity: .high, explanation: "High"),
            FlaggedValue(name: "LDL", value: "142", referenceRange: "< 100", severity: .high, explanation: "Still high")
        ]
        let analysis = ReportAnalysis(
            summary: "Lipids are high.",
            flaggedValues: flags,
            questionsForDoctor: ["Should we repeat lipids?"],
            model: "mistral-small-latest",
            analyzedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )

        let seeded = InsightDetailViewModel(destination: InsightDestination(item: preview, analysis: analysis))
        XCTAssertTrue(seeded.hasResolvedAnalysis)
        XCTAssertEqual(seeded.insight?.flaggedValues.map(\.value), ["138", "142"])
        XCTAssertEqual(seeded.insight?.questionsForDoctor, ["Should we repeat lipids?"])

        let previewOnly = InsightDetailViewModel(destination: InsightDestination(item: preview))
        XCTAssertFalse(previewOnly.hasResolvedAnalysis)
        XCTAssertEqual(previewOnly.insight?.flaggedValues, [])
        XCTAssertEqual(previewOnly.insight?.questionsForDoctor, [])
        XCTAssertEqual(previewOnly.insight?.summary, preview.summary)
    }

    @MainActor
    func testDetailLoadSkipsNetworkWhenPathUnsatisfied() async {
        let environment = AppEnvironment(
            session: SessionStore(persisting: InMemorySessionStore()),
            path: PathMonitor(live: false, isSatisfied: false)
        )
        let model = InsightDetailViewModel(destination: InsightDestination(item: sampleListItem(flaggedCount: 2)))
        await model.load(environment)
        XCTAssertFalse(model.hasResolvedAnalysis)
        XCTAssertEqual(model.insight?.flaggedValues, [])
        XCTAssertEqual(model.errorMessage, "Connect to load flagged values and questions.")
        XCTAssertFalse(model.isLoading)
    }

    @MainActor
    func testCancelStreamFailsInFlightAssistantBubble() {
        let model = InsightDetailViewModel(destination: InsightDestination(item: sampleListItem(flaggedCount: 0)))
        model.messages = [
            InsightChatMessage(role: .user, content: "What does high LDL mean?"),
            InsightChatMessage(role: .assistant, content: "", isStreaming: true)
        ]
        model.isStreaming = true
        model.cancelStream()
        XCTAssertFalse(model.isStreaming)
        XCTAssertEqual(model.messages.last?.content, "Cancelled")
        XCTAssertEqual(model.messages.last?.isFailed, true)
        XCTAssertEqual(model.messages.last?.isStreaming, false)
    }

    @MainActor
    func testAnalyzeQueuesDetailUntilSheetDismisses() {
        let environment = AppEnvironment(
            session: SessionStore(persisting: InMemorySessionStore()),
            cache: MetadataStore(inMemory: true),
            path: PathMonitor(live: false, isSatisfied: true)
        )
        let model = InsightsViewModel()
        let analysis = ReportAnalysis(
            summary: "Lipids are high.",
            flaggedValues: [
                FlaggedValue(name: "LDL", value: "138", referenceRange: nil, severity: .high, explanation: "High")
            ],
            questionsForDoctor: ["Repeat?"],
            model: "mistral-small-latest",
            analyzedAt: Date(timeIntervalSince1970: 1_700_000_100)
        )
        let destination = InsightDestination(item: sampleListItem(flaggedCount: 1), analysis: analysis)
        model.queue(destination, environment: environment)
        XCTAssertNil(model.selectedDestination)
        XCTAssertEqual(model.queuedDestination?.item.id, destination.item.id)
        XCTAssertEqual(model.insights.first?.id, destination.item.id)
        model.presentQueuedDestination()
        XCTAssertEqual(model.selectedDestination?.analysis?.flaggedValues.count, 1)
        XCTAssertNil(model.queuedDestination)
    }

    private func sampleListItem(flaggedCount: Int) -> AiInsightListItem {
        AiInsightListItem(
            id: "insight-1",
            recordId: "rec-1",
            recordTitle: "Lipid panel — Mar 2026",
            recordType: "lab",
            summary: "Your recent lipid panel shows elevated LDL.",
            flaggedCount: flaggedCount,
            model: "mistral-small-latest",
            createdAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
    }
}
