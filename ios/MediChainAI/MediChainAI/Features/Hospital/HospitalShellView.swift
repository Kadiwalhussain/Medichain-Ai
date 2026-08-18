import SwiftUI

struct HospitalShellView: View {
    var body: some View {
        TabView {
            NavigationStack { HospitalCapacityPlaceholderView() }
                .tabItem { Label("Capacity", systemImage: "building.2") }
            NavigationStack { HospitalProvidersPlaceholderView() }
                .tabItem { Label("Providers", systemImage: "stethoscope") }
            NavigationStack { HospitalNetworkPlaceholderView() }
                .tabItem { Label("Network", systemImage: "person.3") }
            NavigationStack { HospitalPoliciesPlaceholderView() }
                .tabItem { Label("Policies", systemImage: "checkmark.shield") }
            NavigationStack { HospitalAIPlaceholderView() }
                .tabItem { Label("AI ops", systemImage: "sparkles") }
        }
    }
}

struct HospitalCapacityPlaceholderView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MCSectionHeader(
                    eyebrow: "Hospital",
                    title: "Capacity",
                    subtitle: "Admins see aggregates only. This role cannot decrypt files or claim emergency access."
                )
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    stat("Patients", "—")
                    stat("Providers", "—")
                    stat("Records", "—")
                    stat("Occupancy", "—")
                }
                MCEmptyState(
                    title: "Ops workspace is empty",
                    message: "Workspace data loads when you sign in. Blood group and conditions stay hidden unless the emergency card is published.",
                    systemImage: "building.2"
                )
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Capacity")
        .navigationBarTitleDisplayMode(.large)
        .hospitalAccountToolbar()
    }

    private func stat(_ title: String, _ value: String) -> some View {
        MCCard {
            VStack(alignment: .leading, spacing: 6) {
                Text(value)
                    .font(MCTypography.title2)
                Text(title)
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct HospitalProvidersPlaceholderView: View {
    var body: some View {
        MCPlaceholderScreen(
            title: "Providers",
            message: "Staff roster with views and status. Hospital cannot decrypt records those providers unlocked.",
            systemImage: "stethoscope"
        )
        .hospitalAccountToolbar()
    }
}

struct HospitalNetworkPlaceholderView: View {
    var body: some View {
        MCPlaceholderScreen(
            title: "Network patients",
            message: "Blood group and conditions show only when the emergency card is published. Unpublished rows stay hidden.",
            systemImage: "person.3"
        )
        .hospitalAccountToolbar()
    }
}

struct HospitalPoliciesPlaceholderView: View {
    var body: some View {
        MCPlaceholderScreen(
            title: "Policies",
            message: "Facility access policies. This role has no emergency claim sheet.",
            systemImage: "checkmark.shield"
        )
        .hospitalAccountToolbar()
    }
}

struct HospitalAIPlaceholderView: View {
    var body: some View {
        MCPlaceholderScreen(
            title: "AI ops",
            message: "Facility-ops brief only. Hospital admins cannot decrypt records.",
            systemImage: "sparkles",
            accent: MCPalette.accentLight,
            showsDisclaimer: true
        )
        .hospitalAccountToolbar()
    }
}

private struct HospitalAccountToolbar: ViewModifier {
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

private extension View {
    func hospitalAccountToolbar() -> some View {
        modifier(HospitalAccountToolbar())
    }
}

#Preview {
    HospitalShellView()
        .environment(AppEnvironment(route: .roleShell(.hospitalAdmin)))
}
