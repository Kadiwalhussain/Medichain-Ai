import PDFKit
import SwiftUI
import UIKit

enum DecryptScratch {
    static let prefix = "mc-"

    static func sweep() {
        let root = FileManager.default.temporaryDirectory
        let files = (try? FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: nil
        )) ?? []
        for url in files where url.lastPathComponent.hasPrefix(prefix) {
            try? FileManager.default.removeItem(at: url)
        }
    }
}

@MainActor
@Observable
final class SecureViewerModel {
    enum State: Equatable {
        case idle
        case loading
        case denied(String)
        case error(String)
        case ready
    }

    var state: State = .idle
    var mimeType = "application/octet-stream"
    var fileName = "document"
    var textPreview: String?
    var image: UIImage?
    var pdfData: Data?

    func open(record: MedicalRecordDTO, environment: AppEnvironment) async {
        close()
        state = .loading
        var usedCID: String?
        do {
            let key = try await environment.api.decryptKey(recordId: record.id)
            let cid = key.ipfsCid.isEmpty ? record.ipfsCid : key.ipfsCid
            guard !cid.isEmpty else { throw APIError.notFound("MC-IPFS") }
            usedCID = cid
            let blob = try await blob(cid: cid, environment: environment)
            let payload = try environment.crypto.parse(blob)
            let plain = try environment.crypto.decrypt(payload: payload, keyRawBase64: key.aesKeyRawBase64)
            mimeType = payload.mimeType.isEmpty ? record.mimeType : payload.mimeType
            fileName = payload.fileName.isEmpty ? record.fileName : payload.fileName
            if mimeType.hasPrefix("text/") || mimeType == "application/json" {
                textPreview = String(data: plain, encoding: .utf8)
            } else if mimeType.hasPrefix("image/"), let image = UIImage(data: plain) {
                self.image = image
            } else if mimeType == "application/pdf" {
                pdfData = plain
            }
            state = .ready
        } catch let error as APIError where error.isAccessDenied {
            state = .denied(error.errorDescription ?? "Access Denied")
        } catch let error as RecordCryptoError {
            if let usedCID { environment.cache.deleteCID(usedCID) }
            state = .error(error.errorDescription ?? "Decrypt failed")
        } catch {
            let message = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            if message.contains("IPFS") || message.contains("Blob") {
                state = .error("MC-IPFS · \(message)")
            } else {
                state = .error(message)
            }
        }
    }

    func close() {
        textPreview = nil
        image = nil
        pdfData = nil
        mimeType = "application/octet-stream"
        fileName = "document"
        state = .idle
    }

    private func blob(cid: String, environment: AppEnvironment) async throws -> Data {
        let cached = environment.cache.cid(cid)
        if let cached, cached.freshness == .fresh || !environment.path.isSatisfied {
            return cached.value
        }
        if environment.path.isSatisfied {
            do {
                let fresh = try await environment.api.fetchEncryptedBlob(cid: cid)
                environment.cache.saveCID(cid, data: fresh)
                return fresh
            } catch {
                if let cached { return cached.value }
                throw error
            }
        }
        if let cached { return cached.value }
        throw APIError.notFound("MC-IPFS")
    }
}

struct SecureViewer: View {
    var record: MedicalRecordDTO
    @Environment(AppEnvironment.self) private var environment
    @State private var model = SecureViewerModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch model.state {
            case .idle:
                idle
            case .loading:
                loading
            case .denied(let message):
                denied(message)
            case .error(let message):
                failed(message)
            case .ready:
                ready
            }
        }
        .onDisappear { model.close() }
    }

    private var idle: some View {
        VStack(spacing: 12) {
            Image(systemName: "lock.doc")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(MCPalette.primaryLight)
            Text("Encrypted document")
                .font(MCTypography.headline)
            Text("Access is checked on decrypt-key. Ciphertext can be fetched by any signed-in user who knows the CID; plaintext requires a grant.")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            MCButton(title: "Decrypt & view", systemImage: "eye", isFullWidth: false) {
                Task { await model.open(record: record, environment: environment) }
            }
            .accessibilityLabel("Decrypt and view encrypted record")
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .overlay {
            RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous)
                .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [6, 5]))
                .foregroundStyle(MCPalette.primaryLight.opacity(0.28))
        }
    }

    private var loading: some View {
        VStack(spacing: 10) {
            ProgressView()
            Text("Checking access → fetching ciphertext → decrypting…")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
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

    private func failed(_ message: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(Color(hex: 0xD97706))
            Text(message)
                .font(MCTypography.footnote)
                .multilineTextAlignment(.center)
            MCButton(title: "Retry", kind: .outline, isFullWidth: false) {
                Task { await model.open(record: record, environment: environment) }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var ready: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Decrypted securely")
                    .font(MCTypography.caption)
                    .foregroundStyle(MCPalette.accentLight)
                Spacer()
                Text(model.fileName)
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            if let text = model.textPreview {
                ScrollView {
                    Text(text)
                        .font(MCTypography.addressMono)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .frame(minHeight: 180, maxHeight: 420)
                .padding(12)
                .background(
                    Color.primary.opacity(0.04),
                    in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                )
            } else if let image = model.image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 420)
                    .clipShape(RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous))
                    .accessibilityLabel(model.fileName)
            } else if model.mimeType == "application/pdf", let pdfData = model.pdfData {
                PDFKitView(data: pdfData)
                    .frame(minHeight: 280, maxHeight: 480)
                    .clipShape(RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous))
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "doc")
                        .foregroundStyle(.secondary)
                    Text("Preview not available for \(model.mimeType).")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Text("Plaintext stays in memory for this session and is not written to disk.")
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(24)
            }
        }
    }
}

struct PDFKitView: UIViewRepresentable {
    var data: Data

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.document = PDFDocument(data: data)
        view.accessibilityLabel = "PDF document"
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        uiView.document = PDFDocument(data: data)
    }
}
