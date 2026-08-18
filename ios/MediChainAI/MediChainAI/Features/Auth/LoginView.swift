import SwiftUI

@MainActor
@Observable
final class LoginViewModel {
    var email = ""
    var password = ""
    var emailError: String?
    var passwordError: String?
    var serverError: String?
    var isSubmitting = false

    func submit(using environment: AppEnvironment) async {
        emailError = AuthValidation.emailError(email)
        passwordError = AuthValidation.loginPasswordError(password)
        serverError = nil
        guard emailError == nil, passwordError == nil else { return }

        isSubmitting = true
        defer { isSubmitting = false }
        do {
            let session = try await environment.api.login(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
                password: password
            )
            environment.applyAuthenticated(session)
        } catch {
            serverError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

struct LoginView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var model = LoginViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    MCSectionHeader(
                        eyebrow: "Welcome back",
                        title: "Sign in",
                        subtitle: "Use your MediChain email. Demo password is Demo1234."
                    )
                    if environment.config.backend != .next {
                        DebugBackendPicker()
                    }
                    MCTextField(
                        title: "Email",
                        text: $model.email,
                        prompt: "patient@demo.medichain",
                        keyboard: .emailAddress,
                        contentType: .username,
                        error: model.emailError
                    )
                    .textInputAutocapitalization(.never)
                    MCTextField(
                        title: "Password",
                        text: $model.password,
                        prompt: "Demo1234",
                        isSecure: true,
                        contentType: .password,
                        error: model.passwordError
                    )
                    if let serverError = model.serverError {
                        MCErrorBanner(message: serverError)
                    }
                    MCButton(title: "Sign in", isLoading: model.isSubmitting) {
                        Task { await model.submit(using: environment) }
                    }
                    demoHint
                    Button {
                        environment.openAuth(.register)
                    } label: {
                        Text("New to MediChain? ")
                            .foregroundStyle(.secondary)
                        + Text("Create an account")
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
            .navigationTitle("Sign in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Back") { environment.openWelcome() }
                }
            }
        }
    }

    private var demoHint: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("Demo accounts")
                    .font(MCTypography.headline)
                Text("Password for all: Demo1234")
                    .font(MCTypography.footnote)
                    .foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 4) {
                    Text("patient@demo.medichain (patient)")
                    Text("doctor@demo.medichain (doctor)")
                    Text("hospital@demo.medichain (hospital)")
                }
                .font(MCTypography.addressMono)
            }
        }
    }
}

#Preview {
    LoginView()
        .environment(AppEnvironment(session: SessionStore(persisting: InMemorySessionStore())))
}
