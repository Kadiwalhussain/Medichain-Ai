import SwiftUI

struct DoctorShellView: View {
    var body: some View {
        TabView {
            NavigationStack {
                DoctorOverviewPlaceholderView()
            }
            .tabItem { Label("Overview", systemImage: "stethoscope") }

            NavigationStack {
                DoctorPatientsPlaceholderView()
            }
            .tabItem { Label("Patients", systemImage: "person.2") }

            NavigationStack {
                ScanPlaceholderView()
            }
            .tabItem { Label("Scan", systemImage: "qrcode.viewfinder") }

            NavigationStack {
                DoctorMoreView()
            }
            .tabItem { Label("More", systemImage: "ellipsis.circle") }
        }
    }
}

#Preview {
    DoctorShellView()
        .environment(AppEnvironment(route: .roleShell(.doctor)))
}
