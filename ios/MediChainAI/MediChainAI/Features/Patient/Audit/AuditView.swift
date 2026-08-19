import SwiftUI

struct AuditView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var model = AuditViewModel()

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
        .navigationTitle("Audit Log")
        .navigationBarTitleDisplayMode(.large)
        .refreshable { await model.load(environment) }
        .task(id: "\(environment.path.isSatisfied)|\(model.filterKey)") {
            await model.load(environment)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Searchable trail of uploads, grants, revokes, emergency access, and more. Time is the event timestamp.")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
            CacheFreshnessLabel(fetchedAt: model.cachedAt, now: environment.clock.now)
        }
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(AuditEventType.allCases) { type in
                        filterChip(title: type.title, selected: model.eventType == type) {
                            model.eventType = type
                        }
                    }
                }
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("wallet, tx, record…", text: $model.query)
                    .font(MCTypography.callout)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityLabel("Search audit log")
            }
            .padding(12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous))

            MCTextField(
                title: "Provider",
                text: $model.provider,
                prompt: "0x…",
                keyboard: .asciiCapable
            )

            HStack(alignment: .top, spacing: 12) {
                auditDateField(title: "From", date: $model.dateFrom)
                auditDateField(title: "To", date: $model.dateTo)
                if model.dateFrom != nil || model.dateTo != nil {
                    Button("Clear dates") {
                        model.dateFrom = nil
                        model.dateTo = nil
                    }
                    .font(MCTypography.caption)
                    .padding(.top, 22)
                }
            }
        }
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: MCMetrics.radiusLg, style: .continuous)
                .fill(.ultraThinMaterial)
        }
    }

    private func auditDateField(title: String, date: Binding<Date?>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(MCTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            if date.wrappedValue != nil {
                DatePicker(
                    title,
                    selection: Binding(
                        get: { date.wrappedValue ?? Calendar.current.startOfDay(for: Date()) },
                        set: { date.wrappedValue = $0 }
                    ),
                    displayedComponents: .date
                )
                .labelsHidden()
                .accessibilityLabel(title)
            } else {
                Button("Add date") {
                    date.wrappedValue = Calendar.current.startOfDay(for: Date())
                }
                .font(MCTypography.caption)
                .accessibilityLabel("Add \(title.lowercased()) date")
            }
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
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    @ViewBuilder
    private var content: some View {
        if let errorMessage = model.errorMessage {
            MCErrorBanner(
                message: errorMessage,
                retryTitle: "Try again",
                retry: { Task { await model.load(environment) } }
            )
        }
        if model.isLoading, model.events.isEmpty {
            VStack(spacing: 10) {
                ForEach(0..<5, id: \.self) { _ in
                    MCSkeleton(height: 88, cornerRadius: 12)
                }
            }
            .loadingAccessibility("Loading audit log")
        } else if model.needsWallet {
            MCEmptyState(
                title: "Link a wallet",
                message: "A linked wallet is required to load the audit log.",
                systemImage: "wallet.pass"
            )
        } else if model.events.isEmpty {
            MCEmptyState(
                title: model.filter.isUnfiltered ? "No audit events yet" : "No matching events",
                message: model.filter.isUnfiltered
                    ? "Upload records, grant access, or trigger emergency access to populate this log."
                    : "Clear type, provider, date, or search filters to widen the trail.",
                systemImage: "scroll"
            )
        } else {
            LazyVStack(spacing: 10) {
                ForEach(model.events) { event in
                    AuditEventRow(event: event)
                }
            }
        }
    }
}

struct AuditEventRow: View {
    var event: AuditEventDTO

    var body: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    MCBadge(title: event.eventType, tone: badgeTone)
                    MCBadge(title: event.source.rawValue, tone: .neutral)
                    Spacer(minLength: 8)
                    Text(MCFormat.mediumDateTime(event.timestamp))
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                }
                Text(event.activityTitle)
                    .font(MCTypography.headline)
                if let meta = event.meta, !meta.isEmpty {
                    Text(meta)
                        .font(MCTypography.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                labeledWallet("actor", event.actorWallet)
                if let provider = event.provider, !provider.isEmpty {
                    labeledWallet("provider", provider)
                }
                if let recordId = event.recordId, !recordId.isEmpty {
                    labeledRecord(recordId)
                }
                if let url = event.explorerUrl, let link = URL(string: url) {
                    Link(destination: link) {
                        Label("Explorer", systemImage: "arrow.up.right.square")
                            .font(MCTypography.caption)
                    }
                    .accessibilityLabel("View transaction on explorer")
                } else if let txHash = event.txHash, !txHash.isEmpty {
                    labeledWallet("tx", txHash)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(event.activityTitle), \(MCFormat.mediumDateTime(event.timestamp))")
    }

    private var badgeTone: MCBadge.Tone {
        switch event.eventType {
        case "grant": return .success
        case "revoke": return .warning
        case "emergency", "emergency_claim": return .danger
        case "upload", "critical_update": return .info
        default: return .neutral
        }
    }

    private func labeledWallet(_ label: String, _ value: String) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(MCTypography.caption)
                .foregroundStyle(.secondary)
            AddressMono(address: value)
        }
    }

    private func labeledRecord(_ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("record")
                .font(MCTypography.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(MCTypography.addressMono)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("record \(value)")
    }
}

#Preview {
    NavigationStack {
        AuditView()
    }
    .environment(AppEnvironment(route: .roleShell(.patient), session: SessionStore(persisting: InMemorySessionStore())))
}
