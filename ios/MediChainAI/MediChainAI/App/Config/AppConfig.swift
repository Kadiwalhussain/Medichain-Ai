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
        apiBaseURL: URL(string: "http://127.0.0.1:3000")!,
        publicOrigin: URL(string: "http://127.0.0.1:3000")!,
        allowLocalhost: true,
        backend: .fixture,
        targetChainId: polygonAmoyChainId
    )

    static let fixtureDemoOrigin = URL(string: "https://demo.medichain.local")!

    static func fromBundle(_ bundle: Bundle = .main) -> AppConfig {
        let info = bundle.infoDictionary ?? [:]
        let base = url(from: info["MEDICHAIN_API_BASE_URL"], fallback: debugDefaults.apiBaseURL)
        let origin = url(from: info["MEDICHAIN_PUBLIC_ORIGIN"], fallback: debugDefaults.publicOrigin)
        let allow = bool(from: info["MEDICHAIN_ALLOW_LOCALHOST"], fallback: debugDefaults.allowLocalhost)
        let backendRaw = (info["MEDICHAIN_API_BACKEND"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        let backend = backendRaw.flatMap(APIBackend.init(rawValue:)) ?? .fixture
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

extension Bundle {
    var shortVersion: String {
        (object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)
            ?? "1.0.0"
    }
}
