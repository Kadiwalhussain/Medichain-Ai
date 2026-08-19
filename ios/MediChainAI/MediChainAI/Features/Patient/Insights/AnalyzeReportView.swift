import Observation
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

@MainActor
@Observable
final class AnalyzeReportViewModel {
    var title = ""
    var recordType: RecordType = .lab
    var text = ""
    var classification: AnalyzeInput.Classification?
    var imagePreview: UIImage?
    var attachmentName: String?
    var unsupportedBanner: String?
    var localError: String?
    var isRunning = false
    var photoItem: PhotosPickerItem?

    var canSubmit: Bool {
        guard !isRunning else { return false }
        if case .unsupported = classification { return false }
        return hasText || hasImage
    }

    var isUnsupported: Bool {
        if case .unsupported = classification { return true }
        return false
    }

    var hasText: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var hasImage: Bool {
        if case .image = classification { return true }
        return false
    }

    func useSample() {
        title = AnalyzeInput.sampleLabTitle
        recordType = .lab
        text = AnalyzeInput.sampleLabReport
        classification = .text(AnalyzeInput.sampleLabReport)
        imagePreview = nil
        attachmentName = nil
        unsupportedBanner = nil
        localError = nil
        photoItem = nil
    }

    func applyTypedText() {
        if case .unsupported = classification {
            attachmentName = nil
            unsupportedBanner = nil
        }
        imagePreview = nil
        classification = nil
        unsupportedBanner = nil
        if hasText {
            classification = .text(text)
        }
    }

    func applyFile(data: Data, mimeType: String, fileName: String) {
        let kind = AnalyzeInput.classify(mimeType: mimeType, data: data, fileName: fileName)
        switch kind {
        case .unsupported:
            classification = .unsupported
            imagePreview = nil
            attachmentName = fileName
            unsupportedBanner = AnalyzeInput.unsupportedMessage
            localError = nil
        case .text(let decoded):
            text = decoded
            classification = .text(decoded)
            imagePreview = nil
            attachmentName = fileName
            unsupportedBanner = nil
            localError = nil
            if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                title = (fileName as NSString).deletingPathExtension
            }
        case .image(_, let mediaType):
            text = ""
            classification = kind
            imagePreview = UIImage(data: data)
            attachmentName = fileName
            unsupportedBanner = nil
            localError = nil
            if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                title = (fileName as NSString).deletingPathExtension
            }
            if mediaType == "image/png" { recordType = .imaging }
        }
        photoItem = nil
    }

    func applyPhoto(data: Data, mimeType: String, fileName: String) {
        let kind = AnalyzeInput.classify(mimeType: mimeType, data: data, fileName: fileName)
        if case .image = kind {
            applyFile(data: data, mimeType: mimeType, fileName: fileName)
            return
        }
        if AnalyzeInput.shouldTranscodePhoto(mimeType: mimeType, fileName: fileName, data: data),
           let image = UIImage(data: data),
           let jpeg = image.jpegData(compressionQuality: 0.85) {
            applyFile(data: jpeg, mimeType: "image/jpeg", fileName: fileName.hasSuffix(".jpg") ? fileName : "photo.jpg")
            return
        }
        applyFile(data: data, mimeType: mimeType, fileName: fileName)
    }

    func clearAttachment() {
        classification = nil
        imagePreview = nil
        attachmentName = nil
        unsupportedBanner = nil
        photoItem = nil
        if hasText {
            classification = .text(text)
        }
    }

    func cancelInFlight() {
        isRunning = false
    }

    func submit(using environment: AppEnvironment) async -> InsightDestination? {
        guard environment.path.isSatisfied else {
            localError = "You're offline. Analysis is disabled until the path is satisfied."
            return nil
        }
        if case .unsupported = classification {
            unsupportedBanner = AnalyzeInput.unsupportedMessage
            return nil
        }
        let kind: AnalyzeInput.Classification
        if case .image = classification {
            kind = classification ?? .unsupported
        } else if hasText {
            kind = .text(text)
        } else {
            localError = "Paste report text or choose a jpeg/png photo."
            return nil
        }
        let built = AnalyzeInput.request(
            kind,
            title: title.isEmpty ? "Medical report" : title,
            recordType: recordType.rawValue,
            recordId: nil
        )
        switch built {
        case .failure(let error):
            let message = error.errorDescription ?? AnalyzeInput.unsupportedMessage
            if message == AnalyzeInput.unsupportedMessage {
                unsupportedBanner = message
            } else {
                localError = message
            }
            return nil
        case .success(let body):
            isRunning = true
            localError = nil
            defer { isRunning = false }
            do {
                let response = try await environment.api.analyzeReport(body)
                try Task.checkCancellation()
                guard let insightId = response.insightId else {
                    localError = "Analysis finished but was not saved."
                    return nil
                }
                let item = AiInsightListItem(
                    id: insightId,
                    recordId: body.recordId ?? "",
                    recordTitle: body.title ?? "Medical report",
                    recordType: body.recordType ?? recordType.rawValue,
                    summary: response.analysis.summary,
                    flaggedCount: response.analysis.flaggedValues.count,
                    model: response.analysis.model,
                    createdAt: response.analysis.analyzedAt
                )
                return InsightDestination(item: item, analysis: response.analysis)
            } catch is CancellationError {
                return nil
            } catch {
                if Task.isCancelled { return nil }
                localError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                return nil
            }
        }
    }
}

struct AnalyzeReportView: View {
    var onSaved: (InsightDestination) -> Void

    @Environment(AppEnvironment.self) private var environment
    @Environment(\.dismiss) private var dismiss
    @State private var model = AnalyzeReportViewModel()
    @State private var showImporter = false
    @State private var analyzeTask: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    MCAiDisclaimer()
                    Text("v1 accepts UTF-8 text and jpeg/png photos only. PDFs and other files are not analyzed.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                    MCButton(
                        title: "Analyze sample lab",
                        systemImage: "flask",
                        kind: .outline
                    ) {
                        model.useSample()
                    }
                    .disabled(model.isRunning)

                    picker
                    if let name = model.attachmentName {
                        attachmentChip(name)
                    }
                    if let banner = model.unsupportedBanner {
                        MCErrorBanner(message: banner)
                    }
                    fields
                    if let localError = model.localError {
                        MCErrorBanner(message: localError)
                    }
                }
                .padding(20)
            }
            .background(MCScreenBackground())
            .navigationTitle("Analyze report")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        analyzeTask?.cancel()
                        model.cancelInFlight()
                        dismiss()
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                MCButton(title: "Analyze", systemImage: "sparkles", isLoading: model.isRunning) {
                    analyzeTask?.cancel()
                    analyzeTask = Task {
                        if let destination = await model.submit(using: environment) {
                            onSaved(destination)
                            dismiss()
                        }
                    }
                }
                .disabled(!model.canSubmit || !environment.path.isSatisfied)
                .padding(16)
                .background(.ultraThinMaterial)
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.plainText, .jpeg, .png, .pdf, .gif, .image],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
            .onChange(of: model.photoItem) { _, item in
                Task { await loadPhoto(item) }
            }
        }
        .onDisappear {
            analyzeTask?.cancel()
            model.cancelInFlight()
        }
    }

    private var picker: some View {
        VStack(spacing: 12) {
            Button {
                if !model.isRunning { showImporter = true }
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(MCPalette.accentLight, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    Text("Choose text or a jpeg/png photo")
                        .font(MCTypography.headline)
                    Text("PDF and other types are not analyzed")
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
                .overlay {
                    RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous)
                        .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [7, 5]))
                        .foregroundStyle(MCPalette.accentLight.opacity(0.4))
                }
            }
            .buttonStyle(.plain)
            .disabled(model.isRunning)

            PhotosPicker(
                selection: $model.photoItem,
                matching: .any(of: [.images]),
                photoLibrary: .shared()
            ) {
                Label("Choose from Photos", systemImage: "photo")
                    .font(MCTypography.footnote)
            }
            .disabled(model.isRunning)
        }
    }

    private func attachmentChip(_ name: String) -> some View {
        HStack {
            if let image = model.imagePreview {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 40, height: 40)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            } else {
                Image(systemName: "doc.text")
                    .foregroundStyle(MCPalette.primaryLight)
                    .frame(width: 40, height: 40)
            }
            Text(name)
                .font(MCTypography.headline)
                .lineLimit(1)
            Spacer()
            Button {
                model.clearAttachment()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .accessibilityLabel("Remove attachment")
            .disabled(model.isRunning)
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous))
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: 12) {
            MCTextField(title: "Title", text: $model.title, prompt: "e.g. Lipid panel — Mar 2026")
                .disabled(model.isRunning)
            VStack(alignment: .leading, spacing: 6) {
                Text("Type")
                    .font(MCTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                Picker("Type", selection: $model.recordType) {
                    ForEach(RecordType.allCases) { type in
                        Text(type.title).tag(type)
                    }
                }
                .pickerStyle(.menu)
                .disabled(model.isRunning)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Report text")
                    .font(MCTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                TextField("Paste UTF-8 report text…", text: $model.text, axis: .vertical)
                    .font(MCTypography.callout)
                    .lineLimit(6...16)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                            .fill(.ultraThinMaterial)
                    )
                    .disabled(model.isRunning || model.hasImage)
                    .onChange(of: model.text) { _, _ in
                        if !model.hasImage { model.applyTypedText() }
                    }
            }
        }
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
                let mime = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? ""
                model.applyFile(data: data, mimeType: mime, fileName: url.lastPathComponent)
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
            let type = item.supportedContentTypes.first
            let mime = type?.preferredMIMEType ?? ""
            let fileName: String
            if let ext = type?.preferredFilenameExtension {
                fileName = "photo.\(ext)"
            } else {
                fileName = "photo"
            }
            model.applyPhoto(data: data, mimeType: mime, fileName: fileName)
        } catch {
            model.localError = error.localizedDescription
        }
    }
}
