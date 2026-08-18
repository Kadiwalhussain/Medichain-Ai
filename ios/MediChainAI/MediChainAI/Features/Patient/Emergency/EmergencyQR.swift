import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI
import UIKit

enum EmergencyQR {
    /// Fixture demo prints a stable origin so the QR is not a localhost URL.
    static func origin(for config: AppConfig) -> URL {
        config.backend == .fixture ? AppConfig.fixtureDemoOrigin : config.publicOrigin
    }

    static func url(token: String, origin: URL) -> URL {
        origin.appendingPathComponent("emergency").appendingPathComponent(token)
    }

    /// Encodes `{origin}/emergency/{token.token}` — `token` is the object, never a bare string.
    static func url(token: EmergencyTokenDTO, config: AppConfig) -> URL {
        url(token: token.token, origin: origin(for: config))
    }

    static func payload(token: EmergencyTokenDTO, config: AppConfig) -> String {
        url(token: token, config: config).absoluteString
    }

    static func image(payload: String, dimension: CGFloat = 220) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(payload.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let scale = max(dimension / max(output.extent.width, 1), 1)
        let scaled = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let context = CIContext()
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
