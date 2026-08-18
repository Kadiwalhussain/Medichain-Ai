import SwiftUI

struct RecordDetailView: View {
    var record: MedicalRecordDTO

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                meta
                if let summary = record.summary, !summary.isEmpty {
                    MCCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Summary")
                                .font(MCTypography.caption)
                                .foregroundStyle(.secondary)
                            Text(summary)
                                .font(MCTypography.callout)
                        }
                    }
                }
                SecureViewer(record: record)
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle(record.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                MCRecordTypeChip(type: record.type)
                if record.status.isPending {
                    MCBadge(title: "Pending chain", tone: .warning)
                } else if record.status == .failed {
                    MCBadge(title: "Failed", tone: .danger)
                } else {
                    MCBadge(title: "Secured", tone: .success)
                }
            }
            Text(record.type.title + (record.ipfsCid.isEmpty ? "" : " · encrypted on IPFS"))
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var meta: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 12) {
                metaRow("calendar", "Date", MCFormat.longDate(record.createdAt))
                metaRow("building.2", "Facility", record.facility ?? "Patient vault")
                if let provider = record.provider, !provider.isEmpty {
                    metaRow("stethoscope", "Provider", provider)
                }
                metaRow("doc", "File", "\(record.fileName) · \(MCFormat.fileSize(record.fileSize))")
                if !record.ipfsCid.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("CID")
                            .font(MCTypography.caption)
                            .foregroundStyle(.secondary)
                        AddressMono(address: record.ipfsCid, truncate: true)
                    }
                }
            }
        }
    }

    private func metaRow(_ icon: String, _ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(MCPalette.primaryLight)
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(MCTypography.callout)
            }
        }
    }
}
