import Foundation

protocol SessionPersisting: AnyObject, Sendable {
    func save(_ session: AuthSession) throws
    func load() throws -> AuthSession?
    func delete() throws
}

final class TokenBox: @unchecked Sendable {
    private let lock = NSLock()
    private var token: String?

    func current() -> String? {
        lock.lock()
        defer { lock.unlock() }
        return token
    }

    func set(_ token: String?) {
        lock.lock()
        self.token = token
        lock.unlock()
    }
}

@MainActor
@Observable
final class SessionStore {
    private(set) var current: AuthSession?
    let tokenBox = TokenBox()
    private let persisting: any SessionPersisting

    init(persisting: any SessionPersisting = KeychainSessionStore()) {
        self.persisting = persisting
        load()
    }

    var token: String? { current?.token }
    var user: UserProfile? { current?.user }
    var hasSession: Bool { current != nil }

    func persist(_ session: AuthSession) {
        current = session
        tokenBox.set(session.token)
        try? persisting.save(session)
    }

    func applyLinkWallet(_ response: LinkWalletResponse) {
        guard var session = current else { return }
        if let token = response.token, !token.isEmpty {
            session.token = token
        }
        if let expiresAt = response.expiresAt {
            session.expiresAt = expiresAt
        }
        session.user.walletAddress = response.user.walletAddress
        session.user.role = response.user.role
        persist(session)
    }

    func clear() {
        current = nil
        tokenBox.set(nil)
        try? persisting.delete()
    }

    func load() {
        current = try? persisting.load()
        tokenBox.set(current?.token)
    }
}

final class InMemorySessionStore: SessionPersisting, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: AuthSession?

    func save(_ session: AuthSession) throws {
        lock.lock()
        stored = session
        lock.unlock()
    }

    func load() throws -> AuthSession? {
        lock.lock()
        defer { lock.unlock() }
        return stored
    }

    func delete() throws {
        lock.lock()
        stored = nil
        lock.unlock()
    }
}
