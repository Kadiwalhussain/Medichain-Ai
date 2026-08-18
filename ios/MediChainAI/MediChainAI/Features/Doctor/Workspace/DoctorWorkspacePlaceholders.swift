import SwiftUI

struct DoctorOverviewPlaceholderView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MCSectionHeader(
                    eyebrow: "Doctor",
                    title: "Workspace",
                    subtitle: "Shared patients, granted records, and visit prep. Emergency never adds files to the vault."
                )
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    stat("Patients", "—")
                    stat("Grants", "—")
                    stat("ER claims", "—")
                    stat("Records", "—")
                }
                MCEmptyState(
                    title: "Workspace is empty",
                    message: "Workspace data loads when you sign in. Decrypt only records you were granted.",
                    systemImage: "stethoscope"
                )
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Overview")
        .navigationBarTitleDisplayMode(.large)
        .toolbar { AppearanceMenu() }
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

struct DoctorPatientsPlaceholderView: View {
    var body: some View {
        MCPlaceholderScreen(
            title: "Shared patients",
            message: "Patients with an active emergency claim appear first. Dossier, granted decrypt, and visit prep will live here.",
            systemImage: "person.2"
        )
    }
}

struct DoctorActivityPlaceholderView: View {
    var body: some View {
        MCPlaceholderScreen(
            title: "Activity",
            message: "Recent grants, views, and emergency claims from the workspace payload.",
            systemImage: "clock"
        )
    }
}

struct DoctorMoreView: View {
    var body: some View {
        List {
            Section("Workspace") {
                NavigationLink {
                    DoctorActivityPlaceholderView()
                } label: {
                    Label("Activity", systemImage: "clock")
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
