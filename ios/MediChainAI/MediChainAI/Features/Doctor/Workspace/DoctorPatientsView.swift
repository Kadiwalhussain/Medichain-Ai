import SwiftUI

struct DoctorPatientsView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var model = DoctorWorkspaceViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                content
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Shared patients")
        .navigationBarTitleDisplayMode(.large)
        .refreshable { await model.load(environment) }
        .task(id: environment.path.isSatisfied) {
            await model.load(environment)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Emergency-active patients appear first. Decrypt only records in the current grant scope.")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
            CacheFreshnessLabel(fetchedAt: model.cachedAt, now: environment.clock.now)
        }
    }

    @ViewBuilder
    private var content: some View {
        if model.isLoading {
            VStack(spacing: 10) {
                ForEach(0..<4, id: \.self) { _ in
                    MCSkeleton(height: 88, cornerRadius: 12)
                }
            }
        } else if let errorMessage = model.errorMessage, model.patients.isEmpty {
            MCErrorBanner(message: errorMessage)
        } else if model.patients.isEmpty {
            MCEmptyState(
                title: "No shared patients",
                message: "Ask a patient to grant vault or record access. Scanning an emergency QR does not add vault files.",
                systemImage: "person.2"
            )
        } else {
            LazyVStack(spacing: 10) {
                ForEach(model.patients) { patient in
                    NavigationLink {
                        DoctorPatientDossierView(patient: patient)
                    } label: {
                        DoctorPatientRow(patient: patient, now: environment.clock.now, showsEmail: true)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct DoctorPatientRow: View {
    var patient: ProviderPatientDTO
    var now: Date
    var showsEmail: Bool = false

    var body: some View {
        MCCard {
            HStack(alignment: .top, spacing: 12) {
                avatar
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(patient.name)
                            .font(MCTypography.headline)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 8)
                        if patient.hasActiveEmergency {
                            MCBadge(title: "ER access", tone: .danger)
                        }
                        if patient.hasActiveVault {
                            MCBadge(title: "Vault", tone: .info)
                        }
                    }
                    if showsEmail {
                        Text(patient.email)
                            .font(MCTypography.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text(metaLine)
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var avatar: some View {
        Text(patient.initials)
            .font(MCTypography.caption)
            .fontWeight(.bold)
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .background(
                LinearGradient(
                    colors: [MCPalette.primaryLight, Color(hex: 0x38BDF8)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: Circle()
            )
            .accessibilityHidden(true)
    }

    private var metaLine: String {
        var parts = [
            "\(patient.records.count) records",
            "\(patient.insights.count) AI insights",
            "\(patient.activeGrantCount) active scopes"
        ]
        if let last = patient.lastActivityAt {
            parts.append(MCFormat.relative(last, now: now))
        }
        return parts.joined(separator: " · ")
    }

    private var accessibilityText: String {
        var bits = [patient.name]
        if patient.hasActiveEmergency { bits.append("emergency access") }
        if patient.hasActiveVault { bits.append("vault-wide grant") }
        bits.append("\(patient.records.count) records")
        return bits.joined(separator: ", ")
    }
}

#Preview {
    NavigationStack {
        DoctorPatientsView()
    }
    .environment(AppEnvironment(route: .roleShell(.doctor), session: SessionStore(persisting: InMemorySessionStore())))
}
