import SwiftUI

struct SettingsView: View {
    @Environment(AppEnvironment.self) private var environment
    @AppStorage("colorScheme") private var colorSchemeRaw = AppearancePreference.system.rawValue

    var body: some View {
        List {
            Section("Appearance") {
                Picker("Theme", selection: $colorSchemeRaw) {
                    ForEach(AppearancePreference.allCases) { option in
                        Label(option.title, systemImage: option.systemImage)
                            .tag(option.rawValue)
                    }
                }
                .pickerStyle(.inline)
            }
            Section("Wallet") {
                if let wallet = environment.session.user?.walletAddress, !wallet.isEmpty {
                    LabeledContent("Linked") {
                        AddressMono(address: wallet)
                    }
                }
                Button {
                    environment.openWallet()
                } label: {
                    Label(
                        environment.session.user?.walletAddress == nil ? "Link a wallet" : "Change wallet",
                        systemImage: "wallet.pass"
                    )
                }
            }
            #if DEBUG
            Section("DEBUG backend") {
                DebugBackendPicker()
                if let fixture = environment.api as? FixtureAPIClient {
                    Button("Reset fixture graph") {
                        Task { await fixture.reset() }
                    }
                }
            }
            #endif
            Section("App") {
                LabeledContent("Version", value: Bundle.main.shortVersion)
                LabeledContent("Backend", value: environment.config.backend.rawValue)
                LabeledContent("Chain ID", value: "\(environment.config.targetChainId)")
                if let email = environment.session.user?.email {
                    LabeledContent("Signed in", value: email)
                }
            }
            Section {
                Button(role: .destructive) {
                    environment.signOut()
                } label: {
                    Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                }
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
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
