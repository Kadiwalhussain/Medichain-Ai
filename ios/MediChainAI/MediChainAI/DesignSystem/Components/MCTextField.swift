import SwiftUI

struct MCTextField: View {
    var title: String
    var text: Binding<String>
    var prompt: String = ""
    var isSecure: Bool = false
    var keyboard: UIKeyboardType = .default
    var contentType: UITextContentType?
    var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(MCTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            Group {
                if isSecure {
                    SecureField(prompt, text: text)
                } else {
                    TextField(prompt, text: text)
                        .keyboardType(keyboard)
                        .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                        .autocorrectionDisabled(keyboard == .emailAddress || keyboard == .asciiCapable)
                }
            }
            .textContentType(contentType)
            .font(MCTypography.callout)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
            .overlay {
                RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                    .strokeBorder(error == nil ? Color.primary.opacity(0.08) : Color(hex: 0xE11D48).opacity(0.7), lineWidth: 1)
            }
            if let error {
                Text(error)
                    .font(MCTypography.caption)
                    .foregroundStyle(Color(hex: 0xE11D48))
            }
        }
    }
}

struct MCErrorBanner: View {
    var message: String

    var body: some View {
        Text(message)
            .font(MCTypography.footnote)
            .foregroundStyle(Color(hex: 0x9F1239))
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color(hex: 0xF43F5E).opacity(0.12),
                in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
            )
    }
}

struct AuthStepIndicator: View {
    var steps: [String]
    var current: Int

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, label in
                let done = index < current
                let active = index == current
                VStack(spacing: 8) {
                    HStack(spacing: 0) {
                        if index > 0 {
                            Rectangle()
                                .fill(done || active ? MCPalette.primaryLight : Color.primary.opacity(0.12))
                                .frame(height: 2)
                        }
                        Text("\(index + 1)")
                            .font(MCTypography.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(done || active ? Color.white : Color.secondary)
                            .frame(width: 28, height: 28)
                            .background(
                                Circle().fill(done || active ? MCPalette.primaryLight : Color.primary.opacity(0.08))
                            )
                        if index < steps.count - 1 {
                            Rectangle()
                                .fill(done ? MCPalette.primaryLight : Color.primary.opacity(0.12))
                                .frame(height: 2)
                        }
                    }
                    Text(label)
                        .font(.system(size: 11, weight: active ? .semibold : .medium))
                        .foregroundStyle(active ? Color.primary : Color.secondary)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(current + 1) of \(steps.count), \(steps[current])")
    }
}

struct DebugBackendPicker: View {
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        #if DEBUG
        VStack(alignment: .leading, spacing: 8) {
            Text("DEBUG backend")
                .font(MCTypography.caption)
                .foregroundStyle(.secondary)
            Picker("Backend", selection: backendBinding) {
                ForEach(APIBackend.allCases, id: \.self) { backend in
                    Text(backend.rawValue).tag(backend)
                }
            }
            .pickerStyle(.segmented)
            Text(hint)
                .font(MCTypography.caption)
                .foregroundStyle(.secondary)
        }
        #else
        EmptyView()
        #endif
    }

    #if DEBUG
    private var backendBinding: Binding<APIBackend> {
        Binding(
            get: { environment.config.backend },
            set: { environment.setBackend($0) }
        )
    }

    private var hint: String {
        switch environment.config.backend {
        case .fixture:
            return "Bundled demo accounts. Try demo or sign in with patient@ / doctor@ / hospital@demo.medichain."
        case .next:
            return "Calls \(environment.config.apiBaseURL.host ?? "Next.js") with Bearer + X-MediChain-Client."
        case .mongo:
            return "Mongo is a stub and always throws notConfigured."
        }
    }
    #endif
}
