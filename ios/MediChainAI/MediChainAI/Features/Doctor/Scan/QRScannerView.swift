import AVFoundation
import SwiftUI

struct QRScannerView: UIViewRepresentable {
    var isActive: Bool
    var onCode: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onCode: onCode)
    }

    func makeUIView(context: Context) -> ScannerPreviewView {
        let view = ScannerPreviewView()
        context.coordinator.attach(to: view)
        context.coordinator.setActive(isActive)
        return view
    }

    func updateUIView(_ uiView: ScannerPreviewView, context: Context) {
        context.coordinator.onCode = onCode
        context.coordinator.setActive(isActive)
    }

    static func dismantleUIView(_ uiView: ScannerPreviewView, coordinator: Coordinator) {
        coordinator.setActive(false)
    }

    final class Coordinator: NSObject, AVCaptureMetadataOutputObjectsDelegate {
        var onCode: (String) -> Void
        private let session = AVCaptureSession()
        private let sessionQueue = DispatchQueue(label: "ai.medichain.qr-scanner")
        private let stateLock = NSLock()
        private var lastValue: String?
        private var configured = false
        private var wantsRunning = false

        init(onCode: @escaping (String) -> Void) {
            self.onCode = onCode
        }

        func attach(to view: ScannerPreviewView) {
            view.previewLayer.session = session
        }

        func setActive(_ active: Bool) {
            sessionQueue.async { [weak self] in
                self?.applyActive(active)
            }
        }

        private func applyActive(_ active: Bool) {
            stateLock.lock()
            wantsRunning = active
            stateLock.unlock()
            if active {
                if !configured {
                    configure()
                }
                if configured, !session.isRunning {
                    session.startRunning()
                }
            } else if session.isRunning {
                session.stopRunning()
            }
        }

        private func configure() {
            session.beginConfiguration()
            session.sessionPreset = .high

            guard
                let device = AVCaptureDevice.default(for: .video),
                let input = try? AVCaptureDeviceInput(device: device),
                session.canAddInput(input)
            else {
                session.commitConfiguration()
                return
            }
            session.addInput(input)

            let output = AVCaptureMetadataOutput()
            guard session.canAddOutput(output) else {
                session.commitConfiguration()
                return
            }
            session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
            if output.availableMetadataObjectTypes.contains(.qr) {
                output.metadataObjectTypes = [.qr]
            }
            session.commitConfiguration()
            configured = true
        }

        func metadataOutput(
            _ output: AVCaptureMetadataOutput,
            didOutput metadataObjects: [AVMetadataObject],
            from connection: AVCaptureConnection
        ) {
            stateLock.lock()
            let running = wantsRunning
            stateLock.unlock()
            guard
                running,
                let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
                object.type == .qr,
                let value = object.stringValue,
                !value.isEmpty,
                value != lastValue
            else { return }
            lastValue = value
            onCode(value)
        }
    }
}

final class ScannerPreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    var previewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        previewLayer.videoGravity = .resizeAspectFill
        backgroundColor = .black
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
