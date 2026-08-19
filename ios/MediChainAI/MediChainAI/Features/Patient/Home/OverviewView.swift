import SwiftUI

struct OverviewView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var model = OverviewViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                if model.isLoading && model.recordCount == 0 && model.events.isEmpty {
                    skeletons
                } else {
                    cards
                    DemoTrendsChart()
                    activity
                }
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Overview")
        .navigationBarTitleDisplayMode(.large)
        .toolbar { AppearanceMenu() }
        .refreshable { await model.load(environment) }
        .task(id: environment.path.isSatisfied) {
            await model.load(environment)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Welcome back, \(firstName)")
                .font(MCTypography.title2)
            Text("Your patient-owned vault at a glance — records, permissions, and insights.")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
            CacheFreshnessLabel(fetchedAt: model.cachedAt, now: environment.clock.now)
        }
    }

    private var firstName: String {
        environment.session.user?.name.split(separator: " ").first.map(String.init) ?? "there"
    }

    private var skeletons: some View {
        VStack(spacing: 10) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(0..<4, id: \.self) { _ in
                    MCSkeleton(height: 96, cornerRadius: 12)
                }
            }
            MCSkeleton(height: 180, cornerRadius: 16)
            MCSkeleton(height: 160, cornerRadius: 16)
        }
        .accessibilityLabel("Loading overview")
    }

    private var cards: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            summaryCard(
                title: "Total records",
                value: model.isLoading && model.recordCount == 0 ? "—" : "\(model.recordCount)",
                hint: "Encrypted vault items",
                icon: "square.stack.3d.up",
                accent: MCPalette.primaryLight
            )
            summaryCard(
                title: "Active permissions",
                value: "\(model.activeGrants)",
                hint: "Providers with access",
                icon: "key",
                accent: MCPalette.accentLight
            )
            summaryCard(
                title: "Last AI insight",
                value: model.lastInsight ?? "None yet",
                hint: "Mistral summary",
                icon: "brain.head.profile",
                accent: Color(hex: 0x7C3AED),
                compact: true
            )
            summaryCard(
                title: "Emergency card",
                value: model.emergencyActive ? "Active" : "Inactive",
                hint: model.emergencyActive ? "ICE access ready" : "Set up emergency access",
                icon: "light.beacon.max",
                accent: model.emergencyActive ? Color(hex: 0xE11D48) : MCPalette.mutedForegroundLight
            )
        }
    }

    private func summaryCard(
        title: String,
        value: String,
        hint: String,
        icon: String,
        accent: Color,
        compact: Bool = false
    ) -> some View {
        MCCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(title)
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: icon)
                        .foregroundStyle(accent)
                }
                Text(value)
                    .font(compact ? MCTypography.footnote : MCTypography.title2)
                    .fontWeight(.semibold)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                Text(hint)
                    .font(MCTypography.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var activity: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Recent activity")
                        .font(MCTypography.headline)
                    Spacer()
                    NavigationLink {
                        AuditView()
                    } label: {
                        Text("See all")
                            .font(MCTypography.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(MCPalette.primaryLight)
                    }
                    .accessibilityLabel("See all activity")
                }
                if let errorMessage = model.errorMessage, model.events.isEmpty, !model.auditNeedsWallet {
                    MCErrorBanner(
                        message: errorMessage,
                        retryTitle: "Try again",
                        retry: { Task { await model.load(environment) } }
                    )
                } else if model.auditNeedsWallet {
                    MCEmptyState(
                        title: "No activity yet",
                        message: "Link a wallet to see audit activity",
                        systemImage: "wallet.pass"
                    )
                } else if model.events.isEmpty {
                    MCEmptyState(
                        title: "No activity yet",
                        message: "Audit events appear here after you upload, grant, or view records.",
                        systemImage: "clock.arrow.circlepath"
                    )
                } else {
                    ForEach(model.events.prefix(8)) { event in
                        activityRow(event)
                    }
                }
            }
        }
    }

    private func activityRow(_ event: AuditEventDTO) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: event.activityKind.systemImage)
                .foregroundStyle(MCPalette.primaryLight)
                .frame(width: 28, height: 28)
                .background(MCPalette.primaryLight.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(event.activityTitle)
                    .font(MCTypography.headline)
                if let meta = event.meta, !meta.isEmpty {
                    Text(meta)
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Text(MCFormat.relative(event.timestamp, now: environment.clock.now))
                    .font(MCTypography.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        OverviewView()
    }
    .environment(AppEnvironment(route: .roleShell(.patient), session: SessionStore(persisting: InMemorySessionStore())))
}
