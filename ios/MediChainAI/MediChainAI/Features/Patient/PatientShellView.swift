import SwiftUI

struct PatientShellView: View {
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        TabView {
            NavigationStack {
                OverviewView()
            }
            .tabItem { Label("Overview", systemImage: "square.grid.2x2") }

            NavigationStack {
                RecordsView()
            }
            .tabItem { Label("Records", systemImage: "doc.on.doc") }

            NavigationStack {
                PatientPermissionsPlaceholderView()
            }
            .tabItem { Label("Permissions", systemImage: "key") }

            NavigationStack {
                EmergencyCardView()
            }
            .tabItem { Label("Emergency", systemImage: "light.beacon.max") }

            NavigationStack {
                PatientMoreView()
            }
            .tabItem { Label("More", systemImage: "ellipsis.circle") }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            OfflineBanner(isOffline: environment.path.isOffline, cachedAt: nil)
        }
    }
}

struct PatientPermissionsPlaceholderView: View {
    var body: some View {
        MCPlaceholderScreen(
            title: "Permissions",
            message: "Grant or revoke a doctor for the vault or a single record. Hybrid banner when contracts are unset.",
            systemImage: "key"
        )
    }
}

struct PatientInsightsPlaceholderView: View {
    var body: some View {
        MCPlaceholderScreen(
            title: "AI Insights",
            message: "Analyze UTF-8 text or jpeg/png. Chat is patient-owned. PDF is not analyzed in v1.",
            systemImage: "brain.head.profile",
            accent: MCPalette.accentLight,
            showsDisclaimer: true
        )
    }
}

struct PatientAuditPlaceholderView: View {
    var body: some View {
        MCPlaceholderScreen(
            title: "Audit Log",
            message: "Filter by type, provider, and date. A linked wallet is required to load the log.",
            systemImage: "scroll"
        )
    }
}

struct PatientMoreView: View {
    var body: some View {
        List {
            Section("Insights & history") {
                NavigationLink {
                    PatientInsightsPlaceholderView()
                } label: {
                    Label("AI Insights", systemImage: "brain.head.profile")
                }
                NavigationLink {
                    PatientAuditPlaceholderView()
                } label: {
                    Label("Audit Log", systemImage: "scroll")
                }
            }
            Section("Account") {
                NavigationLink {
                    SettingsView()
                } label: {
                    Label("Settings", systemImage: "gearshape")
                }
            }
        }
        .navigationTitle("More")
        .navigationBarTitleDisplayMode(.large)
    }
}

#Preview {
    PatientShellView()
        .environment(AppEnvironment(route: .roleShell(.patient)))
}
