import SwiftUI

@MainActor
@Observable
final class DoctorClinicalBriefViewModel {
    var response: ClinicalBriefResponse?
    var isLoading = false
    var errorMessage: String?

    var brief: ClinicalBrief? { response?.brief }

    func generate(patientId: String, environment: AppEnvironment) async {
        guard environment.path.isSatisfied else {
            errorMessage = "You're offline. Visit prep is disabled until the path is satisfied."
            isLoading = false
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            response = try await environment.api.clinicalBrief(patientId: patientId)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

struct DoctorClinicalBriefView: View {
    var patient: ProviderPatientDTO

    @Environment(AppEnvironment.self) private var environment
    @State private var model = DoctorClinicalBriefViewModel()

    /// First stack child. `MCAiDisclaimer` has no dismiss action.
    static var disclaimer: MCAiDisclaimer { MCAiDisclaimer() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Self.disclaimer
                header
                if model.isLoading {
                    loading
                } else if let errorMessage = model.errorMessage, model.brief == nil {
                    MCErrorBanner(message: errorMessage)
                    MCButton(title: "Retry visit prep", systemImage: "arrow.clockwise", kind: .outline) {
                        Task { await model.generate(patientId: patient.id, environment: environment) }
                    }
                } else if let brief = model.brief {
                    briefBody(brief)
                }
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Visit prep")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if model.brief == nil {
                await model.generate(patientId: patient.id, environment: environment)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(patient.name)
                .font(MCTypography.title3)
            Text("\(patient.records.count) granted records · clinician visit-prep brief")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
            if let configured = model.response?.aiConfigured {
                MCBadge(
                    title: configured ? "Mistral brief" : "Demo brief",
                    tone: configured ? .success : .warning
                )
            }
        }
    }

    private var loading: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("Drafting visit prep…")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
            MCSkeleton(height: 120, cornerRadius: 12)
            MCSkeleton(height: 80, cornerRadius: 12)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private func briefBody(_ brief: ClinicalBrief) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            MCCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text(brief.headline)
                        .font(MCTypography.title3)
                    InsightMarkdown(source: brief.patientSnapshot)
                    Text("Model: \(brief.model) · \(MCFormat.mediumDate(brief.generatedAt))")
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                }
            }
            briefList(title: "Priorities", items: brief.priorities, icon: "checklist")
            briefList(
                title: "Red flags / allergies context",
                items: brief.redFlags,
                icon: "exclamationmark.triangle",
                danger: true
            )
            briefList(title: "Suggested questions", items: brief.suggestedQuestions, icon: "text.bubble")
            MCCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Handoff notes")
                        .font(MCTypography.headline)
                    InsightMarkdown(source: brief.handoffNotes, compact: true)
                }
            }
        }
    }

    private func briefList(title: String, items: [String], icon: String, danger: Bool = false) -> some View {
        MCCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .foregroundStyle(danger ? Color(hex: 0xE11D48) : MCPalette.primaryLight)
                    Text(title)
                        .font(MCTypography.headline)
                }
                if items.isEmpty {
                    Text("None listed.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(danger ? Color(hex: 0xE11D48) : MCPalette.primaryLight)
                                .frame(width: 6, height: 6)
                                .padding(.top, 6)
                            Text(item)
                                .font(MCTypography.callout)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        DoctorClinicalBriefView(
            patient: ProviderPatientDTO(
                id: "p1",
                name: "Ayesha Khan",
                email: "patient@demo.medichain",
                walletAddress: nil,
                grants: [],
                records: [],
                insights: [],
                criticalInfo: nil,
                emergencyClaim: nil,
                lastActivityAt: nil
            )
        )
    }
    .environment(AppEnvironment(route: .roleShell(.doctor), session: SessionStore(persisting: InMemorySessionStore())))
}
