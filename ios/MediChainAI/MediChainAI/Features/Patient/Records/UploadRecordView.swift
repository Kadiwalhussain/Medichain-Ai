import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

@MainActor
@Observable
final class UploadRecordModel {
    var title = ""
    var type: RecordType = .other
    var facility = "Patient upload"
    var fileName: String?
    var mimeType = "application/octet-stream"
    var fileSize = 0
    var plaintext: Data?
    var step: UploadStep = .idle
    var progressDetail = ""
    var errorMessage: String?
    var localError: String?
    var cellularWarning = false
    var photoItem: PhotosPickerItem?

    var isBusy: Bool {
        switch step {
        case .encrypting, .uploading, .saving, .confirming: return true
        default: return false
        }
    }

    func accept(data: Data, fileName: String, mimeType: String, isCellular: Bool) {
        if data.count > RecordCrypto.maxPlaintextBytes {
            localError = "File must be 20 MB or smaller."
            plaintext = nil
            return
        }
        localError = nil
        errorMessage = nil
        plaintext = data
        self.fileName = fileName
        self.mimeType = mimeType.isEmpty ? inferredMime(from: fileName) : mimeType
        fileSize = data.count
        cellularWarning = isCellular && data.count > RecordCrypto.cellularWarnBytes
        let clean = (fileName as NSString)
            .deletingPathExtension
            .replacingOccurrences(of: "[_-]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        title = String(clean.prefix(120)).isEmpty ? "Medical record" : String(clean.prefix(120))
        type = inferredType(fileName: fileName, mimeType: self.mimeType)
    }

    func submit(using environment: AppEnvironment) async {
        guard environment.path.isSatisfied else {
            localError = "You're offline. Uploads are disabled until the path is satisfied."
            return
        }
        guard let plaintext, let fileName else {
            localError = "Choose a file to continue."
            return
        }
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            localError = "Enter a title."
            return
        }
        guard let wallet = environment.session.user?.walletAddress, !wallet.isEmpty else {
            localError = "Link a wallet before uploading records."
            return
        }
        localError = nil
        errorMessage = nil
        do {
            step = .encrypting
            progressDetail = "Encrypting with AES-GCM…"
            let encrypted = try environment.crypto.encrypt(
                plaintext: plaintext,
                mimeType: mimeType,
                fileName: fileName
            )

            step = .uploading
            progressDetail = "Uploading encrypted blob to IPFS…"
            let envelopeName = "\(fileName).enc.json"
            let pin = try await environment.api.uploadEncryptedEnvelope(encrypted.envelope, fileName: envelopeName)

            step = .saving
            progressDetail = "Saving metadata & wrapping key…"
            let created = try await environment.api.createRecord(
                CreateRecordRequest(
                    title: trimmedTitle,
                    type: type,
                    facility: facility.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? "Patient upload"
                        : facility.trimmingCharacters(in: .whitespacesAndNewlines),
                    provider: nil,
                    summary: nil,
                    mimeType: encrypted.payload.mimeType,
                    fileName: encrypted.payload.fileName,
                    fileSize: fileSize,
                    ipfsCid: pin.cid,
                    aesKeyRawBase64: encrypted.keyRawBase64,
                    iv: encrypted.payload.iv,
                    patientWallet: wallet.lowercased()
                )
            )

            step = .confirming
            progressDetail = "Confirming hybrid write…"
            let patched = try await environment.api.patchRecord(
                id: created.id,
                PatchRecordRequest(status: .confirmed, txHash: nil, chainId: environment.config.targetChainId)
            )
            var finalized = created
            if let status = RecordStatus(rawValue: patched.status) {
                finalized.status = status
            }
            finalized.chainId = patched.chainId ?? environment.config.targetChainId
            finalized.txHash = patched.txHash
            step = .done
            progressDetail = "Encrypted and stored (hybrid confirm)."
            onComplete?(finalized)
        } catch {
            step = .error
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    var onComplete: ((MedicalRecordDTO) -> Void)?

    func reset() {
        title = ""
        type = .other
        facility = "Patient upload"
        fileName = nil
        mimeType = "application/octet-stream"
        fileSize = 0
        plaintext = nil
        step = .idle
        progressDetail = ""
        errorMessage = nil
        localError = nil
        cellularWarning = false
        photoItem = nil
        onComplete = nil
    }

    private func inferredMime(from fileName: String) -> String {
        switch (fileName as NSString).pathExtension.lowercased() {
        case "pdf": return "application/pdf"
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "txt": return "text/plain"
        default: return "application/octet-stream"
        }
    }

    private func inferredType(fileName: String, mimeType: String) -> RecordType {
        let n = fileName.lowercased()
        if n.contains("lab") || n.contains("blood") { return .lab }
        if n.contains("rx") || n.contains("prescri") { return .prescription }
        if n.contains("xray") || n.contains("mri") || n.contains("scan") { return .imaging }
        if n.contains("discharge") { return .discharge }
        if mimeType.hasPrefix("image/") { return .imaging }
        if n.contains("lab") || mimeType == "application/pdf" { return n.contains("lab") ? .lab : .other }
        return .other
    }
}

struct UploadRecordView: View {
    var onUploaded: (MedicalRecordDTO) -> Void
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    @State private var model = UploadRecordModel()
    @State private var showImporter = false

    private let steps: [UploadStep] = [.encrypting, .uploading, .saving, .confirming, .done]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if environment.path.isOffline {
                        OfflineBanner(isOffline: true, cachedAt: nil)
                    }
                    Text("Files are encrypted on your iPhone before upload. The service stores ciphertext and a wrapped key. Only you and people you grant can unlock.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)

                    if model.step != .idle {
                        stepper
                    }

                    if model.step != .done {
                        picker
                        if let fileName = model.fileName {
                            fileChip(fileName)
                        }
                        fields
                        hybridNote
                        if model.cellularWarning {
                            Text("This file is over 15 MB on cellular. Upload may be slow.")
                                .font(MCTypography.caption)
                                .foregroundStyle(Color(hex: 0x92400E))
                                .padding(10)
                                .background(Color(hex: 0xF59E0B).opacity(0.14), in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous))
                        }
                        if let message = model.localError ?? (model.step == .idle ? model.errorMessage : nil) {
                            MCErrorBanner(message: message)
                        }
                    } else {
                        doneCard
                    }
                }
                .padding(20)
            }
            .background(MCScreenBackground())
            .navigationTitle("Upload record")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(model.isBusy)
                }
            }
            .safeAreaInset(edge: .bottom) {
                footer
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.image, .pdf, .plainText],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
            .onChange(of: model.photoItem) { _, item in
                Task { await loadPhoto(item) }
            }
        }
        .interactiveDismissDisabled(model.isBusy)
        .onAppear { model.onComplete = onUploaded }
    }

    private var stepper: some View {
        VStack(spacing: 10) {
            HStack(spacing: 0) {
                ForEach(Array(steps.enumerated()), id: \.element) { index, step in
                    let activeIndex = steps.firstIndex(of: model.step) ?? (model.step == .error ? -1 : steps.count)
                    let done = model.step == .done || (activeIndex >= 0 && index < activeIndex)
                    let current = step == model.step || (model.step == .done && index == steps.count - 1)
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(done || current ? MCPalette.primaryLight : Color.primary.opacity(0.08))
                                .frame(width: 28, height: 28)
                            if done && !current {
                                Image(systemName: "checkmark")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                            } else if current && model.step != .done {
                                ProgressView().tint(.white).scaleEffect(0.7)
                            } else {
                                Text("\(index + 1)")
                                    .font(MCTypography.caption)
                                    .foregroundStyle(done || current ? Color.white : Color.secondary)
                            }
                        }
                        Text(step.title)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            if !model.progressDetail.isEmpty {
                Text(model.progressDetail)
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
            if model.step == .error, let errorMessage = model.errorMessage {
                MCErrorBanner(message: errorMessage)
            }
        }
        .padding(12)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous))
    }

    private var picker: some View {
        VStack(spacing: 12) {
            Button {
                if !model.isBusy { showImporter = true }
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: "arrow.up.doc")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(MCPalette.primaryLight, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    Text("Choose a PDF, photo, or text file")
                        .font(MCTypography.headline)
                    Text("Encrypted before upload · max 20 MB")
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
                .overlay {
                    RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous)
                        .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [7, 5]))
                        .foregroundStyle(MCPalette.primaryLight.opacity(0.35))
                }
            }
            .buttonStyle(.plain)
            .disabled(model.isBusy)

            PhotosPicker(
                selection: $model.photoItem,
                matching: .images,
                photoLibrary: .shared()
            ) {
                Label("Choose from Photos", systemImage: "photo")
                    .font(MCTypography.footnote)
            }
            .disabled(model.isBusy)
        }
    }

    private func fileChip(_ name: String) -> some View {
        HStack {
            Image(systemName: "doc.text")
                .foregroundStyle(MCPalette.primaryLight)
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(MCTypography.headline)
                    .lineLimit(1)
                Text("\(MCFormat.fileSize(model.fileSize)) · \(model.mimeType)")
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if !model.isBusy {
                Button {
                    model.plaintext = nil
                    model.fileName = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel("Remove file")
            }
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous))
    }

    private var fields: some View {
        VStack(spacing: 12) {
            MCTextField(title: "Title", text: $model.title, prompt: "e.g. Lipid panel — Mar 2026")
                .disabled(model.isBusy)
            VStack(alignment: .leading, spacing: 6) {
                Text("Type")
                    .font(MCTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                Picker("Type", selection: $model.type) {
                    ForEach(RecordType.allCases) { type in
                        Text(type.title).tag(type)
                    }
                }
                .pickerStyle(.menu)
                .disabled(model.isBusy)
            }
            MCTextField(title: "Facility", text: $model.facility, prompt: "Patient upload")
                .disabled(model.isBusy)
        }
    }

    private var hybridNote: some View {
        Text("Offline chain mode: PatientRecords contract is unset — upload still encrypts and pins, then confirms hybrid with chainId \(environment.config.targetChainId).")
            .font(MCTypography.caption2)
            .foregroundStyle(colorScheme == .dark ? Color(hex: 0xFCD34D) : Color(hex: 0x92400E))
            .padding(10)
            .background(Color(hex: 0xF59E0B).opacity(0.12), in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous))
    }

    private var doneCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 36))
                .foregroundStyle(MCPalette.accentLight)
            Text("Record secured")
                .font(MCTypography.headline)
            Text("Encrypted on IPFS · metadata saved · hybrid confirm (chainId \(environment.config.targetChainId)).")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(MCPalette.accentLight.opacity(0.08), in: RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous))
    }

    private var footer: some View {
        Group {
            if model.step == .done {
                MCButton(title: "Close") { dismiss() }
            } else {
                MCButton(
                    title: "Encrypt & upload",
                    isLoading: model.isBusy
                ) {
                    Task { await model.submit(using: environment) }
                }
                .disabled(model.plaintext == nil || !environment.path.isSatisfied)
            }
        }
        .padding(16)
        .background(.ultraThinMaterial)
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            model.localError = error.localizedDescription
        case .success(let urls):
            guard let url = urls.first else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                model.accept(
                    data: data,
                    fileName: url.lastPathComponent,
                    mimeType: UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "",
                    isCellular: environment.path.isCellular
                )
            } catch {
                model.localError = error.localizedDescription
            }
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                model.localError = "Could not read that photo."
                return
            }
            let name = item.itemIdentifier ?? "photo.jpg"
            let mime = item.supportedContentTypes.first?.preferredMIMEType ?? "image/jpeg"
            model.accept(data: data, fileName: name.hasSuffix(".jpg") || name.contains(".") ? name : "photo.jpg", mimeType: mime, isCellular: environment.path.isCellular)
        } catch {
            model.localError = error.localizedDescription
        }
    }
}
