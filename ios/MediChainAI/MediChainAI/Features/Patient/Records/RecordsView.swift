import SwiftUI

struct RecordsView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var model = RecordsViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                filters
                content
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("My Records")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    model.showUpload = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
                .disabled(!environment.path.isSatisfied)
                .accessibilityLabel("Upload record")
            }
        }
        .refreshable { await model.load(environment) }
        .task(id: environment.path.isSatisfied) {
            await model.load(environment)
        }
        .sheet(isPresented: $model.showUpload) {
            UploadRecordView { record in
                model.upsert(record, environment: environment)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Encrypted client-side, pinned to IPFS, indexed by CID hash.")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
            CacheFreshnessLabel(fetchedAt: model.cachedAt, now: environment.clock.now)
        }
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Search by title, facility, provider…", text: $model.search)
                    .font(MCTypography.callout)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            .padding(12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    filterChip(title: "All types", selected: model.typeFilter == nil) {
                        model.typeFilter = nil
                    }
                    ForEach(RecordType.allCases) { type in
                        filterChip(title: type.title, selected: model.typeFilter == type) {
                            model.typeFilter = type
                        }
                    }
                }
            }

            HStack(spacing: 12) {
                DatePicker(
                    "From",
                    selection: Binding(
                        get: { model.dateFrom ?? Date() },
                        set: { model.dateFrom = $0 }
                    ),
                    displayedComponents: .date
                )
                .labelsHidden()
                .opacity(model.dateFrom == nil ? 0.45 : 1)
                .overlay(alignment: .leading) {
                    if model.dateFrom == nil {
                        Text("From")
                            .font(MCTypography.caption)
                            .padding(.leading, 6)
                            .allowsHitTesting(false)
                    }
                }
                .onTapGesture {
                    if model.dateFrom == nil { model.dateFrom = Date() }
                }
                DatePicker(
                    "To",
                    selection: Binding(
                        get: { model.dateTo ?? Date() },
                        set: { model.dateTo = $0 }
                    ),
                    displayedComponents: .date
                )
                .labelsHidden()
                .opacity(model.dateTo == nil ? 0.45 : 1)
                .onTapGesture {
                    if model.dateTo == nil { model.dateTo = Date() }
                }
                if model.dateFrom != nil || model.dateTo != nil {
                    Button("Clear dates") {
                        model.dateFrom = nil
                        model.dateTo = nil
                    }
                    .font(MCTypography.caption)
                }
            }
        }
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous)
                .fill(.ultraThinMaterial)
        }
    }

    private func filterChip(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(MCTypography.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .foregroundStyle(selected ? MCPalette.primaryLight : Color.secondary)
                .background(
                    Capsule().fill(selected ? MCPalette.primaryLight.opacity(0.12) : Color.primary.opacity(0.05))
                )
                .overlay {
                    Capsule().strokeBorder(selected ? MCPalette.primaryLight.opacity(0.4) : Color.primary.opacity(0.08), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var content: some View {
        if model.isLoading, model.records.isEmpty {
            VStack(spacing: 10) {
                ForEach(0..<5, id: \.self) { _ in
                    MCSkeleton(height: 88, cornerRadius: 12)
                }
            }
            .loadingAccessibility("Loading records")
        } else if let errorMessage = model.errorMessage, model.records.isEmpty {
            MCErrorBanner(
                message: errorMessage,
                retryTitle: "Try again",
                retry: { Task { await model.load(environment) } }
            )
        } else if model.filtered.isEmpty {
            if model.records.isEmpty {
                MCEmptyState(
                    title: "No records yet",
                    message: "Upload a file to encrypt it, pin the ciphertext to IPFS, and write the CID hash.",
                    systemImage: "lock.doc",
                    actionTitle: environment.path.isSatisfied ? "Upload record" : nil,
                    action: environment.path.isSatisfied ? { model.showUpload = true } : nil
                )
            } else {
                MCEmptyState(
                    title: "No matching records",
                    message: "Clear search, type, or date filters to see the rest of your vault.",
                    systemImage: "line.3.horizontal.decrease.circle"
                )
            }
        } else {
            LazyVStack(spacing: 10) {
                ForEach(model.filtered) { record in
                    NavigationLink {
                        RecordDetailView(record: record)
                    } label: {
                        RecordRow(record: record)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct RecordRow: View {
    var record: MedicalRecordDTO
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        MCCard {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: record.type.systemImage)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(record.type.chipForeground(isDark: colorScheme == .dark))
                    .frame(width: 40, height: 40)
                    .background(
                        record.type.chipBackground(isDark: colorScheme == .dark),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                    )
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(record.title)
                            .font(MCTypography.headline)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 8)
                        if record.status.isPending {
                            MCBadge(title: "Pending chain", tone: .warning)
                        } else if record.status == .failed {
                            MCBadge(title: "Failed", tone: .danger)
                        }
                    }
                    Text("\(record.type.title) · \(MCFormat.mediumDate(record.createdAt))")
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        Image(systemName: "building.2")
                        Text(record.facility ?? "Patient vault")
                    }
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(record.title), \(record.type.title), \(MCFormat.mediumDate(record.createdAt))")
    }
}

#Preview {
    NavigationStack {
        RecordsView()
    }
    .environment(AppEnvironment(route: .roleShell(.patient), session: SessionStore(persisting: InMemorySessionStore())))
}
