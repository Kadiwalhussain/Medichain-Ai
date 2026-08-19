import Foundation

enum APIError: Error, Equatable, Sendable, LocalizedError {
    case unauthorized(String?)
    case forbidden(String?)
    case notFound(String?)
    case conflict(String?)
    case badRequest(String?)
    case server(status: Int, message: String?)
    case decoding(String)
    case transport(String)
    case notConfigured
    case notImplemented

    var errorDescription: String? {
        switch self {
        case .unauthorized(let message):
            return message ?? "Please sign in again."
        case .forbidden(let message):
            return message ?? "You do not have access."
        case .notFound(let message):
            return message ?? "Not found."
        case .conflict(let message):
            return message ?? "This action conflicts with existing data."
        case .badRequest(let message):
            return message ?? "Please check the form and try again."
        case .server(_, let message):
            return message ?? "Something went wrong. Please try again."
        case .decoding(let message):
            return "Could not read the server response. \(message)"
        case .transport(let message):
            return message
        case .notConfigured:
            return "Mongo API is not configured."
        case .notImplemented:
            return "This action is not implemented."
        }
    }

    var isUnauthorized: Bool {
        if case .unauthorized = self { return true }
        return false
    }

    var isAccessDenied: Bool {
        if case .forbidden = self { return true }
        return false
    }

    /// User-visible codes from design §13.
    var userFacingCode: String? {
        switch self {
        case .unauthorized: return "MC-401"
        case .forbidden: return "MC-403-ACCESS"
        case .notFound(let message) where Self.containsCode(message, "MC-IPFS"):
            return "MC-IPFS"
        case .transport(let message) where Self.containsCode(message, "MC-IPFS"):
            return "MC-IPFS"
        default:
            return nil
        }
    }

    /// Prefixed once so banners never read `MC-401 · MC-401 · …`.
    var displayMessage: String {
        let raw = errorDescription ?? "Something went wrong. Please try again."
        guard let code = userFacingCode else { return raw }
        if raw == code || raw.hasPrefix("\(code) ·") || raw.hasPrefix("\(code) ") {
            return raw
        }
        return "\(code) · \(raw)"
    }

    private static func containsCode(_ message: String?, _ code: String) -> Bool {
        (message ?? "").localizedCaseInsensitiveContains(code)
    }

    /// GET /api/audit (and some other routes) return 400 `{ error: "No wallet linked" }`.
    var isMissingWallet: Bool {
        guard case .badRequest(let message) = self else { return false }
        let text = (message ?? "").lowercased()
        return text.contains("wallet")
    }

    static func from(status: Int, body: APIErrorBody?) -> APIError {
        let message = body?.userMessage
        switch status {
        case 401: return .unauthorized(message)
        case 403: return .forbidden(message)
        case 404: return .notFound(message)
        case 409: return .conflict(message)
        case 400: return .badRequest(message)
        default: return .server(status: status, message: message)
        }
    }
}

struct APIErrorBody: Decodable, Equatable, Sendable {
    var error: String?
    var message: String?
    var code: String?
    var reason: String?

    var userMessage: String? {
        if let error, !error.isEmpty, let message, !message.isEmpty, error != message {
            return "\(error). \(message)"
        }
        if let error, !error.isEmpty { return error }
        if let message, !message.isEmpty { return message }
        return nil
    }
}

enum APITimeout {
    static let standard: TimeInterval = 30
    static let ai: TimeInterval = 60
}

extension Error {
    var medichainDisplay: String {
        if let api = self as? APIError {
            return api.displayMessage
        }
        return (self as? LocalizedError)?.errorDescription ?? localizedDescription
    }
}
