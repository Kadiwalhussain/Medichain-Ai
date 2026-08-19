import SwiftUI

enum MCButtonKind {
    case primary
    case accent
    case outline
    case ghost
    case destructive
}

struct MCButton: View {
    var title: String
    var systemImage: String?
    var kind: MCButtonKind = .primary
    var isFullWidth: Bool = true
    var isLoading: Bool = false
    var action: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .tint(foreground)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.body.weight(.semibold))
                }
                Text(isLoading ? "Please wait…" : title)
                    .font(MCTypography.body(16, weight: .semibold))
            }
            .frame(maxWidth: isFullWidth ? .infinity : nil)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(background)
            .foregroundStyle(foreground)
            .clipShape(RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous))
            .overlay {
                if kind == .outline {
                    RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                        .strokeBorder(theme.border, lineWidth: 1)
                }
            }
            .shadow(color: glow, radius: kind == .primary || kind == .accent ? 12 : 0, y: 4)
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
        .opacity(isEnabled && !isLoading ? 1 : 0.45)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(isLoading ? "Please wait" : title)
    }

    private var theme: MCTheme { .resolve(colorScheme) }

    private var background: some ShapeStyle {
        switch kind {
        case .primary:
            return AnyShapeStyle(theme.primary)
        case .accent:
            return AnyShapeStyle(theme.accent)
        case .outline, .ghost:
            return AnyShapeStyle(Color.clear)
        case .destructive:
            return AnyShapeStyle(theme.destructive)
        }
    }

    private var foreground: Color {
        switch kind {
        case .primary, .accent, .destructive:
            return .white
        case .outline, .ghost:
            return theme.foreground
        }
    }

    private var glow: Color {
        switch kind {
        case .primary: return theme.primary.opacity(0.28)
        case .accent: return theme.accent.opacity(0.28)
        default: return .clear
        }
    }
}
