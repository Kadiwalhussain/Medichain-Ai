import Observation
import SwiftUI

struct InsightsView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var model = InsightsViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                MCAiDisclaimer()
                content
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("AI Insights")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    model.showAnalyze = true
                } label: {
                    Image(systemName: "sparkles")
                }
                .disabled(!environment.path.isSatisfied)
                .accessibilityLabel("Analyze a report")
            }
        }
        .refreshable { await model.load(environment) }
        .task(id: environment.path.isSatisfied) {
            await model.load(environment)
        }
        .sheet(isPresented: $model.showAnalyze, onDismiss: {
            model.presentQueuedDestination()
        }) {
            AnalyzeReportView { destination in
                model.queue(destination, environment: environment)
            }
        }
        .navigationDestination(for: InsightDestination.self) { destination in
            InsightDetailView(destination: destination)
        }
        .navigationDestination(item: $model.selectedDestination) { destination in
            InsightDetailView(destination: destination)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Educational summaries across your records. Analysis runs only on demand.")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
            CacheFreshnessLabel(fetchedAt: model.cachedAt, now: environment.clock.now)
        }
    }

    @ViewBuilder
    private var content: some View {
        if model.isLoading, model.insights.isEmpty {
            VStack(spacing: 10) {
                ForEach(0..<4, id: \.self) { _ in
                    MCSkeleton(height: 92, cornerRadius: 12)
                }
            }
            .loadingAccessibility("Loading insights")
        } else if let errorMessage = model.errorMessage, model.insights.isEmpty {
            MCErrorBanner(
                message: errorMessage,
                retryTitle: "Try again",
                retry: { Task { await model.load(environment) } }
            )
        } else if model.insights.isEmpty {
            MCEmptyState(
                title: "No insights yet",
                message: "Analyze UTF-8 text or a jpeg/png photo. PDF is not analyzed in v1.",
                systemImage: "brain.head.profile",
                accent: MCPalette.accentLight,
                actionTitle: environment.path.isSatisfied ? "Analyze a report" : nil,
                action: environment.path.isSatisfied ? { model.showAnalyze = true } : nil
            )
        } else {
            LazyVStack(spacing: 10) {
                ForEach(model.insights) { item in
                    NavigationLink(value: InsightDestination(item: item)) {
                        InsightRow(item: item)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct InsightRow: View {
    var item: AiInsightListItem

    var body: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(item.recordTitle)
                        .font(MCTypography.headline)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 8)
                    if let type = RecordType(rawValue: item.recordType) {
                        MCRecordTypeChip(type: type)
                    }
                }
                Text(AnalyzeInput.previewSummary(item.summary))
                    .font(MCTypography.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                HStack(spacing: 8) {
                    MCBadge(
                        title: "\(item.flaggedCount) flagged",
                        tone: item.flaggedCount > 0 ? .warning : .neutral
                    )
                    Text(MCFormat.mediumDate(item.createdAt))
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(item.recordTitle), \(item.flaggedCount) flagged, \(MCFormat.mediumDate(item.createdAt))"
        )
    }
}

#Preview {
    NavigationStack {
        InsightsView()
    }
    .environment(AppEnvironment(route: .roleShell(.patient), session: SessionStore(persisting: InMemorySessionStore())))
}
