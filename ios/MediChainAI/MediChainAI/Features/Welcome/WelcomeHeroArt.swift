import SwiftUI

/// Care-network card cloned from `components/landing/hero.tsx` (not a stock SF Symbol collage).
struct WelcomeHeroArt: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var nodeDiameter: CGFloat = 36
    @ScaledMetric(relativeTo: .caption) private var artHeight: CGFloat = 168
    @State private var pulse = false

    var body: some View {
        VStack(spacing: 10) {
            card
            Text("Hospitals, labs, and doctors connect only when you say yes")
                .font(MCTypography.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "Your care network. Patient vault in the center, doctor and hospital connect only with permission. AES-256-GCM on device, CID on IPFS."
        )
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Your care network")
                    .font(MCTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(MCPalette.accentLight)
                        .frame(width: 7, height: 7)
                        .scaleEffect(pulse ? 1.25 : 1)
                        .opacity(pulse ? 1 : 0.65)
                    Text("ACTIVE")
                        .font(MCTypography.caption2)
                        .fontWeight(.semibold)
                        .tracking(0.6)
                        .foregroundStyle(colorScheme == .dark ? Color(hex: 0x5EEAD4) : Color(hex: 0x0F766E))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    MCPalette.accentLight.opacity(0.14),
                    in: Capsule()
                )
            }

            ZStack {
                connections
                nodes
            }
            .frame(height: artHeight)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                LinearGradient(
                    colors: colorScheme == .dark
                        ? [Color(hsl: 222, s: 40, l: 8), Color(hsl: 222, s: 47, l: 5)]
                        : [Color(hex: 0xF8FAFC), Color(hex: 0xEEF5FF)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )

            HStack(spacing: 8) {
                cryptoChip("AES-256-GCM")
                cryptoChip("IPFS CID")
                cryptoChip("Hybrid audit")
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            MCPalette.primaryLight.opacity(0.35),
                            MCPalette.accentLight.opacity(0.22)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        }
    }

    private var connections: some View {
        Canvas { context, size in
            let patient = CGPoint(x: size.width * 0.5, y: size.height * 0.58)
            let doctor = CGPoint(x: size.width * 0.18, y: size.height * 0.22)
            let hospital = CGPoint(x: size.width * 0.82, y: size.height * 0.22)
            let lab = CGPoint(x: size.width * 0.5, y: size.height * 0.12)
            var path = Path()
            path.move(to: patient)
            path.addLine(to: doctor)
            path.move(to: patient)
            path.addLine(to: hospital)
            path.move(to: patient)
            path.addLine(to: lab)
            context.stroke(
                path,
                with: .color(MCPalette.primaryLight.opacity(0.35)),
                style: StrokeStyle(lineWidth: 1.5, dash: reduceMotion ? [] : [4, 4])
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var nodes: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            node("person.fill", title: "You", tint: MCPalette.primaryLight)
                .position(x: w * 0.5, y: h * 0.58)
            node("stethoscope", title: "Doctor", tint: MCPalette.accentLight)
                .position(x: w * 0.18, y: h * 0.22)
            node("building.2.fill", title: "Hospital", tint: MCPalette.medical(600))
                .position(x: w * 0.82, y: h * 0.22)
            node("flask.fill", title: "Lab", tint: Color(hex: 0x7C3AED))
                .position(x: w * 0.5, y: h * 0.12)
        }
    }

    private func node(_ systemImage: String, title: String, tint: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: systemImage)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: nodeDiameter, height: nodeDiameter)
                .background(
                    LinearGradient(
                        colors: [tint, tint.opacity(0.75)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: Circle()
                )
                .shadow(color: tint.opacity(0.35), radius: 8, y: 2)
            Text(title)
                .font(MCTypography.caption2)
                .fontWeight(.semibold)
        }
        .accessibilityHidden(true)
    }

    private func cryptoChip(_ title: String) -> some View {
        Text(title)
            .font(MCTypography.caption2)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(MCPalette.primaryLight)
            .background(MCPalette.primaryLight.opacity(0.1), in: Capsule())
    }
}

/// Dual-row chain ticker from `components/landing/chain-ticker.tsx`.
struct WelcomeChainTicker: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .caption) private var rowHeight: CGFloat = 28

    private static let rows = [
        [
            "0x7f3a…c91e · GRANT",
            "block #18,442,901",
            "CID bafy…k2m9 pinned",
            "EMERGENCY claim 3600s",
            "AES-GCM wrap · RECORD_KEK",
            "audit: VIEW · doctor"
        ],
        [
            "0x2b11…a04d · REVOKE",
            "ipfsCidHash 0x9e…",
            "Pixtral OCR · lab panel",
            "hasAccess → true",
            "polygon Amoy · confirmed",
            "patient vault · sealed"
        ]
    ]

    var body: some View {
        VStack(spacing: 0) {
            if reduceMotion {
                staticRow(Self.rows[0].prefix(3))
                staticRow(Self.rows[1].prefix(3))
            } else {
                marquee(Self.rows[0], reverse: false, duration: 28)
                marquee(Self.rows[1], reverse: true, duration: 34)
            }
        }
        .padding(.vertical, 6)
        .background(colorScheme == .dark ? Color.black.opacity(0.35) : MCPalette.medical950.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Chain activity. Grants, CID pins, and emergency claims are logged.")
    }

    private func staticRow(_ items: ArraySlice<String>) -> some View {
        HStack(spacing: 12) {
            ForEach(Array(items), id: \.self) { item in
                tickerItem(item)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func marquee(_ items: [String], reverse: Bool, duration: Double) -> some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { timeline in
            let cycle = duration
            let t = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycle) / cycle
            let offset = reverse ? t : (1 - t)
            HStack(spacing: 20) {
                ForEach(0..<2, id: \.self) { _ in
                    HStack(spacing: 20) {
                        ForEach(items, id: \.self) { item in
                            tickerItem(item)
                        }
                    }
                }
            }
            .offset(x: -offset * 280)
            .padding(.vertical, 6)
        }
        .frame(minHeight: rowHeight)
        .clipped()
    }

    private func tickerItem(_ text: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(MCPalette.accentLight.opacity(0.85))
                .frame(width: 4, height: 4)
            Text(text)
                .font(MCTypography.addressMono)
                .foregroundStyle(Color.white.opacity(0.62))
        }
    }
}

struct WelcomeHonestyCard: View {
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lock.shield.fill")
                .foregroundStyle(MCPalette.primaryLight)
                .accessibilityHidden(true)
            Text(Copy.prototypeHonesty)
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            MCPalette.primaryLight.opacity(0.08),
            in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                .strokeBorder(MCPalette.primaryLight.opacity(0.18), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Copy.prototypeHonesty)
    }
}
