import SwiftUI

struct DoctorActivityView: View {
    @Environment(AppEnvironment.self) private var environment
    @Bindable var model: DoctorWorkspaceViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                content
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Activity")
        .navigationBarTitleDisplayMode(.large)
        .refreshable { await model.load(environment) }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Off-chain mirror of grants, views, and emergency claims involving your wallet.")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
            CacheFreshnessLabel(fetchedAt: model.cachedAt, now: environment.clock.now)
        }
    }

    @ViewBuilder
    private var content: some View {
        if model.isLoading, model.activity.isEmpty {
            VStack(spacing: 10) {
                ForEach(0..<6, id: \.self) { _ in
                    MCSkeleton(height: 64, cornerRadius: 12)
                }
            }
            .loadingAccessibility("Loading activity")
        } else if let errorMessage = model.errorMessage, model.activity.isEmpty {
            MCErrorBanner(
                message: errorMessage,
                retryTitle: "Try again",
                retry: { Task { await model.load(environment) } }
            )
        } else if model.activity.isEmpty {
            MCEmptyState(
                title: "No activity yet",
                message: "Grants, record views, and emergency claims appear here.",
                systemImage: "clock"
            )
        } else {
            MCCard {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(model.activity) { item in
                        DoctorActivityRow(item: item, now: environment.clock.now, showsMeta: true)
                    }
                }
            }
        }
    }
}

struct DoctorActivityRow: View {
    var item: WorkspaceActivity
    var now: Date
    var showsMeta: Bool = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: item.systemImage)
                .foregroundStyle(accent)
                .frame(width: 28, height: 28)
                .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline) {
                    Text(item.title)
                        .font(MCTypography.headline)
                    Spacer(minLength: 8)
                    MCBadge(title: item.type.capitalized, tone: badgeTone)
                }
                if showsMeta, let meta = item.meta, !meta.isEmpty {
                    AddressMono(address: meta, truncate: true)
                }
                Text(MCFormat.relative(item.createdAt, now: now))
                    .font(MCTypography.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(item.title), \(item.type), \(MCFormat.relative(item.createdAt, now: now))")
    }

    private var accent: Color {
        switch item.type {
        case "emergency": return Color(hex: 0xE11D48)
        case "grant": return MCPalette.primaryLight
        case "view": return MCPalette.accentLight
        default: return MCPalette.mutedForegroundLight
        }
    }

    private var badgeTone: MCBadge.Tone {
        switch item.type {
        case "emergency": return .danger
        case "grant": return .info
        case "view": return .success
        default: return .neutral
        }
    }
}

#Preview {
    NavigationStack {
        DoctorActivityView(model: DoctorWorkspaceViewModel())
    }
    .environment(AppEnvironment(route: .roleShell(.doctor), session: SessionStore(persisting: InMemorySessionStore())))
}
