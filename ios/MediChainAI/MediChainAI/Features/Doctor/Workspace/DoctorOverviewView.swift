import SwiftUI

struct DoctorOverviewView: View {
    @Environment(AppEnvironment.self) private var environment
    @Bindable var model: DoctorWorkspaceViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                if let errorMessage = model.errorMessage, model.workspace == nil {
                    MCErrorBanner(
                        message: errorMessage,
                        retryTitle: "Try again",
                        retry: { Task { await model.load(environment) } }
                    )
                } else if model.isLoading {
                    skeletons
                } else {
                    cards
                    patientsPreview
                    activityPreview
                }
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Overview")
        .navigationBarTitleDisplayMode(.large)
        .toolbar { AppearanceMenu() }
        .refreshable { await model.load(environment) }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Welcome back, \(firstName)")
                .font(MCTypography.title2)
            Text(subtitle)
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
            CacheFreshnessLabel(fetchedAt: model.cachedAt, now: environment.clock.now)
        }
    }

    private var firstName: String {
        let raw = model.doctor?.name ?? environment.session.user?.name ?? "Doctor"
        let stripped = raw.replacingOccurrences(of: "Dr. ", with: "")
        return stripped.split(separator: " ").first.map(String.init) ?? "Doctor"
    }

    private var subtitle: String {
        let specialty = model.doctor?.specialty ?? "Clinician workspace"
        return "\(specialty) · Patient-granted access only · Emergency never adds files"
    }

    private var cards: some View {
        let stats = model.stats
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            summaryCard(
                title: "Shared patients",
                value: stats.map { "\($0.sharedPatients)" } ?? "—",
                hint: "With active grants",
                icon: "person.2",
                accent: MCPalette.primaryLight
            )
            summaryCard(
                title: "Accessible records",
                value: stats.map { "\($0.recordsAccessible)" } ?? "—",
                hint: "Scoped by consent",
                icon: "lock.doc",
                accent: MCPalette.accentLight
            )
            summaryCard(
                title: "Active grants",
                value: stats.map { "\($0.activeGrants)" } ?? "—",
                hint: "Vault + record scopes",
                icon: "key",
                accent: Color(hex: 0x7C3AED)
            )
            summaryCard(
                title: "Emergency open",
                value: stats.map { "\($0.emergencyClaims)" } ?? "—",
                hint: "Break-glass windows",
                icon: "light.beacon.max",
                accent: Color(hex: 0xE11D48)
            )
            summaryCard(
                title: "Pending reviews",
                value: stats.map { "\($0.pendingReviews)" } ?? "—",
                hint: "Visit prep remaining",
                icon: "checklist",
                accent: Color(hex: 0xD97706)
            )
        }
    }

    private func summaryCard(
        title: String,
        value: String,
        hint: String,
        icon: String,
        accent: Color
    ) -> some View {
        MCCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(title)
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: icon)
                        .foregroundStyle(accent)
                }
                Text(value)
                    .font(MCTypography.title2)
                    .fontWeight(.semibold)
                Text(hint)
                    .font(MCTypography.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var skeletons: some View {
        VStack(spacing: 10) {
            ForEach(0..<6, id: \.self) { _ in
                MCSkeleton(height: 88, cornerRadius: 12)
            }
        }
        .loadingAccessibility("Loading workspace")
    }

    @ViewBuilder
    private var patientsPreview: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Patients with access")
                        .font(MCTypography.headline)
                    Spacer()
                    Text("Live from grants")
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                }
                if model.patients.isEmpty {
                    MCEmptyState(
                        title: "No shared patients",
                        message: "Patients appear here after they grant vault or record access. An ER claim never adds files.",
                        systemImage: "person.2"
                    )
                } else {
                    ForEach(model.patients.prefix(5)) { patient in
                        NavigationLink {
                            DoctorPatientDossierView(patient: patient, model: model)
                        } label: {
                            DoctorPatientRow(patient: patient, now: environment.clock.now)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var activityPreview: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Recent activity")
                    .font(MCTypography.headline)
                if model.activity.isEmpty {
                    MCEmptyState(
                        title: "No activity yet",
                        message: "Grants, views, and emergency claims involving your wallet show here.",
                        systemImage: "clock"
                    )
                } else {
                    ForEach(model.activity.prefix(7)) { item in
                        DoctorActivityRow(item: item, now: environment.clock.now)
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        DoctorOverviewView(model: DoctorWorkspaceViewModel())
    }
    .environment(AppEnvironment(route: .roleShell(.doctor), session: SessionStore(persisting: InMemorySessionStore())))
}
