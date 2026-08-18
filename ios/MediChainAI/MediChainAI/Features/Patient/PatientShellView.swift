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
                PatientEmergencyPlaceholderView()
            }
            .tabItem { Label("Emergency", systemImage: "light.beacon.max") }

            NavigationStack {
                PatientMoreView()
            }
            .tabItem { Label("More", systemImage: "ellipsis.circle") }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            OfflineBanner(isOnline: environment.path.isSatisfied, cachedAt: nil)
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

struct PatientEmergencyPlaceholderView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MCSectionHeader(
                    eyebrow: "Critical subset only",
                    title: "Emergency Access",
                    subtitle: "Publish a critical-info card to show a QR. Emergency never unlocks vault files."
                )
                MCCard {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Emergency card")
                                .font(MCTypography.headline)
                            Spacer()
                            MCBadge(title: "Unpublished", tone: .warning)
                        }
                        Text("Blood group, allergies, conditions, and medications. Save a draft without publishing, or publish to show the QR.")
                            .font(MCTypography.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                MCEmptyState(
                    title: "No QR yet",
                    message: "When published, the QR opens a time-limited emergency card. Claims reveal the critical subset only.",
                    systemImage: "qrcode",
                    accent: Color(hex: 0xE11D48)
                )
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Emergency Access")
        .navigationBarTitleDisplayMode(.inline)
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
