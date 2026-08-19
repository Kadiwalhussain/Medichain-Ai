import SwiftUI

struct DoctorPatientDossierView: View {
    var patient: ProviderPatientDTO

    @Environment(AppEnvironment.self) private var environment
    @State private var model = DoctorWorkspaceViewModel()

    private var current: ProviderPatientDTO {
        model.patient(id: patient.id) ?? patient
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                identity
                grants
                emergencyCard
                records
                insights
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle(current.name)
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await model.load(environment) }
        .task(id: environment.path.isSatisfied) {
            await model.load(environment)
        }
    }

    private var identity: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(current.name)
                            .font(MCTypography.title3)
                        Text(current.email)
                            .font(MCTypography.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    NavigationLink {
                        DoctorClinicalBriefView(patient: current)
                    } label: {
                        Label("AI visit prep", systemImage: "sparkles")
                            .font(MCTypography.caption)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(MCPalette.primaryLight)
                    .disabled(!environment.path.isSatisfied)
                    .accessibilityLabel("Generate AI visit prep")
                }
                if let wallet = current.walletAddress, !wallet.isEmpty {
                    AddressMono(address: wallet)
                }
                HStack(spacing: 8) {
                    if current.hasActiveEmergency {
                        MCBadge(title: "ER access", tone: .danger)
                    }
                    if current.hasActiveVault {
                        MCBadge(title: "Vault-wide", tone: .info)
                    }
                    MCBadge(title: "\(current.records.count) records", tone: .neutral)
                }
            }
        }
    }

    private var grants: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Grants")
                    .font(MCTypography.headline)
                if current.grants.isEmpty {
                    Text("No grant history for this patient.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(current.sortedGrants.enumerated()), id: \.offset) { _, grant in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: grant.scope == .emergency ? "light.beacon.max" : "key")
                                .foregroundStyle(grant.active ? MCPalette.primaryLight : Color.secondary)
                                .frame(width: 18)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(grant.scopeTitle)
                                    .font(MCTypography.callout)
                                Text(MCFormat.mediumDate(grant.createdAt))
                                    .font(MCTypography.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            MCBadge(
                                title: grant.active ? "Active" : "Revoked",
                                tone: grant.active ? .success : .neutral
                            )
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var emergencyCard: some View {
        if current.hasActiveEmergency, let info = current.criticalInfo {
            MCCard {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(Color(hex: 0xE11D48))
                        Text("Emergency critical card")
                            .font(MCTypography.headline)
                            .foregroundStyle(Color(hex: 0x9F1239))
                    }
                    Text(EmergencyCopy.criticalOnly)
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                    infoRow("Blood", info.bloodGroup)
                    infoRow("Allergies", info.allergies)
                    infoRow("Conditions", info.chronicConditions)
                    infoRow("Meds", info.currentMedications)
                    if let contact = info.emergencyContact, !contact.isEmpty {
                        infoRow("Contact", contact)
                    }
                    if let expires = current.emergencyClaim?.expiresAt {
                        Text("Expires \(expires.formatted(date: .abbreviated, time: .shortened))")
                            .font(MCTypography.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                    .strokeBorder(Color(hex: 0xE11D48).opacity(0.35), lineWidth: 1)
            }
        }
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(MCTypography.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(MCTypography.callout)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var records: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Shared records")
                    .font(MCTypography.headline)
                Text("Decrypt uses the same access check as the vault. Emergency never adds files.")
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
                if current.records.isEmpty {
                    Text("No records in current active scope.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(current.records) { record in
                        NavigationLink {
                            DoctorGrantedRecordView(preview: record)
                        } label: {
                            DoctorGrantedRecordRow(record: record, now: environment.clock.now)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var insights: some View {
        Group {
            if !current.insights.isEmpty {
                MCCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Patient AI insights")
                            .font(MCTypography.headline)
                        Text("Educational summaries the patient already generated. Follow-up chat is owner-scoped.")
                            .font(MCTypography.caption)
                            .foregroundStyle(.secondary)
                        ForEach(current.insights) { insight in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(insight.recordTitle)
                                    .font(MCTypography.headline)
                                Text(AnalyzeInput.previewSummary(insight.summary))
                                    .font(MCTypography.footnote)
                                    .foregroundStyle(.secondary)
                                HStack(spacing: 8) {
                                    MCBadge(
                                        title: "\(insight.flaggedCount) flagged",
                                        tone: insight.flaggedCount > 0 ? .warning : .neutral
                                    )
                                    Text(insight.model)
                                        .font(MCTypography.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                Color(hex: 0x7C3AED).opacity(0.06),
                                in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                            )
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("\(insight.recordTitle), \(insight.flaggedCount) flagged")
                        }
                    }
                }
            }
        }
    }
}

struct DoctorGrantedRecordRow: View {
    var record: ProviderRecordDTO
    var now: Date

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            MCRecordTypeChip(type: record.recordType)
            VStack(alignment: .leading, spacing: 4) {
                Text(record.title)
                    .font(MCTypography.headline)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                if let summary = record.summary, !summary.isEmpty {
                    Text(AnalyzeInput.previewSummary(summary, limit: 90))
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Text("\(record.facility ?? "Patient vault") · \(MCFormat.relative(record.createdAt, now: now))")
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(record.title), \(record.recordType.title)")
    }
}

#Preview {
    NavigationStack {
        DoctorPatientDossierView(
            patient: ProviderPatientDTO(
                id: "p1",
                name: "Ayesha Khan",
                email: "patient@demo.medichain",
                walletAddress: "0x1111111111111111111111111111111111111111",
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
