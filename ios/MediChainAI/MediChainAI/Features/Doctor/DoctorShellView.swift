import SwiftUI

struct DoctorShellView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                DoctorOverviewView()
            }
            .tabItem { Label("Overview", systemImage: "stethoscope") }
            .tag(0)

            NavigationStack {
                DoctorPatientsView()
            }
            .tabItem { Label("Patients", systemImage: "person.2") }
            .tag(1)

            NavigationStack {
                DoctorScanView(isTabVisible: tab == 2)
            }
            .tabItem { Label("Scan", systemImage: "qrcode.viewfinder") }
            .tag(2)

            NavigationStack {
                DoctorMoreView()
            }
            .tabItem { Label("More", systemImage: "ellipsis.circle") }
            .tag(3)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            OfflineBanner(isOffline: environment.path.isOffline, cachedAt: nil)
        }
    }
}

#Preview {
    DoctorShellView()
        .environment(AppEnvironment(route: .roleShell(.doctor)))
}
