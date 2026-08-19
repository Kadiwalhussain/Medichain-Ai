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
    var crypto: RecordCrypto
    var cache: MetadataStore
    var clock: any Clock
    var path: PathMonitor
    var isRestoringSession = false
    var demoError: String?

    private var didRestore = false
    private let unauthorizedRelay = UnauthorizedRelay()

    init(
        config: AppConfig = .fromBundle(),
        route: AppRoute = .welcome,
        previewRole: Role = .patient,
        session: SessionStore = SessionStore(),
        crypto: RecordCrypto = RecordCrypto(),
        cache: MetadataStore? = nil,
        clock: any Clock = SystemClock(),
        path: PathMonitor? = nil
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
        self.crypto = crypto
        self.clock = clock
        self.cache = cache ?? MetadataStore(clock: clock)
        self.path = path ?? PathMonitor()
        self.api = FixtureAPIClient()
        unauthorizedRelay.handler = { [weak self] token in
            self?.handleUnauthorized(forToken: token)
        }
        DecryptScratch.sweep()
        rebuildClient()
    }

    func openWelcome() {
        setRoute(.welcome)
    }

    func abandonAuth() {
        if session.hasSession {
            signOut()
        } else {
            openWelcome()
        }
    }

    func abandonWallet() {
        if let wallet = session.user?.walletAddress, !wallet.isEmpty {
            routeAfterSession()
        } else {
            abandonAuth()
        }
    }

    func openAuth(_ mode: AuthPlaceholderMode) {
        setRoute(.auth(mode))
    }

    func openWallet() {
        setRoute(.wallet)
    }

    func enterDemo(role: Role) {
        Task { await enterDemoAndWait(role: role) }
    }

    func enterDemoAndWait(role: Role) async {
        demoError = nil
        applyBackend(.fixture, persist: false)
        previewRole = role
        let email: String
        switch role {
        case .patient: email = "patient@demo.medichain"
        case .doctor: email = "doctor@demo.medichain"
        case .hospitalAdmin: email = "hospital@demo.medichain"
        }
        do {
            let session = try await api.login(email: email, password: AuthValidation.demoPassword)
            applyAuthenticated(session)
        } catch {
            demoError = error.medichainDisplay
            route = .welcome
        }
    }

    func openPreviewGallery() {
        setRoute(.previewGallery)
    }

    func signOut() {
        let ownerId = session.user?.id
        session.clear()
        cache.wipe(ownerUserId: ownerId)
        DecryptScratch.sweep()
        previewRole = .patient
        restorePersistedBackend()
        demoError = nil
        setRoute(.welcome)
    }

    func resetFixtureGraph() async {
        guard let fixture = api as? FixtureAPIClient else { return }
        await fixture.reset()
        cache.wipe(ownerUserId: session.user?.id)
        DecryptScratch.sweep()
    }

    func handleUnauthorized(forToken sentToken: String? = nil) {
        if let sentToken, session.tokenBox.current() != sentToken {
            return
        }
        let ownerId = session.user?.id
        session.clear()
        cache.wipe(ownerUserId: ownerId)
        DecryptScratch.sweep()
        if route != .welcome {
            setRoute(.auth(.login))
        }
    }

    func applyAuthenticated(_ auth: AuthSession) {
        demoError = nil
        session.persist(auth)
        routeAfterSession()
    }

    func routeAfterSession() {
        guard let user = session.current?.user else {
            setRoute(.welcome)
            return
        }
        previewRole = user.role
        if let wallet = user.walletAddress, !wallet.isEmpty {
            setRoute(.roleShell(user.role))
        } else {
            setRoute(.wallet)
        }
    }

    func setBackend(_ backend: APIBackend) {
        applyBackend(backend, persist: true)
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

    /// Stale Try-demo banners must not survive Sign in / Sign out / a later Welcome return.
    private func setRoute(_ next: AppRoute) {
        if next != .welcome || route != .welcome {
            demoError = nil
        }
        route = next
    }

    private func rebuildClient() {
        let http = HTTPClient(
            baseURL: config.apiBaseURL,
            clientHeader: config.clientVersionHeader,
            allowLocalhost: config.allowLocalhost,
            tokenProvider: { [tokenBox = session.tokenBox] in tokenBox.current() },
            onUnauthorized: { [relay = unauthorizedRelay] token in relay.fire(forToken: token) }
        )
        api = APIClientFactory.make(backend: config.backend, http: http)
    }

    private func applyBackend(_ backend: APIBackend, persist: Bool) {
        config.backend = backend
        if persist {
            #if DEBUG
            UserDefaults.standard.set(backend.rawValue, forKey: Self.backendOverrideKey)
            #endif
        }
        rebuildClient()
    }

    private func restorePersistedBackend() {
        let restored: APIBackend
        #if DEBUG
        if let raw = UserDefaults.standard.string(forKey: Self.backendOverrideKey),
           let override = APIBackend(rawValue: raw) {
            restored = override
        } else {
            restored = AppConfig.fromBundle().backend
        }
        #else
        restored = AppConfig.fromBundle().backend
        #endif
        guard restored != config.backend else { return }
        config.backend = restored
        rebuildClient()
    }

    #if DEBUG
    private static let backendOverrideKey = "debug.apiBackend"
    #endif
}

final class UnauthorizedRelay: @unchecked Sendable {
    @MainActor var handler: ((String?) -> Void)?

    func fire(forToken token: String?) {
        Task { @MainActor in
            handler?(token)
        }
    }
}
