import SwiftUI

struct MCScreenBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var orbit: Double = 0

    var body: some View {
        let theme = MCTheme.resolve(colorScheme)
        ZStack {
            theme.background
            if !reduceMotion {
                mesh
                    .blur(radius: 60)
                    .opacity(colorScheme == .dark ? 0.55 : 0.7)
            } else {
                staticWash
            }
        }
        .ignoresSafeArea()
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.linear(duration: 28).repeatForever(autoreverses: false)) {
                orbit = 360
            }
        }
    }

    private var mesh: some View {
        GeometryReader { geo in
            ZStack {
                Circle()
                    .fill(MCPalette.primaryLight.opacity(0.28))
                    .frame(width: geo.size.width * 0.85)
                    .offset(x: -geo.size.width * 0.28, y: -geo.size.height * 0.32)
                    .rotationEffect(.degrees(orbit))
                Circle()
                    .fill(MCPalette.accentLight.opacity(0.22))
                    .frame(width: geo.size.width * 0.7)
                    .offset(x: geo.size.width * 0.34, y: geo.size.height * 0.18)
                    .rotationEffect(.degrees(-orbit * 0.6))
                Circle()
                    .fill(MCPalette.medical(300).opacity(0.18))
                    .frame(width: geo.size.width * 0.5)
                    .offset(x: geo.size.width * 0.05, y: geo.size.height * 0.42)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private var staticWash: some View {
        LinearGradient(
            colors: [
                MCPalette.primaryLight.opacity(0.12),
                MCPalette.accentLight.opacity(0.08),
                Color.clear
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct MCPlaceholderScreen: View {
    var title: String
    var message: String
    var systemImage: String
    var accent: Color = MCPalette.primaryLight
    var showsDisclaimer: Bool = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(MCTypography.title2)
                    Text(message)
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if showsDisclaimer {
                    MCAiDisclaimer()
                }
                MCEmptyState(
                    title: "Coming soon",
                    message: "This destination is scaffolded in the role shell. Data, network, and crypto land in later PRs.",
                    systemImage: systemImage,
                    accent: accent
                )
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MCStatTile: View {
    var value: String
    var label: String
    var sublabel: String

    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(MCTypography.display(28, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [MCPalette.primaryLight, MCPalette.accentLight],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
            Text(label)
                .font(MCTypography.caption)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
            Text(sublabel)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous)
                .fill(.ultraThinMaterial)
        }
        .overlay {
            RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}
