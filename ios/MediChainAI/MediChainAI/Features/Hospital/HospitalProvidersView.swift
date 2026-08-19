import SwiftUI

struct HospitalProvidersView: View {
    var model: HospitalWorkspaceModel

    var body: some View {
        HospitalWorkspaceScreen(model: model, title: "Providers") { workspace in
            MCSectionHeader(
                eyebrow: "Staff",
                title: "Linked providers",
                subtitle: "Doctors in the MediChain network with grant and view activity. Hospital cannot decrypt records those providers unlocked."
            )

            if workspace.providers.isEmpty {
                MCEmptyState(
                    title: "No providers linked",
                    message: "Staff appear here after doctors join the network.",
                    systemImage: "stethoscope"
                )
            } else {
                ForEach(workspace.providers) { provider in
                    providerCard(provider)
                }
            }
        }
    }

    private func providerCard(_ provider: HospitalProvider) -> some View {
        MCCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(provider.name)
                            .font(MCTypography.headline)
                        Text(provider.email)
                            .font(MCTypography.footnote)
                            .foregroundStyle(.secondary)
                        Text(provider.specialty)
                            .font(MCTypography.caption)
                            .foregroundStyle(MCPalette.primaryLight)
                    }
                    Spacer(minLength: 8)
                    MCBadge(title: provider.status.capitalized, tone: statusTone(provider.status))
                }

                HStack(spacing: 8) {
                    statTile(value: "\(provider.activeGrants)", label: "Grants")
                    statTile(value: "\(provider.views)", label: "Views")
                }

                if let wallet = provider.walletAddress, !wallet.isEmpty {
                    AddressMono(address: wallet)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(provider.name), \(provider.specialty), \(provider.status), \(provider.activeGrants) grants, \(provider.views) views"
        )
    }

    private func statTile(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(MCTypography.title3)
            Text(label.uppercased())
                .font(MCTypography.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .tracking(0.6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(
            Color.primary.opacity(0.05),
            in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
        )
    }

    private func statusTone(_ status: String) -> MCBadge.Tone {
        switch status.lowercased() {
        case "active": return .success
        case "onboarded": return .info
        default: return .neutral
        }
    }
}
