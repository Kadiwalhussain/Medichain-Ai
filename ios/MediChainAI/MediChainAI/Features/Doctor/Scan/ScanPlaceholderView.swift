import SwiftUI

struct ScanPlaceholderView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MCSectionHeader(
                    eyebrow: "Doctor only",
                    title: "Scan / paste token",
                    subtitle: "Scan or paste an emergency token. Hospital admin has no claim UI."
                )
                MCEmptyState(
                    title: "Scanner coming soon",
                    message: "Scan or paste an emergency token, pick a duration, then claim. Emergency never unlocks vault files.",
                    systemImage: "qrcode.viewfinder",
                    accent: Color(hex: 0xE11D48)
                )
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Scan")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { ScanPlaceholderView() }
}
