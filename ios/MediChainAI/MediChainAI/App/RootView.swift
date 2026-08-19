import SwiftUI

struct RootView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            switch environment.route {
            case .welcome:
                WelcomeView()
            case .auth(let mode):
                switch mode {
                case .login:
                    LoginView()
                case .register:
                    RegisterView()
                }
            case .wallet:
                WalletOnboardingView()
            case .roleShell(let role):
                roleShell(role)
            case .previewGallery:
                PreviewGalleryView()
            }
        }
        .tint(MCPalette.navTint(for: colorScheme))
        .animation(reduceMotion ? nil : .snappy(duration: 0.28), value: environment.route)
        .task {
            await environment.restoreSessionIfNeeded()
        }
    }

    @ViewBuilder
    private func roleShell(_ role: Role) -> some View {
        switch role {
        case .patient:
            PatientShellView()
        case .doctor:
            DoctorShellView()
        case .hospitalAdmin:
            HospitalShellView()
        }
    }
}

#Preview("Welcome") {
    RootView()
        .environment(AppEnvironment(session: SessionStore(persisting: InMemorySessionStore())))
}

#Preview("Patient shell") {
    RootView()
        .environment(AppEnvironment(route: .roleShell(.patient), session: SessionStore(persisting: InMemorySessionStore())))
}
