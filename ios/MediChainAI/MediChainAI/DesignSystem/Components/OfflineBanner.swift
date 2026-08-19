import SwiftUI

struct OfflineBanner: View {
    /// Only true after the path monitor has resolved and the path is unsatisfied.
    var isOffline: Bool
    var cachedAt: Date?
    var now: Date = Date()

    var body: some View {
        if isOffline {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: "wifi.slash")
                    .font(.body.weight(.semibold))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("You're offline")
                        .font(MCTypography.caption)
                        .fontWeight(.semibold)
                    Text(subtitle)
                        .font(MCTypography.caption2)
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: 0x0A1F52))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Offline. \(subtitle)")
        }
    }

    private var subtitle: String {
        if let cachedAt {
            return "Updated \(MCFormat.relative(cachedAt, now: now)). Mutations are disabled."
        }
        return "Showing last saved data when available. Mutations are disabled."
    }
}

struct CacheFreshnessLabel: View {
    var fetchedAt: Date?
    var now: Date = Date()

    var body: some View {
        if let fetchedAt {
            Text("Updated \(MCFormat.relative(fetchedAt, now: now))")
                .font(MCTypography.caption)
                .foregroundStyle(.secondary)
        }
    }
}
