import SwiftUI

struct HospitalNetworkView: View {
    var model: HospitalWorkspaceModel

    var body: some View {
        HospitalWorkspaceScreen(model: model, title: "Network") { workspace in
            MCSectionHeader(
                eyebrow: "Network patients",
                title: "Registered vaults",
                subtitle: "Admins see aggregates — never plaintext clinical files. Blood group and conditions show only when the emergency card is published."
            )

            if workspace.recentPatients.isEmpty {
                MCEmptyState(
                    title: "No network patients",
                    message: "Patient vaults in this network appear here as metadata only.",
                    systemImage: "person.3"
                )
            } else {
                ForEach(workspace.recentPatients) { patient in
                    patientCard(patient)
                }
            }
        }
    }

    private func patientCard(_ patient: HospitalPatient) -> some View {
        let blood = HospitalPublishedPHI.bloodGroup(for: patient)
        let conditions = HospitalPublishedPHI.conditions(for: patient)

        return MCCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(patient.name)
                            .font(MCTypography.headline)
                        Text(patient.email)
                            .font(MCTypography.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    if patient.emergencyPublished {
                        MCChip(
                            title: "Published",
                            systemImage: "checkmark.shield.fill",
                            foreground: Color(hex: 0x0F766E),
                            background: Color(hex: 0x14B8A6).opacity(0.16)
                        )
                    } else {
                        MCBadge(title: "ER card hidden", tone: .neutral)
                    }
                }

                if let wallet = patient.walletAddress, !wallet.isEmpty {
                    AddressMono(address: wallet)
                }

                HStack(spacing: 8) {
                    metaChip("\(patient.records) records")
                    metaChip("\(patient.insights) AI")
                }

                HStack(alignment: .top, spacing: 16) {
                    labeledValue("Blood", blood)
                    labeledValue("Conditions", conditions)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel(patient, blood: blood, conditions: conditions))
    }

    private func metaChip(_ title: String) -> some View {
        Text(title)
            .font(MCTypography.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Color.primary.opacity(0.06),
                in: Capsule()
            )
    }

    private func labeledValue(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(MCTypography.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .tracking(0.5)
            Text(value)
                .font(MCTypography.footnote)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func accessibilityLabel(
        _ patient: HospitalPatient,
        blood: String,
        conditions: String
    ) -> String {
        if patient.emergencyPublished {
            return "\(patient.name), \(patient.records) records, blood \(blood), conditions \(conditions), emergency card published"
        }
        return "\(patient.name), \(patient.records) records, emergency card unpublished, blood and conditions hidden"
    }
}
