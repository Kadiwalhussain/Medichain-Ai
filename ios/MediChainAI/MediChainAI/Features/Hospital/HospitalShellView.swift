import SwiftUI

enum HospitalTab: Hashable {
    case capacity, providers, network, policies, ai
}

struct HospitalShellView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var model = HospitalWorkspaceModel()
    @State private var tab: HospitalTab = .capacity

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                HospitalCapacityView(model: model) { tab = .ai }
            }
            .tabItem { Label("Capacity", systemImage: "building.2") }
            .tag(HospitalTab.capacity)

            NavigationStack {
                HospitalProvidersView(model: model)
            }
            .tabItem { Label("Providers", systemImage: "stethoscope") }
            .tag(HospitalTab.providers)

            NavigationStack {
                HospitalNetworkView(model: model)
            }
            .tabItem { Label("Network", systemImage: "person.3") }
            .tag(HospitalTab.network)

            NavigationStack {
                HospitalPoliciesView(model: model)
            }
            .tabItem { Label("Policies", systemImage: "checkmark.shield") }
            .tag(HospitalTab.policies)

            NavigationStack {
                HospitalAIOpsView(model: model)
            }
            .tabItem { Label("AI ops", systemImage: "sparkles") }
            .tag(HospitalTab.ai)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            OfflineBanner(isOffline: environment.path.isOffline, cachedAt: nil)
        }
        .task {
            await model.load(using: environment)
        }
    }
}

struct HospitalWorkspaceScreen<Content: View>: View {
    @Environment(AppEnvironment.self) private var environment
    var model: HospitalWorkspaceModel
    var title: String
    var largeTitle: Bool = true
    @ViewBuilder var content: (HospitalWorkspaceDTO) -> Content

    var body: some View {
        Group {
            if let workspace = model.workspace {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let errorMessage = model.errorMessage {
                            MCErrorBanner(
                                message: errorMessage,
                                retryTitle: "Try again",
                                retry: { Task { await model.load(using: environment) } }
                            )
                        }
                        content(workspace)
                    }
                    .padding(20)
                }
            } else if model.isLoading {
                HospitalWorkspaceSkeleton()
            } else {
                HospitalWorkspaceUnavailable(model: model)
            }
        }
        .background(MCScreenBackground())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(largeTitle ? .large : .inline)
        .hospitalAccountToolbar()
        .refreshable {
            await model.load(using: environment)
        }
    }
}

struct HospitalWorkspaceSkeleton: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(0..<4, id: \.self) { _ in
                        MCSkeleton(height: 92, cornerRadius: MCMetrics.radius)
                    }
                }
                MCSkeleton(height: 220, cornerRadius: MCMetrics.radiusLg)
                MCSkeleton(height: 140, cornerRadius: MCMetrics.radiusLg)
            }
            .padding(20)
        }
        .loadingAccessibility("Loading facility workspace")
    }
}

struct HospitalWorkspaceUnavailable: View {
    @Environment(AppEnvironment.self) private var environment
    var model: HospitalWorkspaceModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let errorMessage = model.errorMessage {
                    MCErrorBanner(
                        message: errorMessage,
                        retryTitle: "Try again",
                        retry: { Task { await model.load(using: environment) } }
                    )
                }
                MCEmptyState(
                    title: "Ops workspace is empty",
                    message: "Workspace data loads when you sign in. Blood group and conditions stay hidden unless the emergency card is published.",
                    systemImage: "building.2",
                    actionTitle: "Try again",
                    action: { Task { await model.load(using: environment) } }
                )
            }
            .padding(20)
        }
    }
}

struct HospitalMetricCard: View {
    var label: String
    var value: String
    var hint: String
    var systemImage: String
    var tint: Color = MCPalette.primaryLight

    var body: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(label)
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 8)
                    Image(systemName: systemImage)
                        .foregroundStyle(tint)
                        .accessibilityHidden(true)
                }
                Text(value)
                    .font(MCTypography.title2)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text(hint)
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct HospitalOccupancyBar: View {
    var occupancy: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.08))
                Capsule()
                    .fill(fill)
                    .frame(width: geo.size.width * CGFloat(clamped))
            }
        }
        .frame(height: 10)
        .accessibilityHidden(true)
    }

    private var clamped: Double {
        min(max(occupancy, 0), 1)
    }

    private var fill: Color {
        if occupancy > 0.85 { return Color(hex: 0xF43F5E) }
        if occupancy > 0.7 { return Color(hex: 0xF59E0B) }
        return MCPalette.primaryLight
    }
}

struct HospitalAccountToolbar: ViewModifier {
    func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Settings")
            }
            ToolbarItem(placement: .topBarTrailing) {
                AppearanceMenu()
            }
        }
    }
}

extension View {
    func hospitalAccountToolbar() -> some View {
        modifier(HospitalAccountToolbar())
    }
}

#Preview {
    HospitalShellView()
        .environment(AppEnvironment(route: .roleShell(.hospitalAdmin)))
}
