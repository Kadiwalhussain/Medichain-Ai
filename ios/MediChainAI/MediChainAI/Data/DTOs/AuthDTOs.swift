import Foundation

struct UserProfile: Codable, Equatable, Hashable, Sendable {
    var id: String
    var name: String
    var email: String
    var role: Role
    var walletAddress: String?
}

struct AuthSession: Codable, Equatable, Hashable, Sendable {
    var token: String
    var expiresAt: Date
    var user: UserProfile
}

struct RegisterRequest: Encodable, Equatable, Sendable {
    var name: String
    var email: String
    var password: String
    var confirmPassword: String
    var role: Role
}

struct RegisterResponse: Decodable, Equatable, Sendable {
    var message: String
    var user: UserProfile
}

struct LinkWalletUser: Decodable, Equatable, Sendable {
    var id: String
    var walletAddress: String?
    var role: Role
}

struct LinkWalletResponse: Decodable, Equatable, Sendable {
    var message: String
    var user: LinkWalletUser
    var token: String?
    var expiresAt: Date?
}

struct LoginRequest: Encodable, Equatable, Sendable {
    var email: String
    var password: String
}

struct LinkWalletRequest: Encodable, Equatable, Sendable {
    var walletAddress: String
}
