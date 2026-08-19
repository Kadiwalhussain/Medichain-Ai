import SwiftUI
import UIKit

@MainActor
@Observable
final class EmergencyCardViewModel {
    var bloodGroup = ""
    var allergies = ""
    var chronicConditions = ""
    var currentMedications = ""
    var emergencyContact = ""
    var notes = ""

    var token: EmergencyTokenDTO?
    var hashes: CriticalInfoHashes?
    var published = false
    var isLoading = false
    var isSaving = false
    var fieldErrors: [Field: String] = [:]
    var serverError: String?
    var copied = false

    enum Field: Hashable {
        case bloodGroup, allergies, chronicConditions, currentMedications
    }

    func load(using environment: AppEnvironment) async {
        isLoading = true
        serverError = nil
        defer { isLoading = false }
        do {
            let response = try await environment.api.getCriticalInfo()
            apply(response)
        } catch {
            serverError = error.medichainDisplay
        }
    }

    func saveDraft(using environment: AppEnvironment) async {
        await submit(published: false, using: environment)
    }

    func publish(using environment: AppEnvironment) async {
        await submit(published: true, using: environment)
    }

    func qrURL(config: AppConfig) -> URL? {
        guard published, let token else { return nil }
        return EmergencyQR.url(token: token, config: config)
    }

    func copyURL(config: AppConfig) {
        guard let url = qrURL(config: config) else { return }
        UIPasteboard.general.string = url.absoluteString
        copied = true
    }

    private func submit(published nextPublished: Bool, using environment: AppEnvironment) async {
        fieldErrors = validate()
        serverError = nil
        guard fieldErrors.isEmpty else { return }

        isSaving = true
        defer { isSaving = false }
        do {
            let response = try await environment.api.putCriticalInfo(request(published: nextPublished))
            apply(response)
        } catch {
            serverError = error.medichainDisplay
        }
    }

    private func apply(_ response: CriticalInfoResponse) {
        if let info = response.info {
            bloodGroup = info.bloodGroup
            allergies = info.allergies
            chronicConditions = info.chronicConditions
            currentMedications = info.currentMedications
            emergencyContact = info.emergencyContact ?? ""
            notes = info.notes ?? ""
            published = info.published
        }
        token = response.token
        hashes = response.hashes
    }

    /// `published` is always sent — the server defaults omitted values to true.
    func request(published: Bool) -> CriticalInfoRequest {
        CriticalInfoRequest(
            bloodGroup: trimmed(bloodGroup),
            allergies: trimmed(allergies),
            chronicConditions: trimmed(chronicConditions),
            currentMedications: trimmed(currentMedications),
            emergencyContact: trimmed(emergencyContact),
            notes: trimmed(notes),
            published: published
        )
    }

    private func validate() -> [Field: String] {
        var errors: [Field: String] = [:]
        if trimmed(bloodGroup).isEmpty { errors[.bloodGroup] = "Blood group is required" }
        if trimmed(allergies).isEmpty { errors[.allergies] = "Allergies are required" }
        if trimmed(chronicConditions).isEmpty { errors[.chronicConditions] = "Chronic conditions are required" }
        if trimmed(currentMedications).isEmpty { errors[.currentMedications] = "Current medications are required" }
        return errors
    }

    private func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

struct EmergencyCardView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var model = EmergencyCardViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                MCSectionHeader(
                    eyebrow: "Critical subset only",
                    title: "Emergency Access",
                    subtitle: "Publish a critical-info card to show a QR. Emergency never unlocks vault files."
                )

                if model.isLoading {
                    VStack(spacing: 10) {
                        MCSkeleton(height: 180, cornerRadius: 16)
                        MCSkeleton(height: 88, cornerRadius: 12)
                    }
                    .accessibilityLabel("Loading emergency card")
                } else {
                    form
                    actions
                    qrSection
                }
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Emergency Access")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await model.load(using: environment) }
        .task { await model.load(using: environment) }
    }

    private var form: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Critical information")
                        .font(MCTypography.headline)
                    Spacer()
                    MCBadge(
                        title: model.published ? "Published" : "Draft",
                        tone: model.published ? .danger : .warning
                    )
                }
                Text("Blood group, allergies, conditions, and medications. Save a draft without publishing, or publish to show the QR.")
                    .font(MCTypography.footnote)
                    .foregroundStyle(.secondary)

                MCTextField(
                    title: "Blood group",
                    text: $model.bloodGroup,
                    prompt: "e.g. B+",
                    error: model.fieldErrors[.bloodGroup]
                )
                EmergencyTextArea(
                    title: "Allergies",
                    text: $model.allergies,
                    prompt: "e.g. Penicillin, Peanuts — or None known",
                    error: model.fieldErrors[.allergies]
                )
                EmergencyTextArea(
                    title: "Chronic conditions",
                    text: $model.chronicConditions,
                    prompt: "e.g. Type 2 diabetes, mild hypertension",
                    error: model.fieldErrors[.chronicConditions]
                )
                EmergencyTextArea(
                    title: "Current medications",
                    text: $model.currentMedications,
                    prompt: "e.g. Metformin 500mg BID; Lisinopril 10mg daily",
                    error: model.fieldErrors[.currentMedications]
                )
                MCTextField(
                    title: "Emergency contact (optional)",
                    text: $model.emergencyContact,
                    prompt: "Name · phone"
                )
                MCTextField(
                    title: "Notes (optional)",
                    text: $model.notes,
                    prompt: "Languages, bracelet, other"
                )
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            if let serverError = model.serverError {
                MCErrorBanner(
                    message: serverError,
                    retryTitle: "Try again",
                    retry: { Task { await model.load(using: environment) } }
                )
            }
            MCButton(
                title: "Save draft",
                kind: .outline,
                isLoading: model.isSaving
            ) {
                Task { await model.saveDraft(using: environment) }
            }
            MCButton(
                title: "Publish & show QR",
                systemImage: "qrcode",
                kind: .destructive,
                isLoading: model.isSaving
            ) {
                Task { await model.publish(using: environment) }
            }
        }
    }

    @ViewBuilder
    private var qrSection: some View {
        if let token = model.token, model.published, let url = model.qrURL(config: environment.config) {
            MCCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("ER QR code")
                            .font(MCTypography.headline)
                        Spacer()
                        MCBadge(title: token.active ? "Active token" : "Inactive", tone: token.active ? .success : .neutral)
                    }
                    Text("Physicians scan this URL, then claim a time-boxed critical card. Vault files stay locked.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)

                    if let image = EmergencyQR.image(payload: url.absoluteString) {
                        Image(uiImage: image)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 200, height: 200)
                            .padding(12)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .frame(maxWidth: .infinity)
                            .accessibilityLabel("Emergency access QR code")
                            .accessibilityHint("Doctors scan this to claim a time-limited critical card. Vault files stay locked.")
                    }

                    Text(url.absoluteString)
                        .font(MCTypography.addressMono)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)

                    MCButton(
                        title: model.copied ? "Copied" : "Copy link",
                        systemImage: "doc.on.doc",
                        kind: .outline
                    ) {
                        model.copyURL(config: environment.config)
                    }

                    if let hash = model.hashes?.payloadHash {
                        Text("payloadHash: \(hash)")
                            .font(MCTypography.addressMono)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }
            }
        } else {
            MCEmptyState(
                title: "No QR yet",
                message: "Save a draft or publish the card. The QR appears only after an explicit publish.",
                systemImage: "qrcode",
                accent: Color(hex: 0xE11D48)
            )
        }
    }
}

struct EmergencyTextArea: View {
    var title: String
    var text: Binding<String>
    var prompt: String
    var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(MCTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            TextField(prompt, text: text, axis: .vertical)
                .lineLimit(3...6)
                .font(MCTypography.callout)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                        .fill(.ultraThinMaterial)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                        .strokeBorder(
                            error == nil ? Color.primary.opacity(0.08) : Color(hex: 0xE11D48).opacity(0.7),
                            lineWidth: 1
                        )
                }
            if let error {
                Text(error)
                    .font(MCTypography.caption)
                    .foregroundStyle(Color(hex: 0xE11D48))
            }
        }
    }
}

#Preview {
    NavigationStack { EmergencyCardView() }
        .environment(AppEnvironment(route: .roleShell(.patient)))
}
