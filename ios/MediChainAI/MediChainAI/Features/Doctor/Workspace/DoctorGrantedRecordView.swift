import SwiftUI

@MainActor
@Observable
final class DoctorGrantedRecordViewModel {
    var record: MedicalRecordDTO?
    var isLoading = false
    var deniedMessage: String?
    var errorMessage: String?

    func load(recordId: String, environment: AppEnvironment) async {
        isLoading = record == nil
        deniedMessage = nil
        errorMessage = nil
        defer { isLoading = false }
        do {
            let detail = try await environment.api.getRecord(id: recordId)
            record = detail.record.asMedicalRecordDTO
        } catch let error as APIError where error.isAccessDenied {
            deniedMessage = error.errorDescription ?? "Access Denied"
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

struct DoctorGrantedRecordView: View {
    var preview: ProviderRecordDTO

    @Environment(AppEnvironment.self) private var environment
    @State private var model = DoctorGrantedRecordViewModel()

    var body: some View {
        Group {
            if let record = model.record {
                RecordDetailView(record: record)
            } else {
                placeholder
            }
        }
        .task {
            await model.load(recordId: preview.id, environment: environment)
        }
    }

    private var placeholder: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MCRecordTypeChip(type: preview.recordType)
                Text(preview.title)
                    .font(MCTypography.title3)
                if model.isLoading {
                    VStack(spacing: 10) {
                        ProgressView()
                        Text("Checking grant → loading record…")
                            .font(MCTypography.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(24)
                } else if let deniedMessage = model.deniedMessage {
                    denied(deniedMessage)
                } else if let errorMessage = model.errorMessage {
                    MCErrorBanner(message: errorMessage)
                    MCButton(title: "Retry", kind: .outline) {
                        Task { await model.load(recordId: preview.id, environment: environment) }
                    }
                }
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle(preview.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func denied(_ message: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "lock.slash")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(Color(hex: 0xE11D48))
            Text("Access Denied")
                .font(MCTypography.headline)
                .foregroundStyle(Color(hex: 0x9F1239))
            Text(message)
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Text("MC-403-ACCESS · Ciphertext was not decrypted.")
                .font(MCTypography.caption)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            Color(hex: 0xF43F5E).opacity(0.08),
            in: RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Access denied. \(message)")
    }
}
