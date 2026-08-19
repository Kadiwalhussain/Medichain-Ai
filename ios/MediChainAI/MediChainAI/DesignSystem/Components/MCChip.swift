import SwiftUI

struct MCChip: View {
    var title: String
    var systemImage: String?
    var foreground: Color
    var background: Color

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption2.weight(.semibold))
            }
            Text(title)
                .font(MCTypography.caption)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .foregroundStyle(foreground)
        .background(background, in: Capsule())
        .accessibilityLabel(title)
    }
}

struct MCRecordTypeChip: View {
    var type: RecordType
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        MCChip(
            title: type.title,
            systemImage: type.systemImage,
            foreground: type.chipForeground(isDark: colorScheme == .dark),
            background: type.chipBackground(isDark: colorScheme == .dark)
        )
    }
}

struct MCBadge: View {
    var title: String
    var tone: Tone = .neutral
    @Environment(\.colorScheme) private var colorScheme

    enum Tone {
        case neutral, success, warning, danger, info
    }

    var body: some View {
        Text(title)
            .font(MCTypography.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(foreground)
            .background(background, in: Capsule())
            .accessibilityLabel(title)
    }

    private var isDark: Bool { colorScheme == .dark }

    private var foreground: Color {
        switch tone {
        case .neutral: return .secondary
        case .success: return isDark ? Color(hex: 0x5EEAD4) : Color(hex: 0x0F766E)
        case .warning: return isDark ? Color(hex: 0xFCD34D) : Color(hex: 0x92400E)
        case .danger: return isDark ? Color(hex: 0xFECDD3) : Color(hex: 0x9F1239)
        case .info: return isDark ? MCPalette.primaryDark : MCPalette.primaryLight
        }
    }

    private var background: Color {
        switch tone {
        case .neutral: return Color.primary.opacity(0.06)
        case .success: return Color(hex: 0x14B8A6).opacity(isDark ? 0.22 : 0.16)
        case .warning: return Color(hex: 0xF59E0B).opacity(isDark ? 0.24 : 0.18)
        case .danger: return Color(hex: 0xF43F5E).opacity(isDark ? 0.24 : 0.16)
        case .info: return (isDark ? MCPalette.primaryDark : MCPalette.primaryLight).opacity(0.16)
        }
    }
}
