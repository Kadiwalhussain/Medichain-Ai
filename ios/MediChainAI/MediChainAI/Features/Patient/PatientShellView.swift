import SwiftUI

struct PatientShellView: View {
    var body: some View {
        TabView {
            NavigationStack {
                PatientOverviewPlaceholderView()
            }
            .tabItem { Label("Overview", systemImage: "square.grid.2x2") }

            NavigationStack {
                PatientRecordsPlaceholderView()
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
    }
}

struct PatientOverviewPlaceholderView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MCSectionHeader(
                    eyebrow: "Patient",
                    title: "Overview",
                    subtitle: "Live counts land in PR3. Health sparkline stays bundled and labeled Demo trends."
                )
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    summaryCard("Records", "—", "square.stack.3d.up")
                    summaryCard("Permissions", "—", "key")
                    summaryCard("AI insight", "—", "brain.head.profile")
                    summaryCard("Emergency", "Off", "light.beacon.max")
                }
                MCCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Demo trends")
                            .font(MCTypography.headline)
                        Text("Bundled mockHealthTrends. Not clinical device data.")
                            .font(MCTypography.footnote)
                            .foregroundStyle(.secondary)
                        MCSkeleton(height: 96, cornerRadius: 12)
                    }
                }
                MCEmptyState(
                    title: "No activity yet",
                    message: "Audit events appear here after you link a wallet. A 400 from /api/audit is an empty feed, not a hard failure.",
                    systemImage: "clock.arrow.circlepath"
                )
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Overview")
        .navigationBarTitleDisplayMode(.large)
        .toolbar { AppearanceMenu() }
    }

    private func summaryCard(_ title: String, _ value: String, _ icon: String) -> some View {
        MCCard {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon)
                    .foregroundStyle(MCPalette.primaryLight)
                Text(value)
                    .font(MCTypography.title2)
                Text(title)
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct PatientRecordsPlaceholderView: View {
    var body: some View {
        MCPlaceholderScreen(
            title: "My Records",
            message: "List, upload, decrypt, and the secure viewer land in PR3. Files are encrypted on this iPhone before upload.",
            systemImage: "lock.doc"
        )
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
                    subtitle: "QR and publish land in PR5. Emergency never unlocks vault files."
                )
                MCCard {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Emergency card")
                                .font(MCTypography.headline)
                            Spacer()
                            MCBadge(title: "Unpublished", tone: .warning)
                        }
                        Text("Blood group, allergies, conditions, and medications. Draft saves send published: false.")
                            .font(MCTypography.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                MCEmptyState(
                    title: "No QR yet",
                    message: "When published, the QR encodes publicOrigin/emergency/{token}. Claims reveal the critical subset only.",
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
            message: "Filters use timestamp, not createdAt. Requires a linked wallet.",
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
