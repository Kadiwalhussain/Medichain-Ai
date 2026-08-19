import Observation
import SwiftUI

@MainActor
@Observable
final class InsightDetailViewModel {
    var insight: AiInsightDetail?
    var isLoading = false
    var errorMessage: String?
    var question = ""
    var messages: [InsightChatMessage] = []
    var isStreaming = false
    var streamError: String?
    var hasResolvedAnalysis: Bool

    let insightID: String
    private var streamTask: Task<Void, Never>?

    init(destination: InsightDestination) {
        insightID = destination.item.id
        if let analysis = destination.analysis {
            insight = Self.detail(from: destination.item, analysis: analysis)
            hasResolvedAnalysis = true
        } else {
            insight = Self.summaryOnly(destination.item)
            hasResolvedAnalysis = false
        }
    }

    var analysis: ReportAnalysis? {
        guard let insight else { return nil }
        return ReportAnalysis(
            summary: insight.summary,
            flaggedValues: insight.flaggedValues,
            questionsForDoctor: insight.questionsForDoctor,
            model: insight.model,
            analyzedAt: insight.createdAt
        )
    }

    var canSend: Bool {
        InsightChatRules.isValidQuestion(question) && !isStreaming
    }

    func load(_ environment: AppEnvironment) async {
        guard environment.path.isSatisfied else {
            isLoading = false
            if !hasResolvedAnalysis {
                errorMessage = "Connect to load flagged values and questions."
            }
            return
        }
        isLoading = !hasResolvedAnalysis
        errorMessage = nil
        defer { isLoading = false }
        do {
            insight = try await environment.api.getInsight(id: insightID)
            hasResolvedAnalysis = true
        } catch {
            if !hasResolvedAnalysis {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func send(_ environment: AppEnvironment) async {
        if let message = InsightChatRules.validationMessage(question) {
            streamError = message
            return
        }
        let trimmed = InsightChatRules.trimmedQuestion(question)
        guard !isStreaming else { return }
        guard environment.session.user?.role == .patient else {
            streamError = "Follow-up chat is only available on insights you own."
            return
        }
        guard environment.path.isSatisfied else {
            streamError = "You're offline. Chat is disabled until the path is satisfied."
            return
        }
        question = ""
        streamError = nil
        messages.append(InsightChatMessage(role: .user, content: trimmed))
        let assistantID = UUID()
        messages.append(InsightChatMessage(id: assistantID, role: .assistant, content: "", isStreaming: true))
        isStreaming = true
        streamTask?.cancel()
        streamTask = Task { [insightID] in
            await consume(environment.api.streamChat(insightId: insightID, question: trimmed), assistantID: assistantID)
        }
        await streamTask?.value
    }

    func cancelStream() {
        streamTask?.cancel()
        streamTask = nil
        isStreaming = false
        if let index = messages.lastIndex(where: { $0.role == .assistant && $0.isStreaming }) {
            if messages[index].content.isEmpty {
                messages[index].content = "Cancelled"
            }
            messages[index].isFailed = true
            messages[index].isStreaming = false
        }
    }

    private func consume(_ stream: AsyncThrowingStream<ChatSSEEvent, Error>, assistantID: UUID) async {
        defer {
            isStreaming = false
            if let index = messages.firstIndex(where: { $0.id == assistantID }) {
                messages[index].isStreaming = false
            }
        }
        do {
            for try await event in stream {
                if Task.isCancelled { return }
                switch InsightChatSession.apply(event, to: &messages, assistantID: assistantID) {
                case .appended:
                    break
                case .done:
                    return
                case .failed(let message):
                    streamError = InsightChatRules.banner(sse: message)
                    return
                }
            }
        } catch {
            if Task.isCancelled { return }
            let text = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            _ = InsightChatSession.apply(.error(text), to: &messages, assistantID: assistantID)
            streamError = InsightChatRules.banner(thrown: error)
        }
    }

    private static func summaryOnly(_ preview: AiInsightListItem) -> AiInsightDetail {
        AiInsightDetail(
            id: preview.id,
            recordId: preview.recordId,
            recordTitle: preview.recordTitle,
            recordType: preview.recordType,
            summary: preview.summary,
            flaggedCount: preview.flaggedCount,
            model: preview.model,
            createdAt: preview.createdAt,
            flaggedValues: [],
            questionsForDoctor: [],
            sourceExcerpt: nil
        )
    }

    private static func detail(from preview: AiInsightListItem, analysis: ReportAnalysis) -> AiInsightDetail {
        AiInsightDetail(
            id: preview.id,
            recordId: preview.recordId,
            recordTitle: preview.recordTitle,
            recordType: preview.recordType,
            summary: analysis.summary,
            flaggedCount: analysis.flaggedValues.count,
            model: analysis.model,
            createdAt: analysis.analyzedAt,
            flaggedValues: analysis.flaggedValues,
            questionsForDoctor: analysis.questionsForDoctor,
            sourceExcerpt: nil
        )
    }
}

struct InsightDetailView: View {
    var destination: InsightDestination

    @Environment(AppEnvironment.self) private var environment
    @State private var model: InsightDetailViewModel

    init(destination: InsightDestination) {
        self.destination = destination
        _model = State(initialValue: InsightDetailViewModel(destination: destination))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let errorMessage = model.errorMessage, model.analysis == nil {
                    MCErrorBanner(message: errorMessage)
                } else if model.isLoading && model.analysis == nil {
                    VStack(spacing: 10) {
                        MCSkeleton(height: 140, cornerRadius: 12)
                        MCSkeleton(height: 180, cornerRadius: 12)
                    }
                } else if let analysis = model.analysis {
                    AnalysisResultsView(
                        analysis: analysis,
                        recordTitle: model.insight?.recordTitle,
                        recordType: model.insight?.recordType,
                        flagsResolved: model.hasResolvedAnalysis,
                        flagsLoading: model.isLoading && !model.hasResolvedAnalysis,
                        flagsError: model.hasResolvedAnalysis ? nil : model.errorMessage
                    )
                    chatCard
                }
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle(model.insight?.recordTitle ?? "Insight")
        .navigationBarTitleDisplayMode(.inline)
        .task { await model.load(environment) }
        .onDisappear { model.cancelStream() }
    }

    private var chatCard: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Ask a clarifying question")
                    .font(MCTypography.headline)
                Text("Streams a follow-up answer about this insight only — still not medical advice.")
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
                MCAiDisclaimer(compact: true)
                transcript
                if let streamError = model.streamError {
                    MCErrorBanner(message: streamError)
                }
                composer
            }
        }
    }

    @ViewBuilder
    private var transcript: some View {
        VStack(alignment: .leading, spacing: 8) {
            if model.messages.isEmpty {
                Text("Example: “What does a high LDL mean in plain English?”")
                    .font(MCTypography.footnote)
                    .foregroundStyle(.secondary)
            }
            ForEach(model.messages) { message in
                ChatBubble(message: message)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            Color.primary.opacity(0.04),
            in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
        )
    }

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("Ask about this report…", text: $model.question, axis: .vertical)
                .font(MCTypography.callout)
                .lineLimit(1...4)
                .textInputAutocapitalization(.sentences)
                .disabled(model.isStreaming)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                        .fill(.ultraThinMaterial)
                )
                .onChange(of: model.question) { _, newValue in
                    if newValue.count > InsightChatRules.maximumQuestionCount {
                        model.question = String(newValue.prefix(InsightChatRules.maximumQuestionCount))
                    }
                }
            Button {
                if model.isStreaming {
                    model.cancelStream()
                } else {
                    Task { await model.send(environment) }
                }
            } label: {
                if model.isStreaming {
                    Image(systemName: "stop.circle.fill")
                        .font(.system(size: 28))
                } else {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 28))
                }
            }
            .frame(width: 44, height: 44)
            .foregroundStyle(.white)
            .background(model.isStreaming ? Color(hex: 0xE11D48) : MCPalette.primaryLight, in: Circle())
            .disabled(model.isStreaming ? false : (!model.canSend || !environment.path.isSatisfied))
            .opacity(model.isStreaming || (model.canSend && environment.path.isSatisfied) ? 1 : 0.45)
            .accessibilityLabel(model.isStreaming ? "Stop response" : "Send question")
        }
    }
}

struct ChatBubble: View {
    var message: InsightChatMessage

    var body: some View {
        HStack {
            if message.role == .user { Spacer(minLength: 32) }
            VStack(alignment: .leading, spacing: 6) {
                if message.isStreaming && message.content.isEmpty {
                    HStack(spacing: 6) {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Thinking…")
                            .font(MCTypography.footnote)
                            .foregroundStyle(.secondary)
                    }
                } else if message.role == .assistant {
                    InsightMarkdown(source: message.content, compact: true)
                        .foregroundStyle(message.isFailed ? Color(hex: 0x9F1239) : .primary)
                } else {
                    Text(message.content)
                        .font(MCTypography.callout)
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(bubbleBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                if message.isFailed {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color(hex: 0xF43F5E).opacity(0.55), lineWidth: 1)
                }
            }
            if message.role == .assistant { Spacer(minLength: 32) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(message.role == .user ? "You" : (message.isFailed ? "AI error" : "AI"))
        .accessibilityValue(message.content.isEmpty ? "Thinking" : message.content)
    }

    private var bubbleBackground: Color {
        switch message.role {
        case .user:
            return MCPalette.primaryLight
        case .assistant:
            return message.isFailed ? Color(hex: 0xF43F5E).opacity(0.12) : Color.primary.opacity(0.06)
        }
    }
}
