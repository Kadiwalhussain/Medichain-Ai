import CryptoKit
import Foundation

/// Ethereum Keccak-256 (not NIST SHA3-256). Used for `onChainRecordId` / CID hashes.
enum Keccak256 {
    static func hash(_ data: Data) -> Data {
        Data(hash(Array(data)))
    }

    static func hex(_ string: String) -> String {
        hex(Data(string.utf8))
    }

    static func hex(_ data: Data) -> String {
        "0x" + hash(data).map { String(format: "%02x", $0) }.joined()
    }

    static func hash(_ message: [UInt8]) -> [UInt8] {
        var state = [UInt64](repeating: 0, count: 25)
        let rate = 136
        var offset = 0
        var block = [UInt8](repeating: 0, count: rate)

        for byte in message {
            block[offset] ^= byte
            offset += 1
            if offset == rate {
                xorIn(&state, block)
                keccakF(&state)
                offset = 0
                block = [UInt8](repeating: 0, count: rate)
            }
        }

        block[offset] ^= 0x01
        block[rate - 1] ^= 0x80
        xorIn(&state, block)
        keccakF(&state)

        var out = [UInt8]()
        out.reserveCapacity(32)
        for i in 0..<4 {
            let lane = state[i]
            for b in 0..<8 {
                out.append(UInt8(truncatingIfNeeded: lane >> (8 * b)))
            }
        }
        return out
    }

    private static func xorIn(_ state: inout [UInt64], _ block: [UInt8]) {
        for i in 0..<(block.count / 8) {
            var lane: UInt64 = 0
            for b in 0..<8 {
                lane |= UInt64(block[i * 8 + b]) << (8 * b)
            }
            state[i] ^= lane
        }
    }

    private static func keccakF(_ state: inout [UInt64]) {
        let roundConstants: [UInt64] = [
            0x0000000000000001, 0x0000000000008082, 0x800000000000808a, 0x8000000080008000,
            0x000000000000808b, 0x0000000080000001, 0x8000000080008081, 0x8000000000008009,
            0x000000000000008a, 0x0000000000000088, 0x0000000080008009, 0x000000008000000a,
            0x000000008000808b, 0x800000000000008b, 0x8000000000008089, 0x8000000000008003,
            0x8000000000008002, 0x8000000000000080, 0x000000000000800a, 0x800000008000000a,
            0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008
        ]
        // r[x][y] flattened as x + 5y
        let rotation: [Int] = [
            0, 1, 62, 28, 27,
            36, 44, 6, 55, 20,
            3, 10, 43, 25, 39,
            41, 45, 15, 21, 8,
            18, 2, 61, 56, 14
        ]
        // dest index for source i = x+5y after π: (x,y) → (y, 2x+3y)
        let pi: [Int] = [
            0, 10, 20, 5, 15,
            16, 1, 11, 21, 6,
            7, 17, 2, 12, 22,
            23, 8, 18, 3, 13,
            14, 24, 9, 19, 4
        ]

        for round in 0..<24 {
            var c = [UInt64](repeating: 0, count: 5)
            for x in 0..<5 {
                c[x] = state[x] ^ state[x + 5] ^ state[x + 10] ^ state[x + 15] ^ state[x + 20]
            }
            var d = [UInt64](repeating: 0, count: 5)
            for x in 0..<5 {
                d[x] = c[(x + 4) % 5] ^ rotl(c[(x + 1) % 5], 1)
            }
            for i in 0..<25 {
                state[i] ^= d[i % 5]
            }

            var b = [UInt64](repeating: 0, count: 25)
            for i in 0..<25 {
                b[pi[i]] = rotl(state[i], rotation[i])
            }

            for y in 0..<5 {
                for x in 0..<5 {
                    let i = x + 5 * y
                    state[i] = b[i] ^ ((~b[(x + 1) % 5 + 5 * y]) & b[(x + 2) % 5 + 5 * y])
                }
            }

            state[0] ^= roundConstants[round]
        }
    }

    private static func rotl(_ value: UInt64, _ n: Int) -> UInt64 {
        if n == 0 { return value }
        return (value << n) | (value >> (64 - n))
    }
}

enum FixtureDigest {
    static func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    static func sha256Hex(_ string: String) -> String {
        sha256Hex(Data(string.utf8))
    }

    static func fakeTx(_ seed: String) -> String {
        "0x" + sha256Hex(seed)
    }

    static func cid(for envelope: Data) -> String {
        "bafydev" + sha256Hex(envelope).prefix(46)
    }

    static func onChainRecordId(_ id: String, wallet: String) -> String {
        Keccak256.hex("\(id):\(wallet.lowercased())")
    }

    static func ipfsCidHash(_ cid: String) -> String {
        Keccak256.hex(cid)
    }

    static func fieldHash(_ value: String) -> String {
        Keccak256.hex(value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
    }

    static func payloadHash(
        bloodGroup: String,
        allergies: String,
        chronicConditions: String,
        currentMedications: String
    ) -> String {
        let joined = [bloodGroup, allergies, chronicConditions, currentMedications]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .joined(separator: "|")
        return Keccak256.hex(joined)
    }
}
