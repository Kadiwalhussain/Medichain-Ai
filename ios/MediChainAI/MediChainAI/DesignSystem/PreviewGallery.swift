import SwiftUI

struct PreviewGalleryView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    brand
                    buttons
                    chips
                    cards
                    empty
                    disclaimer
                    skeletons
                    stats
                }
                .padding(20)
            }
            .background(MCScreenBackground())
            .navigationTitle("Design gallery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { environment.openWelcome() }
                }
            }
        }
    }

    private var brand: some View {
        section("Brand") {
            MCBrandMark(size: 44, showWordmark: true)
            AddressMono(address: "0x1111111111111111111111111111111111111111")
        }
    }

    private var buttons: some View {
        section("Buttons") {
            MCButton(title: "Create free account", systemImage: "arrow.right", kind: .primary) {}
            MCButton(title: "Sign in", kind: .outline) {}
            MCButton(title: "Try demo", systemImage: "play.circle", kind: .accent) {}
            MCButton(title: "Sign out", kind: .destructive) {}
        }
    }

    private var chips: some View {
        section("Record chips") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(RecordType.allCases) { type in
                        MCRecordTypeChip(type: type)
                    }
                }
            }
            HStack {
                MCBadge(title: "Active", tone: .success)
                MCBadge(title: "Emergency", tone: .danger)
                MCBadge(title: "Hybrid", tone: .info)
                MCBadge(title: "Demo", tone: .warning)
            }
        }
    }

    private var cards: some View {
        section("Glass card") {
            MCCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Patient-owned vault")
                        .font(MCTypography.headline)
                    Text("Files are encrypted on your iPhone before upload. Only you and people you grant can unlock.")
                        .font(MCTypography.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var empty: some View {
        section("Empty state") {
            MCEmptyState(
                title: "No records yet",
                message: "Upload a lab, prescription, or imaging file. It is encrypted on this iPhone first.",
                systemImage: "lock.doc",
                actionTitle: "Add record",
                action: {}
            )
        }
    }

    private var disclaimer: some View {
        section("AI disclaimer") {
            MCAiDisclaimer()
        }
    }

    private var skeletons: some View {
        section("Skeleton") {
            VStack(spacing: 8) {
                MCSkeleton(height: 18)
                MCSkeleton(height: 14)
                MCSkeleton(height: 48, cornerRadius: 12)
            }
        }
    }

    private var stats: some View {
        section("Landing stats") {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(WelcomeCopy.stats) { stat in
                    MCStatTile(value: stat.value, label: stat.label, sublabel: stat.sublabel)
                }
            }
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
                .font(MCTypography.caption)
                .tracking(0.7)
                .foregroundStyle(.secondary)
            content()
        }
    }
}

#Preview {
    PreviewGalleryView()
        .environment(AppEnvironment(route: .previewGallery))
}
