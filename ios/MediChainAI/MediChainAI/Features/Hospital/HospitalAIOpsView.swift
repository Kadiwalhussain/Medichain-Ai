import SwiftUI

struct HospitalAIOpsView: View {
    @Environment(AppEnvironment.self) private var environment
    var model: HospitalWorkspaceModel

    var body: some View {
        HospitalWorkspaceScreen(model: model, title: "AI ops", largeTitle: false) { workspace in
            MCAiDisclaimer()

            MCSectionHeader(
                eyebrow: "Facility ops",
                title: "Ops co-pilot",
                subtitle: "Turns capacity, grants, and emergency claims into an admin briefing — no clinical chart access."
            )

            MCCard {
                VStack(alignment: .leading, spacing: 14) {
                    Text(workspace.facility.name)
                        .font(MCTypography.headline)
                    Text("\(workspace.facility.code) · \(workspace.stats.avgOccupancy)% occupancy · \(workspace.stats.emergencyClaims) open ER windows")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                    MCButton(
                        title: model.isGeneratingBrief ? "Please wait…" : "Generate ops brief",
                        systemImage: "sparkles",
                        isLoading: model.isGeneratingBrief
                    ) {
                        Task { await model.generateBrief(using: environment) }
                    }
                }
            }

            if let briefError = model.briefError {
                MCErrorBanner(
                    message: briefError,
                    retryTitle: "Try again",
                    retry: { Task { await model.generateBrief(using: environment) } }
                )
            }

            if model.isGeneratingBrief && model.brief == nil {
                MCCard {
                    VStack(spacing: 10) {
                        ProgressView()
                        Text("Analyzing facility metrics…")
                            .font(MCTypography.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                }
            } else if let brief = model.brief {
                briefCard(brief)
            } else {
                MCEmptyState(
                    title: "No brief yet",
                    message: "Generate a live AI operations brief for \(workspace.facility.name). Hospital admins cannot decrypt records.",
                    systemImage: "sparkles",
                    accent: MCPalette.accentLight
                )
            }
        }
    }

    private func briefCard(_ brief: FacilityOpsBrief) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            MCCard {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(brief.headline)
                            .font(MCTypography.title3)
                        Spacer(minLength: 8)
                        MCBadge(
                            title: model.briefAIConfigured ? "Mistral" : "Demo",
                            tone: model.briefAIConfigured ? .info : .warning
                        )
                    }
                    Text(brief.capacity)
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            briefSection(title: "Risk watch", items: brief.riskWatch, danger: true)
            briefSection(title: "Action items", items: brief.actionItems, danger: false)

            MCCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Compliance notes")
                        .font(MCTypography.headline)
                    Text(brief.complianceNotes)
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Model: \(brief.model) · \(HospitalTime.relative(brief.generatedAt))")
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func briefSection(title: String, items: [String], danger: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(MCTypography.headline)
            if items.isEmpty {
                Text("None.")
                    .font(MCTypography.footnote)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    Text(item)
                        .font(MCTypography.footnote)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            danger
                                ? Color(hex: 0xF43F5E).opacity(0.08)
                                : Color.primary.opacity(0.04),
                            in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                                .strokeBorder(
                                    danger ? Color(hex: 0xF43F5E).opacity(0.22) : Color.primary.opacity(0.06),
                                    lineWidth: 1
                                )
                        }
                }
            }
        }
    }
}
