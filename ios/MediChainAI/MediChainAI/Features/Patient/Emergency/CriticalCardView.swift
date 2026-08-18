import SwiftUI

struct CriticalCardView: View {
    var critical: CriticalSubset
    var expiresAt: Date?
    var patientName: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "light.beacon.max.fill")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color(hex: 0xFB7185))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Emergency view")
                        .font(MCTypography.caption)
                        .tracking(0.8)
                        .foregroundStyle(Color(hex: 0xFB7185))
                    Text(patientName.map { "\($0)’s critical card" } ?? "Critical card")
                        .font(MCTypography.title3)
                        .foregroundStyle(.white)
                }
            }

            Text(EmergencyCopy.criticalOnly)
                .font(MCTypography.footnote)
                .foregroundStyle(Color(hex: 0xFDE68A))
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    Color(hex: 0xF59E0B).opacity(0.16),
                    in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                        .strokeBorder(Color(hex: 0xF59E0B).opacity(0.45), lineWidth: 1)
                }

            if let expiresAt {
                Text("Access expires \(expiresAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(MCTypography.footnote)
                    .foregroundStyle(Color(hex: 0xA1A1AA))
            }

            criticalBlock(label: "Blood group", value: critical.bloodGroup, huge: true)
            criticalBlock(label: "Allergies", value: critical.allergies)
            criticalBlock(label: "Chronic conditions", value: critical.chronicConditions)
            criticalBlock(label: "Current medications", value: critical.currentMedications)
            if let contact = critical.emergencyContact, !contact.isEmpty {
                criticalBlock(label: "Emergency contact", value: contact)
            }
            if let notes = critical.notes, !notes.isEmpty {
                criticalBlock(label: "Notes", value: notes)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(hex: 0x09090B),
            in: RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous)
                .strokeBorder(Color(hex: 0xE11D48).opacity(0.45), lineWidth: 1.5)
        }
        .accessibilityElement(children: .contain)
    }

    private func criticalBlock(label: String, value: String, huge: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(MCTypography.caption)
                .tracking(1.1)
                .foregroundStyle(Color(hex: 0xFB7185))
            Text(value)
                .font(huge ? MCTypography.display(40, weight: .bold) : MCTypography.title2)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(hex: 0x18181B),
            in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label), \(value)")
    }
}

struct EmergencyTeaserCard: View {
    var teaser: EmergencyTeaser
    var message: String?
    var allowsClaim: Bool

    var body: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Emergency token")
                        .font(MCTypography.headline)
                    Spacer()
                    MCBadge(
                        title: teaser.criticalPublished ? "Published" : "Unpublished",
                        tone: teaser.criticalPublished ? .danger : .warning
                    )
                }
                Text("\(teaser.patientName)’s critical card")
                    .font(MCTypography.title3)
                AddressMono(address: teaser.patientWallet, truncate: true)
                if !teaser.criticalPublished {
                    Text(EmergencyCopy.unpublished)
                        .font(MCTypography.footnote)
                        .foregroundStyle(Color(hex: 0xE11D48))
                }
                if let message {
                    Text(message)
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                }
                if !allowsClaim {
                    Text(EmergencyCopy.criticalOnly)
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
