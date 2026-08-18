import SwiftUI

struct HospitalPoliciesView: View {
    var model: HospitalWorkspaceModel

    var body: some View {
        HospitalWorkspaceScreen(model: model, title: "Policies") { workspace in
            MCSectionHeader(
                eyebrow: "Access policies",
                title: workspace.facility.name,
                subtitle: "Facility rules for grants, break-glass, and admin visibility. This role has no emergency claim sheet."
            )

            if workspace.policies.isEmpty {
                MCEmptyState(
                    title: "No policies",
                    message: "Access policies for this facility will appear here.",
                    systemImage: "checkmark.shield"
                )
            } else {
                ForEach(workspace.policies) { policy in
                    MCCard {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top) {
                                Text(policy.title)
                                    .font(MCTypography.headline)
                                Spacer(minLength: 8)
                                MCBadge(
                                    title: policy.status.capitalized,
                                    tone: HospitalPolicyChrome.badgeTone(for: policy.status)
                                )
                            }
                            Text(policy.detail)
                                .font(MCTypography.footnote)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }

            MCCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Recent audit feed")
                        .font(MCTypography.headline)
                    Text("Network-wide event mirror. Metadata only.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)

                    if workspace.recentAudit.isEmpty {
                        Text("No recent events.")
                            .font(MCTypography.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(workspace.recentAudit.prefix(25)) { row in
                            auditRow(row)
                        }
                    }
                }
            }
        }
    }

    private func auditRow(_ row: HospitalAuditRow) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                MCBadge(title: row.eventType, tone: .info)
                Spacer()
                Text(HospitalTime.relative(row.createdAt))
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
            }
            Text(row.meta?.isEmpty == false ? (row.meta ?? "—") : "—")
                .font(MCTypography.footnote)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                AddressMono(address: row.actorWallet)
                if row.patientWallet != row.actorWallet {
                    AddressMono(address: row.patientWallet)
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.primary.opacity(0.04),
            in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
        )
        .accessibilityElement(children: .combine)
    }
}
