import AVFoundation
import SwiftUI

@MainActor
@Observable
final class DoctorScanViewModel {
    var pasteText = ""
    var decision: EmergencyLinkDecision?
    var teaser: EmergencyTeaser?
    var duration: ClaimDuration = .default
    var reveal: EmergencyReveal?
    var claim: EmergencyClaimDTO?
    var isLoadingTeaser = false
    var isClaiming = false
    var error: String?
    var cameraAuthorized = false
    var cameraUnavailable = false

    private var lookupGeneration = 0

    var showsClaimControls: Bool {
        decision?.allowsClaim == true && reveal == nil
    }

    func prepareCamera() async {
        guard AVCaptureDevice.default(for: .video) != nil else {
            cameraUnavailable = true
            cameraAuthorized = false
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            cameraAuthorized = true
        case .notDetermined:
            cameraAuthorized = await AVCaptureDevice.requestAccess(for: .video)
            cameraUnavailable = !cameraAuthorized
        default:
            cameraAuthorized = false
            cameraUnavailable = true
        }
    }

    func applyRaw(_ raw: String, role: Role?, ownToken: String?, using environment: AppEnvironment) async {
        error = nil
        reveal = nil
        claim = nil
        teaser = nil
        decision = nil
        lookupGeneration += 1
        let generation = lookupGeneration
        // Cancelled lookups must not leave the skeleton up; a follow-up loadTeaser sets this again.
        isLoadingTeaser = false
        guard let token = EmergencyLinkParser.token(from: raw) else {
            error = "Enter a valid emergency token or /emergency/{token} URL."
            return
        }
        pasteText = token
        let next = EmergencyLinkParser.decide(token: token, role: role, ownToken: ownToken)
        decision = next
        await loadTeaser(token: token, generation: generation, using: environment)
    }

    func loadTeaser(token: String, generation: Int, using environment: AppEnvironment) async {
        isLoadingTeaser = true
        defer {
            if generation == lookupGeneration {
                isLoadingTeaser = false
            }
        }
        do {
            let result = try await environment.api.getEmergencyTeaser(token: token)
            guard generation == lookupGeneration, decision?.token == token else { return }
            teaser = result
        } catch {
            guard generation == lookupGeneration, decision?.token == token else { return }
            teaser = nil
            self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func claimAndReveal(using environment: AppEnvironment) async {
        guard let decision, decision.allowsClaim else {
            error = decision?.message ?? EmergencyCopy.hospitalNoClaim
            return
        }
        let token = decision.token
        guard let teaser, teaser.token == token else {
            error = "Token lookup is out of date. Scan or paste again."
            return
        }
        guard let wallet = environment.session.user?.walletAddress, !wallet.isEmpty else {
            error = "Link a provider wallet before claiming emergency access."
            return
        }
        guard teaser.criticalPublished else {
            error = EmergencyCopy.unpublished
            return
        }

        isClaiming = true
        error = nil
        defer { isClaiming = false }
        do {
            claim = try await environment.api.claimEmergency(
                EmergencyClaimRequest(
                    token: token,
                    providerWallet: wallet,
                    durationSeconds: duration.rawValue,
                    txHash: nil,
                    chainId: nil
                )
            )
            reveal = try await environment.api.revealEmergency(token: token, providerWallet: wallet)
        } catch {
            self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func resetReveal() {
        reveal = nil
        claim = nil
        error = nil
    }
}

struct DoctorScanView: View {
    var isTabVisible: Bool = true
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.scenePhase) private var scenePhase
    @State private var model = DoctorScanViewModel()

    private var scannerActive: Bool {
        isTabVisible && model.cameraAuthorized && scenePhase == .active
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MCSectionHeader(
                    eyebrow: "Doctor only",
                    title: "Scan / paste token",
                    subtitle: "Scan or paste an emergency token. Hospital admin has no claim UI."
                )
                scanner
                paste
                if let error = model.error {
                    MCErrorBanner(message: error)
                }
                if model.isLoadingTeaser {
                    MCSkeleton(height: 96, cornerRadius: 16)
                }
                if let teaser = model.teaser, let decision = model.decision, teaser.token == decision.token {
                    result(teaser: teaser, decision: decision)
                }
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Scan")
        .navigationBarTitleDisplayMode(.inline)
        .task { await model.prepareCamera() }
    }

    private var scanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Camera")
                .font(MCTypography.headline)
            ZStack {
                if model.cameraAuthorized {
                    QRScannerView(isActive: scannerActive) { code in
                        Task {
                            await model.applyRaw(
                                code,
                                role: environment.session.user?.role,
                                ownToken: nil,
                                using: environment
                            )
                        }
                    }
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "qrcode.viewfinder")
                            .font(.largeTitle)
                            .foregroundStyle(Color(hex: 0xFB7185))
                        Text(model.cameraUnavailable
                             ? "Camera unavailable — paste a token."
                             : "Camera access is needed to scan an emergency QR.")
                            .font(MCTypography.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(20)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 220)
            .background(Color.black, in: RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous))
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous))
            .accessibilityLabel("Emergency QR scanner")
        }
    }

    private var paste: some View {
        VStack(alignment: .leading, spacing: 10) {
            MCTextField(
                title: "Paste token or URL",
                text: $model.pasteText,
                prompt: "demo-emergency-token-ayesha",
                keyboard: .asciiCapable
            )
            .textInputAutocapitalization(.never)
            MCButton(title: "Look up token", systemImage: "doc.on.clipboard", kind: .outline) {
                Task {
                    await model.applyRaw(
                        model.pasteText,
                        role: environment.session.user?.role,
                        ownToken: nil,
                        using: environment
                    )
                }
            }
        }
    }

    @ViewBuilder
    private func result(teaser: EmergencyTeaser, decision: EmergencyLinkDecision) -> some View {
        if let reveal = model.reveal {
            VStack(alignment: .leading, spacing: 12) {
                CriticalCardView(
                    critical: reveal.critical,
                    expiresAt: reveal.claim?.expiresAt ?? model.claim?.expiresAt,
                    patientName: teaser.patientName
                )
                MCButton(title: "Scan another", kind: .outline) {
                    model.resetReveal()
                }
            }
        } else {
            EmergencyTeaserCard(
                teaser: teaser,
                message: decision.message,
                allowsClaim: decision.allowsClaim
            )
            if decision.allowsClaim {
                claimControls
            }
        }
    }

    private var claimControls: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Claim duration")
                    .font(MCTypography.headline)
                Text("Time-boxed critical card only. This never adds vault files.")
                    .font(MCTypography.footnote)
                    .foregroundStyle(.secondary)
                ForEach(ClaimDuration.allCases) { option in
                    Button {
                        model.duration = option
                    } label: {
                        HStack {
                            Text(option.title)
                                .font(MCTypography.callout)
                                .foregroundStyle(.primary)
                            Spacer()
                            if model.duration == option {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color(hex: 0xE11D48))
                            }
                        }
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(option.accessibilityLabel)
                    .accessibilityAddTraits(model.duration == option ? [.isSelected] : [])
                }
                MCButton(
                    title: "Claim emergency access",
                    systemImage: "light.beacon.max",
                    kind: .destructive,
                    isLoading: model.isClaiming
                ) {
                    Task { await model.claimAndReveal(using: environment) }
                }
                .disabled(model.teaser?.criticalPublished != true || model.teaser?.token != model.decision?.token)
            }
        }
    }
}

#Preview {
    NavigationStack { DoctorScanView() }
        .environment(AppEnvironment(route: .roleShell(.doctor)))
}
