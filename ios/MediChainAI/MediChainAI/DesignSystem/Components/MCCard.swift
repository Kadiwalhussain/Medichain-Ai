import SwiftUI

struct MCCard<Content: View>: View {
    var padded: Bool = true
    var glass: Bool = true
    @ViewBuilder var content: () -> Content

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        content()
            .padding(padded ? 16 : 0)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                    .fill(theme.card.opacity(glass ? 0.78 : 1))
                    .background {
                        if glass {
                            RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                                .fill(.ultraThinMaterial)
                        }
                    }
            }
            .overlay {
                RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                    .strokeBorder(theme.border.opacity(0.7), lineWidth: 1)
            }
            .shadow(
                color: theme.glassShadow,
                radius: MCMetrics.glassShadowRadius,
                y: MCMetrics.glassShadowY
            )
    }

    private var theme: MCTheme { .resolve(colorScheme) }
}

struct MCSectionHeader: View {
    var eyebrow: String?
    var title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let eyebrow {
                Text(eyebrow.uppercased())
                    .font(MCTypography.caption)
                    .tracking(0.8)
                    .foregroundStyle(MCPalette.primaryLight)
            }
            Text(title)
                .font(MCTypography.title2)
                .foregroundStyle(.primary)
            if let subtitle {
                Text(subtitle)
                    .font(MCTypography.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
