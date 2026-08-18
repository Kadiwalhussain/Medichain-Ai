import SwiftUI

struct HospitalCapacityView: View {
    @Environment(AppEnvironment.self) private var environment
    var model: HospitalWorkspaceModel
    var openAIOps: () -> Void

    var body: some View {
        HospitalWorkspaceScreen(model: model, title: "Capacity") { workspace in
            MCSectionHeader(
                eyebrow: workspace.facility.code,
                title: workspace.facility.name,
                subtitle: "\(workspace.facility.region) · \(workspace.facility.network) · Metadata-only admin view"
            )

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                HospitalMetricCard(
                    label: "Network patients",
                    value: "\(workspace.stats.patients)",
                    hint: "Registered vaults",
                    systemImage: "person.3"
                )
                HospitalMetricCard(
                    label: "Linked providers",
                    value: "\(workspace.stats.providers)",
                    hint: "Doctors on MediChain",
                    systemImage: "stethoscope",
                    tint: MCPalette.accentLight
                )
                HospitalMetricCard(
                    label: "Encrypted records",
                    value: "\(workspace.stats.records)",
                    hint: "Ciphertext metadata only",
                    systemImage: "lock.doc",
                    tint: Color(hex: 0x8B5CF6)
                )
                HospitalMetricCard(
                    label: "Avg occupancy",
                    value: "\(workspace.stats.avgOccupancy)%",
                    hint: "\(workspace.facility.beds) staffed beds",
                    systemImage: "waveform.path.ecg",
                    tint: Color(hex: 0xD97706)
                )
            }

            MCCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Department capacity")
                                .font(MCTypography.headline)
                            Text("Operational snapshot for \(workspace.facility.name)")
                                .font(MCTypography.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                        Button(action: openAIOps) {
                            Label("AI ops", systemImage: "sparkles")
                                .font(MCTypography.caption)
                        }
                        .accessibilityHint("Opens the facility-ops brief")
                    }

                    if workspace.departments.isEmpty {
                        Text("No department snapshot for this facility.")
                            .font(MCTypography.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(workspace.departments, id: \.name) { department in
                            departmentRow(department)
                        }
                    }
                }
            }

            MCCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Live emergency claims")
                        .font(MCTypography.headline)
                    Text("Break-glass windows across the network. This role cannot claim access.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                    if workspace.emergencyClaims.isEmpty {
                        Text("No claims logged.")
                            .font(MCTypography.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(workspace.emergencyClaims.prefix(6)) { claim in
                            claimRow(claim)
                        }
                    }
                }
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                HospitalMetricCard(
                    label: "Active grants",
                    value: "\(workspace.stats.activeGrants)",
                    hint: "Patient → provider permissions",
                    systemImage: "key"
                )
                HospitalMetricCard(
                    label: "AI insights",
                    value: "\(workspace.stats.aiInsights)",
                    hint: "Patient-owned summaries",
                    systemImage: "brain.head.profile",
                    tint: Color(hex: 0x8B5CF6)
                )
                HospitalMetricCard(
                    label: "Open ER windows",
                    value: "\(workspace.stats.emergencyClaims)",
                    hint: "Time-boxed break-glass",
                    systemImage: "light.beacon.max",
                    tint: Color(hex: 0xE11D48)
                )
                HospitalMetricCard(
                    label: "Staffed beds",
                    value: "\(workspace.facility.beds)",
                    hint: workspace.facility.adminEmail ?? workspace.facility.network,
                    systemImage: "bed.double",
                    tint: MCPalette.accentLight
                )
            }
        }
    }

    private func departmentRow(_ department: HospitalDepartment) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(department.name)
                    .font(MCTypography.headline)
                Spacer()
                Text(departmentMeta(department))
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
            }
            HospitalOccupancyBar(occupancy: department.occupancy)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(department.name), \(Int((department.occupancy * 100).rounded())) percent occupied, \(department.staff) staff"
        )
    }

    private func departmentMeta(_ department: HospitalDepartment) -> String {
        let percent = Int((department.occupancy * 100).rounded())
        var parts = ["\(percent)%", "\(department.staff) staff"]
        if department.beds > 0 {
            parts.append("\(department.beds) beds")
        }
        return parts.joined(separator: " · ")
    }

    private func claimRow(_ claim: HospitalEmergencyClaim) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "light.beacon.max.fill")
                .foregroundStyle(claim.active ? Color(hex: 0xE11D48) : Color.secondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(claim.providerName)
                        .font(MCTypography.headline)
                    Spacer()
                    MCBadge(
                        title: claim.active ? "Active" : "Expired",
                        tone: claim.active ? .danger : .neutral
                    )
                }
                AddressMono(address: claim.patientWallet)
                Text("\(HospitalTime.duration(claim.durationSeconds)) window · \(HospitalTime.relative(claim.createdAt))")
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            claim.active
                ? Color(hex: 0xF43F5E).opacity(0.10)
                : Color.primary.opacity(0.04),
            in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                .strokeBorder(
                    claim.active ? Color(hex: 0xF43F5E).opacity(0.28) : Color.primary.opacity(0.06),
                    lineWidth: 1
                )
        }
        .accessibilityElement(children: .combine)
    }
}
