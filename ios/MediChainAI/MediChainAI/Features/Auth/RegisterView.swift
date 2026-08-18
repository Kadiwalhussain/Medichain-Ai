import SwiftUI

@MainActor
@Observable
final class RegisterViewModel {
    var step = 0
    var name = ""
    var email = ""
    var password = ""
    var confirmPassword = ""
    var role: Role?
    var fieldErrors: [AuthValidation.Field: String] = [:]
    var roleError: String?
    var serverError: String?
    var isSubmitting = false

    func continueFromAccount() {
        fieldErrors = AuthValidation.accountErrors(
            name: name,
            email: email,
            password: password,
            confirm: confirmPassword
        )
        serverError = nil
        if fieldErrors.isEmpty { step = 1 }
    }

    func continueFromRole() {
        serverError = nil
        guard role != nil else {
            roleError = "Select how you will use MediChain AI"
            return
        }
        roleError = nil
        step = 2
    }

    func submit(using environment: AppEnvironment) async {
        guard let role else { return }
        isSubmitting = true
        serverError = nil
        defer { isSubmitting = false }
        let request = RegisterRequest(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            email: email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            password: password,
            confirmPassword: confirmPassword,
            role: role
        )
        do {
            _ = try await environment.api.register(request)
            let session = try await environment.api.login(email: request.email, password: password)
            environment.applyAuthenticated(session)
        } catch {
            serverError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

struct RegisterView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var model = RegisterViewModel()

    private let steps = ["Account", "Role", "Confirm"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    MCSectionHeader(
                        eyebrow: "Account",
                        title: "Create free account",
                        subtitle: "Three steps — account, role, then a wallet."
                    )
                    AuthStepIndicator(steps: steps, current: model.step)
                    if environment.config.backend != .next {
                        DebugBackendPicker()
                    }
                    stepContent
                    Button {
                        environment.openAuth(.login)
                    } label: {
                        Text("Already have an account? ")
                            .foregroundStyle(.secondary)
                        + Text("Sign in")
                            .foregroundStyle(MCPalette.primaryLight)
                            .fontWeight(.semibold)
                    }
                    .font(MCTypography.footnote)
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.plain)
                }
                .padding(20)
            }
            .background(MCScreenBackground())
            .navigationTitle("Register")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Back") { environment.openWelcome() }
                }
            }
            .animation(.snappy(duration: 0.24), value: model.step)
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch model.step {
        case 0:
            accountStep
        case 1:
            roleStep
        default:
            confirmStep
        }
    }

    private var accountStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            MCTextField(
                title: "Full name",
                text: $model.name,
                prompt: "Alex Rivera",
                contentType: .name,
                error: model.fieldErrors[.name]
            )
            MCTextField(
                title: "Email",
                text: $model.email,
                prompt: "you@example.com",
                keyboard: .emailAddress,
                contentType: .emailAddress,
                error: model.fieldErrors[.email]
            )
            MCTextField(
                title: "Password",
                text: $model.password,
                prompt: "Min. 8 chars, letter + number",
                isSecure: true,
                contentType: .newPassword,
                error: model.fieldErrors[.password]
            )
            MCTextField(
                title: "Confirm password",
                text: $model.confirmPassword,
                isSecure: true,
                contentType: .newPassword,
                error: model.fieldErrors[.confirmPassword]
            )
            MCButton(title: "Continue") {
                model.continueFromAccount()
            }
        }
    }

    private var roleStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Choose your role. This sets your dashboard and permission defaults.")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
            ForEach(Role.allCases) { role in
                Button {
                    model.role = role
                    model.roleError = nil
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: role.systemImage)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(
                                LinearGradient(
                                    colors: model.role == role
                                        ? [MCPalette.primaryLight, MCPalette.accentLight]
                                        : [MCPalette.primaryLight.opacity(0.45), MCPalette.primaryLight.opacity(0.3)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                        VStack(alignment: .leading, spacing: 4) {
                            Text(role.title)
                                .font(MCTypography.headline)
                                .foregroundStyle(.primary)
                            Text(role.description)
                                .font(MCTypography.footnote)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(model.role == role ? MCPalette.primaryLight.opacity(0.08) : Color.clear)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(
                                model.role == role ? MCPalette.primaryLight : Color.primary.opacity(0.1),
                                lineWidth: model.role == role ? 1.5 : 1
                            )
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(model.role == role ? [.isSelected] : [])
            }
            if let roleError = model.roleError {
                Text(roleError)
                    .font(MCTypography.caption)
                    .foregroundStyle(Color(hex: 0xE11D48))
            }
            HStack(spacing: 10) {
                MCButton(title: "Back", kind: .outline) { model.step = 0 }
                MCButton(title: "Continue") { model.continueFromRole() }
            }
        }
    }

    private var confirmStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            MCCard {
                VStack(spacing: 12) {
                    confirmRow("Name", model.name)
                    confirmRow("Email", model.email)
                    confirmRow("Role", model.role?.title ?? "—")
                }
            }
            Text("Next you'll connect a wallet so on-chain permissions can be signed from your account. No medical content is stored on-chain.")
                .font(MCTypography.caption)
                .foregroundStyle(.secondary)
            if let serverError = model.serverError {
                MCErrorBanner(message: serverError)
            }
            HStack(spacing: 10) {
                MCButton(title: "Back", kind: .outline, isLoading: model.isSubmitting) {
                    model.step = 1
                }
                MCButton(title: "Create account", isLoading: model.isSubmitting) {
                    Task { await model.submit(using: environment) }
                }
            }
        }
    }

    private func confirmRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(MCTypography.footnote)
                .fontWeight(.semibold)
                .multilineTextAlignment(.trailing)
        }
    }
}

#Preview {
    RegisterView()
        .environment(AppEnvironment(session: SessionStore(persisting: InMemorySessionStore())))
}
