import SwiftUI

struct PermissionsView: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var model = PermissionsViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                if model.didLoad, !model.contractsConfigured, !model.needsWallet, model.errorMessage == nil {
                    hybridBanner
                }
                if let statusMessage = model.statusMessage {
                    Text(statusMessage)
                        .font(MCTypography.footnote)
                        .foregroundStyle(Color(hex: 0x0F766E))
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            Color(hex: 0x14B8A6).opacity(0.14),
                            in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
                        )
                }
                content
            }
            .padding(20)
        }
        .background(MCScreenBackground())
        .navigationTitle("Permissions")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    model.showGrant = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
                .disabled(!environment.path.isSatisfied || model.needsWallet)
                .accessibilityLabel("Grant access")
            }
        }
        .refreshable { await model.load(environment) }
        .task(id: environment.path.isSatisfied) {
            await model.load(environment)
        }
        .sheet(isPresented: $model.showGrant) {
            GrantPermissionView(
                doctors: model.doctors,
                records: model.records,
                ownWallet: environment.session.user?.walletAddress,
                isOffline: !environment.path.isSatisfied
            ) { request in
                await model.submit(request, environment: environment)
            }
        }
        .confirmationDialog(
            "Revoke access?",
            isPresented: Binding(
                get: { model.pendingRevoke != nil },
                set: { if !$0 { model.pendingRevoke = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Revoke", role: .destructive) {
                Task { await model.revokePending(environment) }
            }
            Button("Cancel", role: .cancel) {
                model.pendingRevoke = nil
            }
        } message: {
            if let grant = model.pendingRevoke {
                Text("\(grant.providerName ?? "This provider") will lose access to \(grant.recordTitle ?? grant.recordId ?? "this scope").")
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Grant or revoke doctor access to your vault or a single record.")
                .font(MCTypography.footnote)
                .foregroundStyle(.secondary)
            CacheFreshnessLabel(fetchedAt: model.cachedAt, now: environment.clock.now)
        }
    }

    private var hybridBanner: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "antenna.radiowaves.left.and.right.slash")
                .foregroundStyle(MCPalette.primaryLight)
                .accessibilityHidden(true)
            Text("Offline / hybrid mode — no contracts configured. Grants are stored in the audit log.")
                .font(MCTypography.footnote)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            MCPalette.primaryLight.opacity(0.1),
            in: RoundedRectangle(cornerRadius: MCMetrics.radius, style: .continuous)
        )
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var content: some View {
        if model.isLoading, model.grants.isEmpty {
            VStack(spacing: 10) {
                ForEach(0..<4, id: \.self) { _ in
                    MCSkeleton(height: 88, cornerRadius: 12)
                }
            }
            .loadingAccessibility("Loading permissions")
        } else if model.needsWallet {
            MCEmptyState(
                title: "Link a wallet",
                message: "Link a wallet to grant or revoke provider access.",
                systemImage: "wallet.pass"
            )
        } else if let errorMessage = model.errorMessage, model.grants.isEmpty {
            MCErrorBanner(
                message: errorMessage,
                retryTitle: "Try again",
                retry: { Task { await model.load(environment) } }
            )
        } else if model.grants.isEmpty {
            MCEmptyState(
                title: "No grants yet",
                message: "Share access with a doctor to get started. Revoked rows stay visible, dimmed.",
                systemImage: "key",
                actionTitle: environment.path.isSatisfied ? "Grant access" : nil,
                action: environment.path.isSatisfied ? { model.showGrant = true } : nil
            )
        } else {
            LazyVStack(spacing: 10) {
                ForEach(model.grants) { grant in
                    PermissionGrantRow(
                        grant: grant,
                        canMutate: environment.path.isSatisfied && !model.isMutating,
                        onRevoke: { model.pendingRevoke = grant }
                    )
                }
            }
        }
    }
}

struct PermissionGrantRow: View {
    var grant: PermissionGrantDTO
    var canMutate: Bool
    var onRevoke: () -> Void

    var body: some View {
        MCCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(grant.providerName ?? "Provider")
                        .font(MCTypography.headline)
                    Spacer(minLength: 8)
                    MCBadge(title: grant.active ? "Active" : "Revoked", tone: grant.active ? .success : .neutral)
                    MCBadge(title: grant.scope.title, tone: .info)
                }
                Text(scopeLine)
                    .font(MCTypography.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                AddressMono(address: grant.providerWallet)
                Text(MCFormat.mediumDateTime(grant.createdAt))
                    .font(MCTypography.caption2)
                    .foregroundStyle(.secondary)
                if grant.active {
                    Button("Revoke", role: .destructive, action: onRevoke)
                        .font(MCTypography.caption)
                        .disabled(!canMutate)
                        .accessibilityLabel("Revoke access for \(grant.providerName ?? grant.providerWallet)")
                }
            }
        }
        .opacity(grant.active ? 1 : 0.5)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var scopeLine: String {
        let title = grant.recordTitle ?? grant.recordId ?? PermissionScopeID.allRecords
        if let meta = grant.meta, !meta.isEmpty {
            return "\(title) · \(meta)"
        }
        return title
    }

    private var accessibilityText: String {
        let status = grant.active ? "Active" : "Revoked"
        return "\(grant.providerName ?? "Provider"), \(status), \(grant.scope.title), \(scopeLine)"
    }
}

#Preview {
    NavigationStack {
        PermissionsView()
    }
    .environment(AppEnvironment(route: .roleShell(.patient), session: SessionStore(persisting: InMemorySessionStore())))
}
