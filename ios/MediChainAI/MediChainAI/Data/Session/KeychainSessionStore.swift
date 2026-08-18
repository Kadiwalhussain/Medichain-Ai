import Foundation
import Security

final class KeychainSessionStore: SessionPersisting, Sendable {
    static let service = "ai.medichain.session"
    static let account = "session"

    func save(_ session: AuthSession) throws {
        let data = try MediChainJSON.encoder().encode(session)
        try delete()
        var query = Self.baseQuery()
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        query[kSecAttrSynchronizable as String] = kCFBooleanFalse
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw APIError.transport("Could not save session (\(status)).")
        }
    }

    func load() throws -> AuthSession? {
        var query = Self.baseQuery()
        query[kSecReturnData as String] = kCFBooleanTrue
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = item as? Data else {
            throw APIError.transport("Could not load session (\(status)).")
        }
        return try MediChainJSON.decode(AuthSession.self, from: data)
    }

    func delete() throws {
        let status = SecItemDelete(Self.baseQuery() as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw APIError.transport("Could not clear session (\(status)).")
        }
    }

    private static func baseQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrSynchronizable as String: kCFBooleanFalse
        ]
    }
}
