import SwiftUI

enum WelcomeCopy {
    struct Stat: Identifiable {
        var id: String
        var value: String
        var label: String
        var sublabel: String
    }

    static let eyebrow = "Built for patients, doctors & hospitals"
    static let headlineLead = "Your health records."
    static let headlineAccent = "Safe, shared, simple."
    static let body =
        "MediChain keeps your medical files in one private vault. You choose who can see them. Doctors get the history they need — with your permission — and AI helps explain results in plain language."

    static let trustPills = [
        ("lock.fill", "Private & encrypted"),
        ("checkmark.shield.fill", "You approve every share"),
        ("sparkles", "Clear AI summaries")
    ]

    static let stats: [Stat] = [
        .init(id: "owned", value: "100%", label: "Patient-owned records", sublabel: "You decide who gets access"),
        .init(id: "roles", value: "3", label: "Roles supported", sublabel: "Patients · Doctors · Hospitals"),
        .init(id: "audit", value: "100%", label: "Access is logged", sublabel: "See activity anytime"),
        .init(id: "guess", value: "0", label: "Guesswork required", sublabel: "Plain language + clear controls")
    ]

    static let demoHint =
        "Try demo uses bundled fixture accounts — no network required."
}

struct WelcomeView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var showDemoRoles = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    header
                    hero
                    trust
                    actions
                    demoHint
                    stats
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .background(MCScreenBackground())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    AppearanceMenu()
                }
            }
            .sheet(isPresented: $showDemoRoles) {
                DemoRoleSheet { role in
                    showDemoRoles = false
                    environment.enterDemo(role: role)
                }
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
        }
    }

    private var header: some View {
        HStack {
            MCBrandMark(size: 40, showWordmark: true)
            Spacer()
            #if DEBUG
            Button {
                environment.openPreviewGallery()
            } label: {
                Image(systemName: "paintpalette")
                    .font(.body.weight(.semibold))
            }
            .accessibilityLabel("Design gallery")
            #endif
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) {
                Image(systemName: "heart.text.square.fill")
                    .foregroundStyle(MCPalette.primaryLight)
                Text(WelcomeCopy.eyebrow)
                    .font(MCTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(MCPalette.primaryLight)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(MCPalette.primaryLight.opacity(0.08), in: Capsule())
            .overlay {
                Capsule().strokeBorder(MCPalette.primaryLight.opacity(0.18), lineWidth: 1)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(WelcomeCopy.headlineLead)
                    .font(MCTypography.hero)
                Text(WelcomeCopy.headlineAccent)
                    .font(MCTypography.hero)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [MCPalette.primaryLight, MCPalette.medical(400), MCPalette.accentLight],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            }
            .fixedSize(horizontal: false, vertical: true)

            Text(WelcomeCopy.body)
                .font(MCTypography.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var trust: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(WelcomeCopy.trustPills, id: \.1) { pill in
                HStack(spacing: 10) {
                    Image(systemName: pill.0)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(MCPalette.accentLight)
                        .frame(width: 22)
                    Text(pill.1)
                        .font(MCTypography.footnote)
                        .fontWeight(.medium)
                }
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            MCButton(title: "Create free account", systemImage: "arrow.right") {
                environment.openAuth(.register)
            }
            MCButton(title: "Sign in", kind: .outline) {
                environment.openAuth(.login)
            }
            MCButton(title: "Try demo", systemImage: "play.circle", kind: .accent) {
                showDemoRoles = true
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var demoHint: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Demo accounts")
                    .font(MCTypography.headline)
                Text(WelcomeCopy.demoHint)
                    .font(MCTypography.footnote)
                    .foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 4) {
                    demoRow("patient@demo.medichain", "Patient")
                    demoRow("doctor@demo.medichain", "Doctor")
                    demoRow("hospital@demo.medichain", "Hospital")
                }
                Text("Password · Demo1234")
                    .font(MCTypography.addressMono)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func demoRow(_ email: String, _ role: String) -> some View {
        HStack {
            Text(email)
                .font(MCTypography.addressMono)
            Spacer()
            MCBadge(title: role, tone: .info)
        }
    }

    private var stats: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(WelcomeCopy.stats) { stat in
                MCStatTile(value: stat.value, label: stat.label, sublabel: stat.sublabel)
            }
        }
    }
}

private struct DemoRoleSheet: View {
    var onSelect: (Role) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    Text("Open a role shell with empty screens. No network.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(Role.allCases) { role in
                        Button {
                            onSelect(role)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: role.systemImage)
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 44, height: 44)
                                    .background(
                                        LinearGradient(
                                            colors: [MCPalette.primaryLight, MCPalette.accentLight],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    )
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(role.title)
                                        .font(MCTypography.headline)
                                        .foregroundStyle(.primary)
                                    Text(role.description)
                                        .font(MCTypography.footnote)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(12)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(role.title)
                        .accessibilityHint(role.description)
                    }
                }
                .padding(20)
            }
            .navigationTitle("Try demo")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#Preview {
    WelcomeView()
        .environment(AppEnvironment())
}
