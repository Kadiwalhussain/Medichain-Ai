import SwiftUI

struct DoctorShellView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var tab = 0
    @State private var workspace = DoctorWorkspaceViewModel()

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                DoctorOverviewView(model: workspace)
            }
            .tabItem { Label("Overview", systemImage: "stethoscope") }
            .tag(0)

            NavigationStack {
                DoctorPatientsView(model: workspace)
            }
            .tabItem { Label("Patients", systemImage: "person.2") }
            .tag(1)

            NavigationStack {
                DoctorScanView(isTabVisible: tab == 2)
            }
            .tabItem { Label("Scan", systemImage: "qrcode.viewfinder") }
            .tag(2)

            NavigationStack {
                DoctorMoreView(model: workspace)
            }
            .tabItem { Label("More", systemImage: "ellipsis.circle") }
            .tag(3)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            OfflineBanner(isOffline: environment.path.isOffline, cachedAt: workspace.cachedAt)
        }
        .task(id: environment.path.isSatisfied) {
            await workspace.load(environment)
        }
        .onChange(of: tab) { _, newTab in
            // TabView keeps stacks alive; path id does not change when leaving Scan.
            guard newTab != 2 else { return }
            Task { await workspace.load(environment) }
        }
    }
}

#Preview {
    DoctorShellView()
        .environment(AppEnvironment(route: .roleShell(.doctor)))
}
