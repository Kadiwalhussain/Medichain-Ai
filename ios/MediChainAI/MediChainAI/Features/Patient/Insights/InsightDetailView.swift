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

    let insightID: String
    private var streamTask: Task<Void, Never>?

    init(insightID: String, preview: AiInsightListItem? = nil) {
        self.insightID = insightID
        if let preview {
            insight = AiInsightDetail(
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
        isLoading = insight == nil || insight?.flaggedValues.isEmpty == true
        errorMessage = nil
        defer { isLoading = false }
        do {
            insight = try await environment.api.getInsight(id: insightID)
        } catch {
            if insight == nil {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    func send(_ environment: AppEnvironment) async {
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard InsightChatRules.isValidQuestion(trimmed) else {
            streamError = "Ask at least \(InsightChatRules.minimumQuestionCount) characters."
            return
        }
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
        if let index = messages.lastIndex(where: { $0.role == .assistant }) {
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
                    streamError = InsightChatRules.banner(for: message)
                    return
                }
            }
        } catch {
            if Task.isCancelled { return }
            let text = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            _ = InsightChatSession.apply(.error(text), to: &messages, assistantID: assistantID)
            streamError = InsightChatRules.banner(for: text)
        }
    }
}

struct InsightDetailView: View {
    var insightID: String
    var preview: AiInsightListItem?

    @Environment(AppEnvironment.self) private var environment
    @State private var model: InsightDetailViewModel

    init(insightID: String, preview: AiInsightListItem? = nil) {
        self.insightID = insightID
        self.preview = preview
        _model = State(initialValue: InsightDetailViewModel(insightID: insightID, preview: preview))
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
                        recordType: model.insight?.recordType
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
            Button {
                Task { await model.send(environment) }
            } label: {
                if model.isStreaming {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 28))
                }
            }
            .frame(width: 44, height: 44)
            .foregroundStyle(.white)
            .background(MCPalette.primaryLight, in: Circle())
            .disabled(!model.canSend || !environment.path.isSatisfied)
            .opacity(model.canSend && environment.path.isSatisfied ? 1 : 0.45)
            .accessibilityLabel("Send question")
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
