import SwiftUI

@MainActor
@Observable
final class WalletOnboardingViewModel {
    var pasted = ""
    var generated: String?
    var fieldError: String?
    var serverError: String?
    var isSubmitting = false
    var linked = false

    var candidate: String? {
        if let generated { return generated }
        return WalletAddress.normalize(pasted)
    }

    func generate() {
        generated = WalletAddress.generate()
        pasted = generated ?? ""
        fieldError = nil
        serverError = nil
    }

    func submit(using environment: AppEnvironment) async {
        serverError = nil
        guard let address = WalletAddress.normalize(generated ?? pasted) else {
            fieldError = "Paste 0x and 40 hex characters"
            return
        }
        fieldError = nil
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            let response = try await environment.api.linkWallet(address: address)
            environment.session.applyLinkWallet(response)
            do {
                let refreshed = try await environment.api.me()
                environment.applyAuthenticated(refreshed)
                linked = true
            } catch {
                if (error as? APIError)?.isUnauthorized == true {
                    serverError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                    return
                }
                environment.routeAfterSession()
                linked = true
            }
        } catch {
            serverError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

struct WalletOnboardingView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var model = WalletOnboardingViewModel()

    private let pills = ["Account", "Role", "Wallet", "Dashboard"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    AuthStepIndicator(steps: pills, current: 2)
                    signedInCard
                    header
                    pasteField
                    if let generated = model.generated {
                        AddressMono(address: generated, truncate: false)
                    }
                    if let serverError = model.serverError {
                        MCErrorBanner(message: serverError)
                    }
                    MCButton(
                        title: "Link wallet to account",
                        systemImage: "link",
                        isLoading: model.isSubmitting
                    ) {
                        Task { await model.submit(using: environment) }
                    }
                    MCButton(title: "Generate demo wallet", systemImage: "sparkles", kind: .outline) {
                        model.generate()
                    }
                    Text("MediChain never stores clinical content on-chain. Your wallet only authorizes access grants and metadata references.")
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                .padding(20)
            }
            .background(MCScreenBackground())
            .navigationTitle("Wallet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Back") { environment.abandonWallet() }
                }
            }
        }
    }

    @ViewBuilder
    private var signedInCard: some View {
        if let user = environment.session.user {
            MCCard {
                VStack(spacing: 4) {
                    Text("Signed in as")
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                    Text(user.name)
                        .font(MCTypography.headline)
                    Text("Role: \(user.role.title)")
                        .font(MCTypography.footnote)
                        .foregroundStyle(MCPalette.primaryLight)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: model.linked ? "checkmark.circle.fill" : "wallet.pass.fill")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(
                    LinearGradient(
                        colors: [MCPalette.primaryLight, MCPalette.accentLight],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
                .frame(maxWidth: .infinity)
            Text(model.linked ? "Wallet linked" : "Connect your wallet")
                .font(MCTypography.title3)
                .frame(maxWidth: .infinity)
            Text("Paste 0x + 40 hex, or generate a demo address. No WalletConnect in v1 — the address is lowercase hex, not EIP-55.")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }

    private var pasteField: some View {
        MCTextField(
            title: "Wallet address",
            text: Binding(
                get: { model.pasted },
                set: { value in
                    model.pasted = value
                    model.generated = nil
                    model.fieldError = nil
                }
            ),
            prompt: "0x…",
            keyboard: .asciiCapable,
            error: model.fieldError
        )
        .textInputAutocapitalization(.never)
        .font(MCTypography.addressMono)
    }
}

#Preview {
    WalletOnboardingView()
        .environment(AppEnvironment(session: SessionStore(persisting: InMemorySessionStore())))
}
