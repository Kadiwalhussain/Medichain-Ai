import SwiftUI

struct WalletPlaceholderView: View {
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    MCSectionHeader(
                        eyebrow: "Hybrid v1",
                        title: "Link a wallet",
                        subtitle: "Paste 0x + 40 hex, or generate a demo address. No WalletConnect in v1."
                    )
                    MCEmptyState(
                        title: "Wallet onboarding is next",
                        message: "PR2b adds paste + generate-demo, then POST /api/user/link-wallet. Hospital and doctor accounts still need a linked wallet.",
                        systemImage: "wallet.pass",
                        accent: MCPalette.accentLight
                    )
                    AddressMono(address: "0x0000000000000000000000000000000000000000", truncate: false)
                }
                .padding(20)
            }
            .background(MCScreenBackground())
            .navigationTitle("Wallet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Back") { environment.openWelcome() }
                }
            }
        }
    }
}

#Preview {
    WalletPlaceholderView()
        .environment(AppEnvironment())
}
