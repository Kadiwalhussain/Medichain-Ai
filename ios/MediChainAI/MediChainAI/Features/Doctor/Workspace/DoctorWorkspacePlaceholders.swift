import SwiftUI

struct DoctorMoreView: View {
    @Bindable var model: DoctorWorkspaceViewModel

    var body: some View {
        List {
            Section("Workspace") {
                NavigationLink {
                    DoctorActivityView(model: model)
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
        DoctorMoreView(model: DoctorWorkspaceViewModel())
    }
    .environment(AppEnvironment(route: .roleShell(.doctor)))
}
