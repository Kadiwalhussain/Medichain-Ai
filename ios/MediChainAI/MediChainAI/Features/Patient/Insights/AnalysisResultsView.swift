import SwiftUI

struct AnalysisResultsView: View {
    var analysis: ReportAnalysis
    var recordTitle: String?
    var recordType: String?
    var showsDisclaimer: Bool = true
    var flagsResolved: Bool = true
    var flagsLoading: Bool = false
    var flagsError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if showsDisclaimer {
                MCAiDisclaimer()
            }
            summaryCard
            flaggedCard
            questionsCard
        }
    }

    private var summaryCard: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "text.bubble")
                        .foregroundStyle(MCPalette.primaryLight)
                    Text("Plain-language summary")
                        .font(MCTypography.headline)
                }
                HStack(spacing: 8) {
                    if let recordType, let type = RecordType(rawValue: recordType) {
                        MCRecordTypeChip(type: type)
                    }
                    Text("Model: \(analysis.model) · \(MCFormat.mediumDate(analysis.analyzedAt))")
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                }
                if let recordTitle, !recordTitle.isEmpty {
                    Text(recordTitle)
                        .font(MCTypography.callout)
                        .fontWeight(.semibold)
                }
                InsightMarkdown(source: analysis.summary)
            }
        }
    }

    private var flaggedCard: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.circle")
                        .foregroundStyle(Color(hex: 0xD97706))
                    Text("Flagged values")
                        .font(MCTypography.headline)
                }
                Text("Possible items to discuss — not a diagnosis")
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
                if flagsLoading {
                    VStack(spacing: 8) {
                        MCSkeleton(height: 72, cornerRadius: 12)
                        MCSkeleton(height: 72, cornerRadius: 12)
                    }
                } else if !flagsResolved, let flagsError {
                    MCErrorBanner(message: flagsError)
                } else if !flagsResolved {
                    MCSkeleton(height: 72, cornerRadius: 12)
                } else if analysis.flaggedValues.isEmpty {
                    Text("No values were flagged from this analysis.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(analysis.flaggedValues.enumerated()), id: \.offset) { index, flag in
                        FlaggedValueRow(value: flag)
                            .id(flag.identity(at: index))
                    }
                }
            }
        }
    }

    private var questionsCard: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "questionmark.circle")
                        .foregroundStyle(MCPalette.accentLight)
                    Text("Questions to ask your doctor")
                        .font(MCTypography.headline)
                }
                Text("Suggested conversation starters — non-diagnostic")
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
                if flagsLoading || !flagsResolved {
                    if flagsLoading {
                        MCSkeleton(height: 56, cornerRadius: 12)
                    } else if let flagsError {
                        MCErrorBanner(message: flagsError)
                    } else {
                        MCSkeleton(height: 56, cornerRadius: 12)
                    }
                } else if analysis.questionsForDoctor.isEmpty {
                    Text("No suggested questions for this analysis.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(analysis.questionsForDoctor.enumerated()), id: \.offset) { _, question in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "info.circle")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.top, 2)
                            Text(question)
                                .font(MCTypography.callout)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }
}

struct FlaggedValueRow: View {
    var value: FlaggedValue

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(value.name)
                    .font(MCTypography.headline)
                MCBadge(title: value.severity.title, tone: tone)
            }
            Text(valueLine)
                .font(MCTypography.addressMono)
                .foregroundStyle(MCPalette.primaryLight)
            InsightMarkdown(source: value.explanation, compact: true)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.primary.opacity(0.04),
            in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(value.name), \(value.severity.title), \(valueLine). \(value.explanation)")
    }

    private var valueLine: String {
        if let reference = value.referenceRange, !reference.isEmpty {
            return "\(value.value) · ref \(reference)"
        }
        return value.value
    }

    private var tone: MCBadge.Tone {
        switch value.severity {
        case .high: return .danger
        case .moderate: return .warning
        case .low: return .neutral
        case .info: return .info
        }
    }
}

struct InsightMarkdown: View {
    var source: String
    var compact: Bool = false

    var body: some View {
        Text(attributed)
            .font(compact ? MCTypography.footnote : MCTypography.callout)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var attributed: AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: source, options: options)) ?? AttributedString(source)
    }
}
