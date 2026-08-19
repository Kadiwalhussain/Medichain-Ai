import SwiftUI

struct SettingsView: View {
    @Environment(AppEnvironment.self) private var environment
    @AppStorage("colorScheme") private var colorSchemeRaw = AppearancePreference.system.rawValue
    @State private var confirmSignOut = false
    @State private var confirmReset = false
    @State private var resetNotice: String?

    var body: some View {
        List {
            Section {
                Picker("Theme", selection: $colorSchemeRaw) {
                    ForEach(AppearancePreference.allCases) { option in
                        Label(option.title, systemImage: option.systemImage)
                            .tag(option.rawValue)
                    }
                }
                .pickerStyle(.inline)
                .accessibilityLabel("Appearance")
            } header: {
                Text("Appearance")
            } footer: {
                Text("Type sizes follow Dynamic Type through extra-extra-extra-large. Reduce Motion skips mesh orbit, landing count-up, chain ticker, hero pulse, and route animation.")
            }

            Section("Wallet") {
                if let wallet = environment.session.user?.walletAddress, !wallet.isEmpty {
                    LabeledContent("Linked") {
                        AddressMono(address: wallet)
                    }
                } else {
                    Text("No wallet linked. Audit, grants, and emergency claim need one.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                }
                Button {
                    environment.openWallet()
                } label: {
                    Label(
                        environment.session.user?.walletAddress == nil ? "Link a wallet" : "Change wallet",
                        systemImage: "wallet.pass"
                    )
                }
                .accessibilityHint("Opens hybrid wallet onboarding. Paste a 0x address or generate a demo wallet.")
            }

            #if DEBUG
            Section {
                DebugBackendPicker()
                if environment.api is FixtureAPIClient {
                    Button("Reset fixture graph") {
                        confirmReset = true
                    }
                    .accessibilityHint("Restores bundled demo accounts, grants, and emergency tokens. In-session uploads are discarded.")
                    if let resetNotice {
                        Text(resetNotice)
                            .font(MCTypography.footnote)
                            .foregroundStyle(MCPalette.accentLight)
                    }
                }
            } header: {
                Text("DEBUG backend")
            } footer: {
                Text("Fixture is bundled and works without Node. Next talks to MEDICHAIN_API_BASE_URL. Mongo is a stub.")
            }
            #endif

            Section {
                LabeledContent("Version", value: Bundle.main.shortVersion)
                LabeledContent("Backend", value: environment.config.backend.rawValue)
                LabeledContent("Chain ID", value: "\(environment.config.targetChainId)")
                if let email = environment.session.user?.email {
                    LabeledContent("Signed in", value: email)
                }
                if let role = environment.session.user?.role {
                    LabeledContent("Role", value: role.title)
                }
            } header: {
                Text("App")
            } footer: {
                Text(Copy.prototypeHonesty)
            }

            Section {
                Button(role: .destructive) {
                    confirmSignOut = true
                } label: {
                    Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                }
                .accessibilityHint("Clears the Keychain session, decrypt cache, and this account’s metadata.")
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Sign out?", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) {
                environment.signOut()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This clears the session, in-memory keys, and cached metadata for this account.")
        }
        .confirmationDialog(
            "Reset fixture graph?",
            isPresented: $confirmReset,
            titleVisibility: .visible
        ) {
            Button("Reset demo data", role: .destructive) {
                Task {
                    await environment.resetFixtureGraph()
                    resetNotice = "Fixture graph restored. Pull to refresh lists."
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Restores Ayesha / Hassan / City Hospital seed data. Uploads and grants from this session are discarded.")
        }
    }
}

struct AppearanceMenu: View {
    @AppStorage("colorScheme") private var colorSchemeRaw = AppearancePreference.system.rawValue

    var body: some View {
        Menu {
            ForEach(AppearancePreference.allCases) { option in
                Button {
                    colorSchemeRaw = option.rawValue
                } label: {
                    Label(option.title, systemImage: option.systemImage)
                }
            }
        } label: {
            Image(systemName: "circle.lefthalf.filled")
                .accessibilityLabel("Appearance")
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(AppEnvironment())
}
