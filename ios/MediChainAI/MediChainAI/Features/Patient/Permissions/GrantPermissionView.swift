import SwiftUI

struct GrantPermissionView: View {
    var doctors: [PermissionDoctorDTO]
    var records: [PermissionRecordDTO]
    var ownWallet: String?
    var isOffline: Bool
    var onGrant: (PermissionActionRequest) async -> String?

    @Environment(\.dismiss) private var dismiss
    @State private var providerWallet = ""
    @State private var recordId = PermissionScopeID.allRecords
    @State private var fieldError: String?
    @State private var serverError: String?
    @State private var isSubmitting = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Choose a doctor (or paste a wallet) and the scope of access.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)

                    if isOffline {
                        MCErrorBanner(message: "You're offline. Grant is disabled until the path is satisfied.")
                    }

                    if !doctors.isEmpty {
                        doctorPicker
                    }

                    MCTextField(
                        title: "Provider wallet",
                        text: $providerWallet,
                        prompt: "0x…",
                        keyboard: .asciiCapable,
                        error: fieldError
                    )
                    .font(MCTypography.addressMono)

                    scopePicker

                    if let serverError {
                        MCErrorBanner(message: serverError)
                    }

                    MCButton(
                        title: "Grant access",
                        systemImage: "plus",
                        isLoading: isSubmitting
                    ) {
                        Task { await submit() }
                    }
                    .disabled(isOffline)
                }
                .padding(20)
            }
            .background(MCScreenBackground())
            .navigationTitle("Grant access")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private var doctorPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Quick pick — registered doctors")
                .font(MCTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            FlexibleDoctorChips(
                doctors: doctors,
                selectedWallet: providerWallet,
                onPick: pickDoctor
            )
        }
    }

    private var scopePicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Scope")
                .font(MCTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            Picker("Scope", selection: $recordId) {
                Text("All records (vault-wide)").tag(PermissionScopeID.allRecords)
                ForEach(records) { record in
                    Text("\(record.title) (\(record.type))").tag(record.id)
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
            .overlay {
                RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            }
            .accessibilityLabel("Access scope")
        }
    }

    private func pickDoctor(_ doctor: PermissionDoctorDTO) {
        guard let wallet = doctor.walletAddress, !wallet.isEmpty else {
            fieldError = "That doctor has no linked wallet."
            return
        }
        providerWallet = wallet
        fieldError = nil
        serverError = nil
    }

    private func submit() async {
        fieldError = nil
        serverError = nil
        guard !isOffline else {
            serverError = "You're offline. Grant is disabled until the path is satisfied."
            return
        }
        guard let wallet = WalletAddress.normalize(providerWallet) else {
            fieldError = "Enter a valid provider wallet (0x…)"
            return
        }
        if let own = ownWallet.flatMap(WalletAddress.normalize), own == wallet {
            fieldError = "Cannot grant access to your own wallet"
            return
        }
        isSubmitting = true
        defer { isSubmitting = false }
        let error = await onGrant(
            PermissionActionRequest(
                action: "grant",
                providerWallet: wallet,
                recordId: recordId,
                meta: nil
            )
        )
        if let error {
            serverError = error
        } else {
            dismiss()
        }
    }
}

private struct FlexibleDoctorChips: View {
    var doctors: [PermissionDoctorDTO]
    var selectedWallet: String
    var onPick: (PermissionDoctorDTO) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(doctors) { doctor in
                    let selected = matches(doctor)
                    Button {
                        onPick(doctor)
                    } label: {
                        Text(doctor.name)
                            .font(MCTypography.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .foregroundStyle(selected ? MCPalette.primaryLight : Color.secondary)
                            .background(
                                Capsule().fill(selected ? MCPalette.primaryLight.opacity(0.12) : Color.primary.opacity(0.05))
                            )
                            .overlay {
                                Capsule().strokeBorder(
                                    selected ? MCPalette.primaryLight.opacity(0.4) : Color.primary.opacity(0.08),
                                    lineWidth: 1
                                )
                            }
                    }
                    .buttonStyle(.plain)
                    .disabled(doctor.walletAddress == nil)
                    .accessibilityLabel("Pick \(doctor.name)")
                    .accessibilityAddTraits(selected ? [.isSelected] : [])
                }
            }
        }
    }

    private func matches(_ doctor: PermissionDoctorDTO) -> Bool {
        guard let wallet = doctor.walletAddress.flatMap(WalletAddress.normalize) else { return false }
        return WalletAddress.normalize(selectedWallet) == wallet
    }
}
