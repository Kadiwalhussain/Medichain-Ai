import SwiftUI

@main
struct MediChainAIApp: App {
    @State private var environment = AppEnvironment()
    @AppStorage("colorScheme") private var colorSchemeRaw = AppearancePreference.system.rawValue

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(environment)
                .preferredColorScheme(appearance.colorScheme)
        }
    }

    private var appearance: AppearancePreference {
        AppearancePreference(rawValue: colorSchemeRaw) ?? .system
    }
}
