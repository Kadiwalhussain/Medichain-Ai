import SwiftUI

struct DoctorMoreView: View {
    var body: some View {
        List {
            Section("Workspace") {
                NavigationLink {
                    DoctorActivityView()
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

#Preview {
    NavigationStack {
        DoctorMoreView()
    }
    .environment(AppEnvironment(route: .roleShell(.doctor)))
}
