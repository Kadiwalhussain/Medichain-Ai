import SwiftUI

struct MCEmptyState: View {
    var title: String
    var message: String
    var systemImage: String
    var accent: Color = MCPalette.primaryLight
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 16) {
            illustration
            VStack(spacing: 6) {
                Text(title)
                    .font(MCTypography.title3)
                    .multilineTextAlignment(.center)
                Text(message)
                    .font(MCTypography.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            if let actionTitle, let action {
                MCButton(title: actionTitle, kind: .outline, isFullWidth: false, action: action)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .overlay {
            RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous)
                .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [6, 5]))
                .foregroundStyle(accent.opacity(0.28))
        }
        .background(
            RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous)
                .fill(accent.opacity(0.04))
        )
        .accessibilityElement(children: .contain)
    }

    private var illustration: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [accent.opacity(0.22), MCPalette.accentLight.opacity(0.16)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 72, height: 72)
            Image(systemName: systemImage)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: accent.opacity(0.4), radius: 8, y: 2)
        }
        .accessibilityHidden(true)
    }
}

struct MCSkeleton: View {
    var height: CGFloat = 16
    var cornerRadius: CGFloat = 8

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Color.primary.opacity(pulse ? 0.06 : 0.12))
            .frame(height: height)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
            .accessibilityHidden(true)
    }
}

struct MCAiDisclaimer: View {
    var compact: Bool = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Color(hex: 0xD97706))
                .font(compact ? .caption : .subheadline)
                .accessibilityHidden(true)
            Text(Copy.aiDisclaimer)
                .font(compact ? MCTypography.caption : MCTypography.footnote)
                .fontWeight(.medium)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(compact ? 10 : 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: 0xF59E0B).opacity(0.12), in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                .strokeBorder(Color(hex: 0xF59E0B).opacity(0.4), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Medical AI disclaimer")
        .accessibilityValue(Copy.aiDisclaimer)
    }
}
