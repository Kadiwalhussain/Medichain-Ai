import Foundation
import SwiftUI

@MainActor
@Observable
final class HospitalWorkspaceModel {
    var workspace: HospitalWorkspaceDTO?
    var isLoading = false
    var errorMessage: String?

    var brief: FacilityOpsBrief?
    var briefAIConfigured = false
    var isGeneratingBrief = false
    var briefError: String?

    func load(using environment: AppEnvironment) async {
        let firstPaint = workspace == nil
        if firstPaint { isLoading = true }
        errorMessage = nil
        defer { isLoading = false }
        do {
            workspace = try await environment.api.hospitalWorkspace()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func generateBrief(using environment: AppEnvironment) async {
        isGeneratingBrief = true
        briefError = nil
        defer { isGeneratingBrief = false }
        do {
            let response = try await environment.api.facilityOps()
            brief = response.brief
            briefAIConfigured = response.aiConfigured
        } catch {
            briefError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

/// Client guard so a stale/leaky server cannot paint unpublished ER-card PHI.
enum HospitalPublishedPHI {
    static func bloodGroup(for patient: HospitalPatient) -> String {
        patient.emergencyPublished ? visible(patient.bloodGroup) : "—"
    }

    static func conditions(for patient: HospitalPatient) -> String {
        patient.emergencyPublished ? visible(patient.conditions) : "—"
    }

    private static func visible(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "—" : trimmed
    }
}

enum HospitalPolicyChrome {
    static func badgeTone(for status: String) -> MCBadge.Tone {
        switch status.lowercased() {
        case "enforced": return .success
        case "warning", "review", "pending": return .warning
        default: return .neutral
        }
    }
}

enum HospitalTime {
    static func relative(_ date: Date, now: Date = .now) -> String {
        let delta = now.timeIntervalSince(date)
        if delta < 0 {
            let ahead = -delta
            if ahead < 3_600 { return "in \(max(1, Int(ahead / 60)))m" }
            if ahead < 86_400 { return "in \(Int(ahead / 3_600))h" }
            return "in \(Int(ahead / 86_400))d"
        }
        let minutes = Int(delta / 60)
        if minutes < 60 { return "\(max(1, minutes))m ago" }
        let hours = minutes / 60
        if hours < 48 { return "\(hours)h ago" }
        return "\(hours / 24)d ago"
    }

    static func duration(_ seconds: Int) -> String {
        if seconds < 60 { return "\(seconds)s" }
        if seconds < 3_600 { return "\(seconds / 60)m" }
        if seconds < 86_400 { return "\(seconds / 3_600)h" }
        return "\(seconds / 86_400)d"
    }
}
