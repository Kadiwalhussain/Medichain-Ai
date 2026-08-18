import Foundation
import SwiftUI

enum AppRoute: Equatable, Hashable, Sendable {
    case welcome
    case auth(AuthPlaceholderMode)
    case wallet
    case roleShell(Role)
    case previewGallery
}

enum AuthPlaceholderMode: String, Equatable, Hashable, Sendable {
    case login
    case register
}

@MainActor
@Observable
final class AppEnvironment {
    var config: AppConfig
    var route: AppRoute
    var previewRole: Role
    var session: SessionStore
    var api: any MediChainAPI
    var isRestoringSession = false

    private var didRestore = false
    private let unauthorizedRelay = UnauthorizedRelay()

    init(
        config: AppConfig = .fromBundle(),
        route: AppRoute = .welcome,
        previewRole: Role = .patient,
        session: SessionStore = SessionStore()
    ) {
        var resolved = config
        #if DEBUG
        if let raw = UserDefaults.standard.string(forKey: Self.backendOverrideKey),
           let override = APIBackend(rawValue: raw) {
            resolved.backend = override
        }
        #endif
        self.config = resolved
        self.route = route
        self.previewRole = previewRole
        self.session = session
        self.api = UnimplementedAPIClient()
        unauthorizedRelay.handler = { [weak self] in
            self?.handleUnauthorized()
        }
        rebuildClient()
    }

    func openWelcome() {
        route = .welcome
    }

    func openAuth(_ mode: AuthPlaceholderMode) {
        route = .auth(mode)
    }

    func openWallet() {
        route = .wallet
    }

    func enterDemo(role: Role) {
        setBackend(.fixture)
        previewRole = role
        route = .roleShell(role)
    }

    func openPreviewGallery() {
        route = .previewGallery
    }

    func signOut() {
        session.clear()
        previewRole = .patient
        route = .welcome
    }

    func handleUnauthorized() {
        session.clear()
        if route != .welcome {
            route = .auth(.login)
        }
    }

    func applyAuthenticated(_ auth: AuthSession) {
        session.persist(auth)
        routeAfterSession()
    }

    func routeAfterSession() {
        guard let user = session.current?.user else {
            route = .welcome
            return
        }
        previewRole = user.role
        if let wallet = user.walletAddress, !wallet.isEmpty {
            route = .roleShell(user.role)
        } else {
            route = .wallet
        }
    }

    func setBackend(_ backend: APIBackend) {
        config.backend = backend
        #if DEBUG
        UserDefaults.standard.set(backend.rawValue, forKey: Self.backendOverrideKey)
        #endif
        rebuildClient()
    }

    func restoreSessionIfNeeded() async {
        guard !didRestore else { return }
        didRestore = true
        session.load()
        guard let cached = session.current else { return }
        if cached.expiresAt < Date() {
            handleUnauthorized()
            return
        }
        isRestoringSession = true
        defer { isRestoringSession = false }
        do {
            let refreshed = try await api.me()
            applyAuthenticated(refreshed)
        } catch {
            if (error as? APIError)?.isUnauthorized == true {
                return
            }
            applyAuthenticated(cached)
        }
    }

    private func rebuildClient() {
        let http = HTTPClient(
            baseURL: config.apiBaseURL,
            clientHeader: config.clientVersionHeader,
            tokenProvider: { [tokenBox = session.tokenBox] in tokenBox.current() },
            onUnauthorized: { [relay = unauthorizedRelay] in relay.fire() }
        )
        api = APIClientFactory.make(backend: config.backend, http: http)
    }

    #if DEBUG
    private static let backendOverrideKey = "debug.apiBackend"
    #endif
}

final class UnauthorizedRelay: @unchecked Sendable {
    @MainActor var handler: (() -> Void)?

    func fire() {
        Task { @MainActor in
            handler?()
        }
    }
}
