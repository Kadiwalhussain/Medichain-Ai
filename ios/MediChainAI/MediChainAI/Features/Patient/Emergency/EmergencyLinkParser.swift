import Foundation

enum EmergencyCopy {
    static let hospitalNoClaim = "Emergency claim is a provider (doctor) action in this version."
    static let signInAsDoctor = "Sign in as a doctor to claim."
    static let criticalOnly = "Critical subset only. Emergency never unlocks vault files."
    static let unpublished = "Patient has not published critical info yet."
}

enum EmergencyLinkAction: Equatable, Sendable {
    case doctorClaim
    case ownCardPreview
    case teaserOnly
}

struct EmergencyLinkDecision: Equatable, Sendable {
    var token: String
    var action: EmergencyLinkAction
    var message: String?

    /// HOSPITAL_ADMIN and non-doctors never open the claim sheet.
    var allowsClaim: Bool { action == .doctorClaim }
}

enum EmergencyLinkParser {
    static let minimumTokenLength = 8

    /// Accepts `{origin}/emergency/{token}`, `/emergency/{token}`, or a bare token string.
    static func token(from raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if let url = URL(string: trimmed), let parsed = token(fromURL: url) {
            return parsed
        }

        let path = trimmed.hasPrefix("/") ? trimmed : "/\(trimmed)"
        if let url = URL(string: "https://medichain.invalid\(path)"), let parsed = token(fromURL: url) {
            return parsed
        }

        return sanitize(trimmed)
    }

    static func token(fromURL url: URL) -> String? {
        let parts = url.pathComponents.filter { $0 != "/" }
        guard let index = parts.firstIndex(where: { $0.caseInsensitiveCompare("emergency") == .orderedSame }) else {
            return nil
        }
        let next = parts.index(after: index)
        guard next < parts.endIndex else { return nil }
        return sanitize(parts[next])
    }

    static func decide(token: String, role: Role?, ownToken: String?) -> EmergencyLinkDecision {
        switch role {
        case .doctor:
            return EmergencyLinkDecision(token: token, action: .doctorClaim, message: nil)
        case .hospitalAdmin:
            return EmergencyLinkDecision(token: token, action: .teaserOnly, message: EmergencyCopy.hospitalNoClaim)
        case .patient:
            if let ownToken, ownToken == token {
                return EmergencyLinkDecision(token: token, action: .ownCardPreview, message: nil)
            }
            return EmergencyLinkDecision(token: token, action: .teaserOnly, message: EmergencyCopy.signInAsDoctor)
        case nil:
            return EmergencyLinkDecision(token: token, action: .teaserOnly, message: EmergencyCopy.signInAsDoctor)
        }
    }

    private static func sanitize(_ raw: String) -> String? {
        let token = raw.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard token.count >= minimumTokenLength else { return nil }
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        guard token.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }
        return token
    }
}
