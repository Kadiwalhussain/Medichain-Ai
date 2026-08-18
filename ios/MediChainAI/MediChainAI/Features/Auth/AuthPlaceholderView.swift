import SwiftUI

struct AuthPlaceholderView: View {
    var mode: AuthPlaceholderMode
    @Environment(AppEnvironment.self) private var environment
    @State private var showDemoRoles = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    MCSectionHeader(
                        eyebrow: mode == .register ? "Account" : "Welcome back",
                        title: mode == .register ? "Create free account" : "Sign in",
                        subtitle: mode == .register
                            ? "Three steps — account, role, then a wallet. Sign-in is not connected yet."
                            : "Use your MediChain email. This screen does not call the network yet."
                    )
                    MCEmptyState(
                        title: mode == .register ? "Registration is coming" : "Sign-in is coming",
                        message: "Create an account or sign in to open your vault. Try a demo role to explore the shells now.",
                        systemImage: mode == .register ? "person.badge.plus" : "person.crop.circle",
                        actionTitle: "Try demo",
                        action: { showDemoRoles = true }
                    )
                    if mode == .register {
                        VStack(spacing: 10) {
                            ForEach(Role.allCases) { role in
                                HStack(spacing: 12) {
                                    Image(systemName: role.systemImage)
                                        .foregroundStyle(MCPalette.primaryLight)
                                        .frame(width: 28)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(role.title)
                                            .font(MCTypography.headline)
                                        Text(role.description)
                                            .font(MCTypography.footnote)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(MCScreenBackground())
            .navigationTitle(mode == .register ? "Register" : "Sign in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Back") { environment.openWelcome() }
                }
            }
            .sheet(isPresented: $showDemoRoles) {
                DemoRoleSheet { role in
                    showDemoRoles = false
                    environment.enterDemo(role: role)
                }
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
        }
    }
}

#Preview {
    AuthPlaceholderView(mode: .register)
        .environment(AppEnvironment())
}
