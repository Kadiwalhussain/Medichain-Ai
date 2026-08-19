import Foundation

enum APIBackend: String, CaseIterable, Sendable {
    case fixture
    case next
    case mongo
}

struct AppConfig: Equatable, Sendable {
    var apiBaseURL: URL
    var publicOrigin: URL
    var allowLocalhost: Bool
    var backend: APIBackend
    var targetChainId: Int
    var clientVersionHeader: String { "ios/\(Bundle.main.shortVersion)" }

    static let polygonAmoyChainId = 80002

    static let debugDefaults = AppConfig(
        apiBaseURL: URL(static: "http://127.0.0.1:3000"),
        publicOrigin: URL(static: "http://127.0.0.1:3000"),
        allowLocalhost: true,
        backend: .fixture,
        targetChainId: polygonAmoyChainId
    )

    static let releaseDefaults = AppConfig(
        apiBaseURL: URL(static: "https://medichain.ai"),
        publicOrigin: URL(static: "https://medichain.ai"),
        allowLocalhost: false,
        backend: .next,
        targetChainId: polygonAmoyChainId
    )

    static let fixtureDemoOrigin = URL(static: "https://demo.medichain.local")

    static var bundleFallback: AppConfig {
        #if DEBUG
        debugDefaults
        #else
        releaseDefaults
        #endif
    }

    /// Client-side HTTP gate. ATS exceptions still live in Info-Debug.plist
    /// (`NSAllowsLocalNetworking` + localhost / 127.0.0.1). Release has no ATS exceptions.
    static func cleartextRejection(for url: URL, allowLocalhost: Bool) -> String? {
        guard url.scheme?.lowercased() == "http" else { return nil }
        guard !allowLocalhost else { return nil }
        return "Cleartext HTTP is not allowed. Use HTTPS, or set MEDICHAIN_ALLOW_LOCALHOST=YES in Debug."
    }

    static func fromBundle(_ bundle: Bundle = .main) -> AppConfig {
        let fallback = bundleFallback
        let info = bundle.infoDictionary ?? [:]
        let base = url(from: info["MEDICHAIN_API_BASE_URL"], fallback: fallback.apiBaseURL)
        let origin = url(from: info["MEDICHAIN_PUBLIC_ORIGIN"], fallback: fallback.publicOrigin)
        let allow = bool(from: info["MEDICHAIN_ALLOW_LOCALHOST"], fallback: fallback.allowLocalhost)
        let backendRaw = (info["MEDICHAIN_API_BACKEND"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        let backend = backendRaw.flatMap(APIBackend.init(rawValue:)) ?? fallback.backend
        return AppConfig(
            apiBaseURL: base,
            publicOrigin: origin,
            allowLocalhost: allow,
            backend: backend,
            targetChainId: polygonAmoyChainId
        )
    }

    private static func url(from value: Any?, fallback: URL) -> URL {
        guard let raw = value as? String else { return fallback }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return URL(string: trimmed) ?? fallback
    }

    private static func bool(from value: Any?, fallback: Bool) -> Bool {
        guard let raw = value as? String else { return fallback }
        switch raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() {
        case "YES", "TRUE", "1": return true
        case "NO", "FALSE", "0": return false
        default: return fallback
        }
    }
}

extension URL {
    init(static string: StaticString) {
        let raw = string.withUTF8Buffer { String(decoding: $0, as: UTF8.self) }
        guard let url = URL(string: raw) else {
            preconditionFailure("Invalid URL literal: \(raw)")
        }
        self = url
    }
}

extension Bundle {
    var shortVersion: String {
        (object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)
            ?? "1.0.0"
    }
}
