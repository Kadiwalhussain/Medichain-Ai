import SwiftUI

enum WelcomeCopy {
    struct Stat: Identifiable {
        var id: String
        var value: String
        var label: String
        var sublabel: String
    }

    struct Item: Identifiable {
        var id: String { title }
        var title: String
        var body: String
        var systemImage: String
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
        "Try demo uses bundled fixture accounts — no Node server required."

    static let problems: [Item] = [
        .init(
            title: "Records are scattered",
            body: "Labs, clinics, and hospitals each keep their own copy. Switching doctors often means retelling your story from scratch.",
            systemImage: "link"
        ),
        .init(
            title: "Hard to keep private",
            body: "Big databases can be targets. You rarely know who held your data — or when something went wrong.",
            systemImage: "lock.slash"
        ),
        .init(
            title: "You don’t really own them",
            body: "Your health story lives in someone else’s system. Exporting a full history or stopping access is still too hard.",
            systemImage: "folder"
        ),
        .init(
            title: "Trust is hard to verify",
            body: "When records can be altered or incomplete, patients and clinicians lose time — and sometimes safety.",
            systemImage: "exclamationmark.triangle"
        )
    ]

    static let steps: [Item] = [
        .init(
            title: "Store safely",
            body: "Upload records from your phone or computer. They’re encrypted so only people you allow can open them.",
            systemImage: "lock.shield"
        ),
        .init(
            title: "Share with permission",
            body: "Invite a doctor or hospital for a visit. Set what they can see and for how long. Revoke access when you’re done.",
            systemImage: "person.badge.shield.checkmark"
        ),
        .init(
            title: "Understand with AI",
            body: "Get plain-language summaries of labs and reports. Prepare questions for your next appointment — with guidance, not diagnoses.",
            systemImage: "brain.head.profile"
        )
    ]

    static let stepDetails = [
        "Private vault · Encrypted files · Cloud backup option",
        "Clear permissions · Activity log · Emergency card",
        "On-demand AI · Easy language · Medical disclaimer always shown"
    ]

    static let features: [Item] = [
        .init(
            title: "You own your records",
            body: "Your files live in your vault — not locked inside one hospital system. Take them with you when you change doctors.",
            systemImage: "touchid"
        ),
        .init(
            title: "Share only what you want",
            body: "Give a specialist one lab result, or your full history to your family doctor. Change or stop access anytime.",
            systemImage: "key.fill"
        ),
        .init(
            title: "Emergency ready",
            body: "Set critical info for ER teams (allergies, meds, contacts). Time-limited access when every minute matters.",
            systemImage: "light.beacon.max.fill"
        ),
        .init(
            title: "AI in plain English",
            body: "Understand labs and reports without medical jargon. Ask follow-up questions — always with a clear medical disclaimer.",
            systemImage: "sparkles"
        ),
        .init(
            title: "Full activity history",
            body: "See who opened what, and when. Transparent logs help you and your care team stay aligned.",
            systemImage: "scroll"
        ),
        .init(
            title: "Protected by design",
            body: "Files are encrypted before they leave your device. The system is built so only people you allow can unlock them.",
            systemImage: "checkmark.shield.fill"
        )
    ]
}

struct WelcomeView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var showDemoRoles = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    header
                    hero
                    WelcomeHeroArt()
                    trust
                    if let demoError = environment.demoError {
                        MCErrorBanner(message: demoError)
                    }
                    actions
                    WelcomeHonestyCard()
                    demoHint
                    WelcomeChainTicker()
                    problem
                    solution
                    features
                    stats
                    philosophy
                    cta
                    #if DEBUG
                    DebugBackendPicker()
                    #endif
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
            .allowsHitTesting(!environment.isRestoringSession)
            .overlay {
                if environment.isRestoringSession {
                    Color.black.opacity(0.12)
                        .ignoresSafeArea()
                        .overlay {
                            ProgressView()
                                .padding(20)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .accessibilityLabel("Restoring session")
                }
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
                HStack(spacing: 8) {
                    Image(systemName: pill.0)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(MCPalette.primaryLight)
                        .accessibilityHidden(true)
                    Text(pill.1)
                        .font(MCTypography.caption)
                        .fontWeight(.medium)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay {
                    Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                }
            }
        }
        .accessibilityElement(children: .combine)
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
            .accessibilityHint("Opens bundled demo roles. Works offline of the Node server.")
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
                Text("Password · \(AuthValidation.demoPassword)")
                    .font(MCTypography.addressMono)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "Demo accounts. patient@demo.medichain, doctor@demo.medichain, hospital@demo.medichain. Password \(AuthValidation.demoPassword). No Node server required."
        )
    }

    private func demoRow(_ email: String, _ role: String) -> some View {
        HStack {
            Text(email)
                .font(MCTypography.addressMono)
            Spacer()
            MCBadge(title: role, tone: .info)
        }
    }

    private var problem: some View {
        VStack(alignment: .leading, spacing: 14) {
            MCSectionHeader(
                eyebrow: "Why it matters",
                title: "Healthcare data is hard for everyone",
                subtitle: "Patients feel lost. Doctors lack history. Hospitals juggle systems. MediChain is designed to fix that — together."
            )
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(WelcomeCopy.problems) { item in
                    MCCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: item.systemImage)
                                .foregroundStyle(MCPalette.primaryLight)
                            Text(item.title)
                                .font(MCTypography.headline)
                            Text(item.body)
                                .font(MCTypography.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }

    private var solution: some View {
        VStack(alignment: .leading, spacing: 14) {
            MCSectionHeader(
                eyebrow: "How it works",
                title: "Three simple steps",
                subtitle: "Whether you’re a patient organizing family records or a clinic coordinating care — the flow stays clear."
            )
            ForEach(Array(WelcomeCopy.steps.enumerated()), id: \.element.id) { index, item in
                MCCard {
                    HStack(alignment: .top, spacing: 12) {
                        VStack {
                            Image(systemName: item.systemImage)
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
                            Text("\(index + 1)")
                                .font(MCTypography.caption)
                                .foregroundStyle(.secondary)
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.title)
                                .font(MCTypography.headline)
                            Text(item.body)
                                .font(MCTypography.footnote)
                                .foregroundStyle(.secondary)
                            Text(WelcomeCopy.stepDetails[index])
                                .font(MCTypography.caption)
                                .foregroundStyle(MCPalette.primaryLight)
                        }
                    }
                }
            }
        }
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: 14) {
            MCSectionHeader(
                eyebrow: "Features",
                title: "Everything you need — nothing you don’t",
                subtitle: "Simple for families. Powerful for clinics. One place for records, permissions, and insights."
            )
            ForEach(WelcomeCopy.features) { item in
                MCCard {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: item.systemImage)
                            .foregroundStyle(MCPalette.primaryLight)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.title)
                                .font(MCTypography.headline)
                            Text(item.body)
                                .font(MCTypography.footnote)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }

    private var stats: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(WelcomeCopy.stats) { stat in
                MCStatTile(value: stat.value, label: stat.label, sublabel: stat.sublabel, countsUp: true)
            }
        }
    }

    private var philosophy: some View {
        VStack(spacing: 10) {
            Text("OUR PROMISE")
                .font(MCTypography.caption)
                .tracking(1.6)
                .foregroundStyle(MCPalette.primaryLight)
            (Text("Healthcare tech should feel ")
                + Text("human")
                .foregroundStyle(
                    LinearGradient(
                        colors: [MCPalette.primaryLight, MCPalette.accentLight],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                + Text("."))
                .font(MCTypography.title2)
                .multilineTextAlignment(.center)
            Text("Whether you’re managing a parent’s reports, preparing for a visit, or running a clinic — MediChain keeps the hard security work in the background so care stays front and center.")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private var cta: some View {
        VStack(spacing: 14) {
            Image(systemName: "heart.text.clipboard")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
            Text("Ready to take control of your health data?")
                .font(MCTypography.title3)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Text("Join as a patient, doctor, or hospital admin. No jargon required — start with a free demo account in under a minute.")
                .font(MCTypography.footnote)
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.center)
            MCButton(title: "Create your vault", systemImage: "arrow.right") {
                environment.openAuth(.register)
            }
            Button {
                environment.openAuth(.login)
            } label: {
                Text("Sign in to demo")
                    .font(MCTypography.body(16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .overlay {
                        RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.45), lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
            Text("Password for all demos: Demo1234 · Patient, doctor & hospital roles included")
                .font(MCTypography.caption)
                .foregroundStyle(.white.opacity(0.75))
                .multilineTextAlignment(.center)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [MCPalette.primaryLight, MCPalette.medical(600), MCPalette.accentLight],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
    }
}

struct DemoRoleSheet: View {
    var onSelect: (Role) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    Text("Sign in with a bundled demo account. No Node server required.")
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
        .environment(AppEnvironment(session: SessionStore(persisting: InMemorySessionStore())))
}
