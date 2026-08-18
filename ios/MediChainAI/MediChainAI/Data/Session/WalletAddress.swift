import Foundation
import Security

enum WalletAddress {
    static let pattern = "^0x[a-fA-F0-9]{40}$"

    static func normalize(_ raw: String) -> String? {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if !value.lowercased().hasPrefix("0x") {
            value = "0x" + value
        }
        value = value.lowercased()
        guard isValid(value) else { return nil }
        return value
    }

    static func isValid(_ raw: String) -> Bool {
        raw.range(of: pattern, options: .regularExpression) != nil
    }

    /// 20 random bytes as lowercase `0x` + 40 hex. No keccak / EIP-55.
    static func generate() -> String {
        var bytes = [UInt8](repeating: 0, count: 20)
        let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        if status != errSecSuccess {
            bytes = (0..<20).map { _ in UInt8.random(in: 0...255) }
        }
        return "0x" + bytes.map { String(format: "%02x", $0) }.joined()
    }
}
