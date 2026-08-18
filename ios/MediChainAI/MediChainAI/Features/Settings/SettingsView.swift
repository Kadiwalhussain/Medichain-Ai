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
                Button {
                    environment.openWallet()
                } label: {
                    Label("Wallet onboarding", systemImage: "wallet.pass")
                }
            }
            Section("App") {
                LabeledContent("Version", value: Bundle.main.shortVersion)
                LabeledContent("Backend", value: environment.config.backend.rawValue)
                LabeledContent("Chain ID", value: "\(environment.config.targetChainId)")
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
