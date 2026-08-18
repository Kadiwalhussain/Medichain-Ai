import SwiftUI

struct HospitalShellView: View {
    var body: some View {
        TabView {
            NavigationStack { HospitalCapacityPlaceholderView() }
                .tabItem { Label("Capacity", systemImage: "building.2") }
            NavigationStack { HospitalProvidersPlaceholderView() }
                .tabItem { Label("Staff", systemImage: "stethoscope") }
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
                    title: "Ops workspace is next",
                    message: "PR8 loads GET /api/hospital/workspace. Blood group and conditions stay hidden unless emergencyPublished.",
                    systemImage: "building.2"
                )
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Capacity")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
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
    }
}

struct HospitalNetworkPlaceholderView: View {
    var body: some View {
        MCPlaceholderScreen(
            title: "Network patients",
            message: "Show bloodGroup and conditions only when emergencyPublished is true. Unpublished rows render as —.",
            systemImage: "person.3"
        )
    }
}

struct HospitalPoliciesPlaceholderView: View {
    var body: some View {
        MCPlaceholderScreen(
            title: "Policies",
            message: "Facility access policies. No emergency claim sheet on this role.",
            systemImage: "checkmark.shield"
        )
    }
}

struct HospitalAIPlaceholderView: View {
    var body: some View {
        MCPlaceholderScreen(
            title: "AI ops",
            message: "Facility-ops brief only. Hospital ViewModel has no decrypt API.",
            systemImage: "sparkles",
            accent: MCPalette.accentLight,
            showsDisclaimer: true
        )
    }
}

#Preview {
    HospitalShellView()
        .environment(AppEnvironment(route: .roleShell(.hospitalAdmin)))
}
