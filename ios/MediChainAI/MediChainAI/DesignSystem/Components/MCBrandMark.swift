import SwiftUI

struct MCBrandMark: View {
    var size: CGFloat = 36
    var showWordmark: Bool = false

    var body: some View {
        HStack(spacing: 10) {
            mark
            if showWordmark {
                wordmark
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("MediChain AI")
    }

    private var mark: some View {
        Image("BrandLogo")
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay {
                Circle()
                    .strokeBorder(MCPalette.primaryLight.opacity(0.22), lineWidth: 1)
            }
            .shadow(color: MCPalette.primaryLight.opacity(0.35), radius: 8, y: 2)
    }

    private var wordmark: some View {
        Text("MediChain")
            .font(MCTypography.display(18, weight: .semibold))
            + Text(" AI")
            .font(MCTypography.display(18, weight: .semibold))
            .foregroundColor(MCPalette.primaryLight)
    }
}

struct AddressMono: View {
    var address: String
    var truncate: Bool = true

    var body: some View {
        Text(display)
            .font(MCTypography.addressMono)
            .foregroundStyle(.secondary)
            .textSelection(.enabled)
            .accessibilityLabel("Wallet address \(address)")
    }

    private var display: String {
        guard truncate, address.count > 12 else { return address }
        return "\(address.prefix(6))…\(address.suffix(4))"
    }
}
