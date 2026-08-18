import Foundation

enum FixtureIDs {
    static let ayesha = "seed_user_ayesha"
    static let bilal = "seed_user_bilal"
    static let sara = "seed_user_sara"
    static let hassan = "seed_user_hassan"
    static let fatima = "seed_user_fatima"
    static let city = "seed_user_city"
    static let riverside = "seed_user_riverside"

    static let lipid = "seed_rec_ayesha_lipid"
    static let hba1c = "seed_rec_ayesha_hba1c"
    static let bilalCBC = "seed_rec_bilal_cbc"
    static let saraThyroid = "seed_rec_sara_thyroid"

    static let ayeshaToken = "demo-emergency-token-ayesha"
}

struct FixtureUser {
    var id: String
    var name: String
    var email: String
    var role: Role
    var walletAddress: String?
    var password: String
}

struct FixtureRecord {
    var id: String
    var userId: String
    var title: String
    var type: RecordType
    var facility: String?
    var provider: String?
    var summary: String?
    var mimeType: String
    var fileName: String
    var fileSize: Int
    var ipfsCid: String
    var ipfsCidHash: String
    var onChainRecordId: String
    var patientWallet: String
    var status: RecordStatus
    var txHash: String?
    var chainId: Int?
    var createdAt: Date
    var iv: String
}

struct FixtureInsight {
    var id: String
    var userId: String
    var recordId: String
    var recordTitle: String
    var recordType: String
    var summary: String
    var flaggedValues: [FlaggedValue]
    var questions: [String]
    var sourceExcerpt: String?
    var model: String
    var createdAt: Date
}

struct FixtureAudit {
    var id: String
    var userId: String
    var patientWallet: String
    var actorWallet: String
    var eventType: String
    var provider: String?
    var recordId: String?
    var txHash: String?
    var chainId: Int?
    var meta: String?
    var createdAt: Date
}

struct FixtureCritical {
    var id: String
    var userId: String
    var bloodGroup: String
    var allergies: String
    var chronicConditions: String
    var currentMedications: String
    var emergencyContact: String?
    var notes: String?
    var published: Bool
    var payloadHash: String?
    var updatedAt: Date
    var createdAt: Date
}

struct FixtureToken {
    var userId: String
    var token: String
    var patientWallet: String
    var active: Bool
}

struct FixtureClaim {
    var id: String
    var patientWallet: String
    var providerWallet: String
    var providerUserId: String?
    var durationSeconds: Int
    var expiresAt: Date
    var txHash: String?
    var chainId: Int?
    var createdAt: Date
}

struct AccessCheckResult: Equatable {
    var allowed: Bool
    var reason: AccessReason
}

/// Port of `lib/access/check-access.ts` (hybrid: no contracts).
enum FixtureAccess {
    static func checkRecordAccess(
        sessionUserId: String,
        sessionWallet: String?,
        record: FixtureRecord
    ) -> AccessCheckResult {
        if record.userId == sessionUserId {
            return AccessCheckResult(allowed: true, reason: .owner)
        }
        guard let sessionWallet, !sessionWallet.isEmpty else {
            return AccessCheckResult(allowed: false, reason: .no_wallet)
        }
        return checkOfflineGrant(
            requesterWallet: sessionWallet,
            patientWallet: record.patientWallet,
            recordId: record.id,
            onChainRecordId: record.onChainRecordId,
            grants: [],
            revokes: []
        )
    }

    static func checkOfflineGrant(
        requesterWallet: String,
        patientWallet: String,
        recordId: String,
        onChainRecordId: String,
        grants: [FixtureAudit],
        revokes: [FixtureAudit]
    ) -> AccessCheckResult {
        let requester = requesterWallet.lowercased()
        let patient = patientWallet.lowercased()
        if requester.isEmpty {
            return AccessCheckResult(allowed: false, reason: .no_wallet)
        }
        if requester == patient {
            return AccessCheckResult(allowed: true, reason: .owner)
        }
        if grants.isEmpty {
            return AccessCheckResult(allowed: false, reason: .denied)
        }

        func isRevoked(_ grantRecordId: String?) -> Bool {
            let rid = (grantRecordId ?? "ALL_RECORDS").uppercased()
            if let vaultRevoke = revokes.first(where: { ($0.recordId ?? "").uppercased() == "ALL_RECORDS" }) {
                let grantAt = grants.first(where: { ($0.recordId ?? "ALL_RECORDS").uppercased() == rid })?.createdAt
                if let grantAt, vaultRevoke.createdAt >= grantAt { return true }
            }
            return revokes.contains { revoke in
                let rr = (revoke.recordId ?? "").uppercased()
                guard rr == rid else { return false }
                guard let matchingGrant = grants.first(where: { ($0.recordId ?? "ALL_RECORDS").uppercased() == rid }) else {
                    return true
                }
                return revoke.createdAt >= matchingGrant.createdAt
            }
        }

        for grant in grants {
            let rid = grant.recordId ?? "ALL_RECORDS"
            if isRevoked(rid) { continue }
            if rid.uppercased() == "ALL_RECORDS" {
                return AccessCheckResult(allowed: true, reason: .offline_grant)
            }
            if rid == recordId {
                return AccessCheckResult(allowed: true, reason: .offline_grant)
            }
            if rid.lowercased() == onChainRecordId.lowercased() {
                return AccessCheckResult(allowed: true, reason: .offline_grant)
            }
        }
        return AccessCheckResult(allowed: false, reason: .denied)
    }
}

struct FixtureStore {
    var users: [String: FixtureUser]
    var records: [String: FixtureRecord]
    var insights: [String: FixtureInsight]
    var audits: [FixtureAudit]
    var critical: [String: FixtureCritical]
    var tokens: [String: FixtureToken]
    var claims: [FixtureClaim]
    var blobs: [String: Data]
    var keys: [String: String]
    var workspaces: FixtureWorkspaceFile
    var issuedAt: [String: Date]
    var now: Date

    mutating func nextID(_ prefix: String) -> String {
        "\(prefix)_\(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(12).lowercased())"
    }

    func user(id: String) -> FixtureUser? { users[id] }

    func user(email: String) -> FixtureUser? {
        users.values.first { $0.email == email.lowercased() }
    }

    func user(wallet: String) -> FixtureUser? {
        let w = wallet.lowercased()
        return users.values.first { $0.walletAddress?.lowercased() == w }
    }

    func user(forToken token: String) -> FixtureUser? {
        let parts = token.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard parts.count >= 2, parts[0] == "fixture" else { return nil }
        return users[parts[1]]
    }

    func record(_ id: String) -> FixtureRecord? { records[id] }

    func records(forUser userId: String) -> [FixtureRecord] {
        records.values.filter { $0.userId == userId }.sorted { $0.createdAt > $1.createdAt }
    }

    func grants(patientWallet: String, requesterWallet: String) -> [FixtureAudit] {
        let patient = patientWallet.lowercased()
        let requester = requesterWallet.lowercased()
        return audits
            .filter {
                $0.eventType == "grant"
                    && $0.patientWallet.lowercased() == patient
                    && (($0.provider?.lowercased() == requester) || $0.actorWallet.lowercased() == requester)
            }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func revokes(patientWallet: String, requesterWallet: String) -> [FixtureAudit] {
        let patient = patientWallet.lowercased()
        let requester = requesterWallet.lowercased()
        return audits
            .filter {
                $0.eventType == "revoke"
                    && $0.patientWallet.lowercased() == patient
                    && ($0.provider?.lowercased() == requester)
            }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func access(session: FixtureUser, record: FixtureRecord) -> AccessCheckResult {
        if record.userId == session.id {
            return AccessCheckResult(allowed: true, reason: .owner)
        }
        guard let wallet = session.walletAddress, !wallet.isEmpty else {
            return AccessCheckResult(allowed: false, reason: .no_wallet)
        }
        return FixtureAccess.checkOfflineGrant(
            requesterWallet: wallet,
            patientWallet: record.patientWallet,
            recordId: record.id,
            onChainRecordId: record.onChainRecordId,
            grants: grants(patientWallet: record.patientWallet, requesterWallet: wallet),
            revokes: revokes(patientWallet: record.patientWallet, requesterWallet: wallet)
        )
    }

    mutating func appendAudit(
        userId: String,
        patientWallet: String,
        actorWallet: String,
        eventType: String,
        provider: String? = nil,
        recordId: String? = nil,
        txHash: String? = nil,
        chainId: Int? = 80_002,
        meta: String?
    ) {
        audits.append(
            FixtureAudit(
                id: nextID("aud"),
                userId: userId,
                patientWallet: patientWallet.lowercased(),
                actorWallet: actorWallet.lowercased(),
                eventType: eventType,
                provider: provider?.lowercased(),
                recordId: recordId,
                txHash: txHash,
                chainId: chainId,
                meta: meta,
                createdAt: now
            )
        )
    }
}

// MARK: - Seed file

private final class FixtureBundleAnchor {}

enum FixtureLoader {
    static func bundle() -> Bundle { Bundle(for: FixtureBundleAnchor.self) }

    static func data(named name: String, ext: String = "json", subdirectory: String = "Fixtures") -> Data? {
        let bundle = bundle()
        if let url = bundle.url(forResource: name, withExtension: ext, subdirectory: subdirectory) {
            return try? Data(contentsOf: url)
        }
        if let url = bundle.url(forResource: name, withExtension: ext, subdirectory: "Resources/Fixtures") {
            return try? Data(contentsOf: url)
        }
        if let url = bundle.url(forResource: name, withExtension: ext) {
            return try? Data(contentsOf: url)
        }
        return nil
    }

    static func loadKeys() -> [String: String] {
        guard let data = data(named: "keys") else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }

    static func loadAccounts() throws -> FixtureAccountsFile {
        guard let data = data(named: "demo-accounts") else {
            throw APIError.notConfigured
        }
        return try MediChainJSON.decode(FixtureAccountsFile.self, from: data)
    }

    static func loadWorkspaces() -> FixtureWorkspaceFile {
        guard let data = data(named: "workspaces"),
              let file = try? MediChainJSON.decode(FixtureWorkspaceFile.self, from: data)
        else {
            return FixtureWorkspaceFile.fallback
        }
        return file
    }

    static func seeded(now: Date = Date()) throws -> FixtureStore {
        let file = try loadAccounts()
        let keys = loadKeys()
        let workspaces = loadWorkspaces()
        var users: [String: FixtureUser] = [:]
        for user in file.users {
            users[user.id] = FixtureUser(
                id: user.id,
                name: user.name,
                email: user.email.lowercased(),
                role: user.role,
                walletAddress: user.walletAddress?.lowercased(),
                password: file.password
            )
        }

        var records: [String: FixtureRecord] = [:]
        var blobs: [String: Data] = [:]
        for rec in file.records {
            let wallet = rec.patientWallet
                ?? users[rec.userId]?.walletAddress
                ?? ""
            let envelope = rec.envelopeJSON
            blobs[rec.ipfsCid] = envelope
            records[rec.id] = FixtureRecord(
                id: rec.id,
                userId: rec.userId,
                title: rec.title,
                type: rec.type,
                facility: rec.facility,
                provider: rec.provider,
                summary: rec.summary,
                mimeType: rec.mimeType,
                fileName: rec.fileName,
                fileSize: rec.fileSize,
                ipfsCid: rec.ipfsCid,
                ipfsCidHash: FixtureDigest.ipfsCidHash(rec.ipfsCid),
                onChainRecordId: FixtureDigest.onChainRecordId(rec.id, wallet: wallet),
                patientWallet: wallet.lowercased(),
                status: .confirmed,
                txHash: FixtureDigest.fakeTx("tx-\(rec.id)"),
                chainId: 80_002,
                createdAt: daysAgo(rec.daysAgo, from: now),
                iv: rec.iv
            )
        }

        var insights: [String: FixtureInsight] = [:]
        for insight in file.insights {
            insights[insight.id] = FixtureInsight(
                id: insight.id,
                userId: insight.userId,
                recordId: insight.recordId,
                recordTitle: insight.recordTitle,
                recordType: insight.recordType,
                summary: insight.summary,
                flaggedValues: insight.flaggedValues,
                questions: insight.questions,
                sourceExcerpt: insight.sourceExcerpt,
                model: "demo-seed",
                createdAt: daysAgo(insight.daysAgo, from: now)
            )
        }

        let audits: [FixtureAudit] = file.audits.map { audit in
            FixtureAudit(
                id: audit.id,
                userId: audit.userId,
                patientWallet: audit.patientWallet.lowercased(),
                actorWallet: audit.actorWallet.lowercased(),
                eventType: audit.eventType,
                provider: audit.provider?.lowercased(),
                recordId: audit.recordId,
                txHash: audit.txHashSeed.map(FixtureDigest.fakeTx),
                chainId: 80_002,
                meta: audit.meta,
                createdAt: daysAgo(audit.daysAgo, from: now)
            )
        }

        var critical: [String: FixtureCritical] = [:]
        for info in file.critical {
            let created = daysAgo(info.daysAgo, from: now)
            let hash = FixtureDigest.payloadHash(
                bloodGroup: info.bloodGroup,
                allergies: info.allergies,
                chronicConditions: info.chronicConditions,
                currentMedications: info.currentMedications
            )
            critical[info.userId] = FixtureCritical(
                id: info.id,
                userId: info.userId,
                bloodGroup: info.bloodGroup,
                allergies: info.allergies,
                chronicConditions: info.chronicConditions,
                currentMedications: info.currentMedications,
                emergencyContact: info.emergencyContact,
                notes: info.notes,
                published: info.published,
                payloadHash: hash,
                updatedAt: created,
                createdAt: created
            )
        }

        var tokens: [String: FixtureToken] = [:]
        for token in file.tokens {
            tokens[token.token] = FixtureToken(
                userId: token.userId,
                token: token.token,
                patientWallet: token.patientWallet.lowercased(),
                active: token.active
            )
        }

        let claims: [FixtureClaim] = file.claims.compactMap { claim in
            guard let patient = users[claim.patientUserId],
                  let provider = users[claim.providerUserId],
                  let patientWallet = patient.walletAddress,
                  let providerWallet = provider.walletAddress
            else { return nil }
            return FixtureClaim(
                id: claim.id,
                patientWallet: patientWallet.lowercased(),
                providerWallet: providerWallet.lowercased(),
                providerUserId: provider.id,
                durationSeconds: claim.durationSeconds,
                expiresAt: now.addingTimeInterval(TimeInterval(claim.expiresInSeconds)),
                txHash: FixtureDigest.fakeTx(claim.txHashSeed),
                chainId: 80_002,
                createdAt: now
            )
        }

        return FixtureStore(
            users: users,
            records: records,
            insights: insights,
            audits: audits,
            critical: critical,
            tokens: tokens,
            claims: claims,
            blobs: blobs,
            keys: keys,
            workspaces: workspaces,
            issuedAt: [:],
            now: now
        )
    }

    private static func daysAgo(_ days: Int, from now: Date) -> Date {
        now.addingTimeInterval(TimeInterval(-days * 86_400))
    }
}

struct FixtureAccountsFile: Decodable {
    var password: String
    var users: [SeedUser]
    var records: [SeedRecord]
    var insights: [SeedInsight]
    var audits: [SeedAudit]
    var critical: [SeedCritical]
    var tokens: [SeedToken]
    var claims: [SeedClaim]
}

struct SeedUser: Decodable {
    var id: String
    var name: String
    var email: String
    var role: Role
    var walletAddress: String?
}

struct SeedRecord: Decodable {
    var id: String
    var userId: String
    var title: String
    var type: RecordType
    var facility: String?
    var provider: String?
    var summary: String?
    var fileName: String
    var mimeType: String
    var daysAgo: Int
    var ipfsCid: String
    var iv: String
    var fileSize: Int
    var envelope: EncryptedEnvelope
    var patientWallet: String?

    var envelopeJSON: Data {
        (try? JSONEncoder().encode(envelope)) ?? Data()
    }
}

struct EncryptedEnvelope: Codable {
    var v: Int
    var alg: String
    var iv: String
    var ciphertext: String
    var mimeType: String
    var fileName: String
}

struct SeedInsight: Decodable {
    var id: String
    var userId: String
    var recordId: String
    var recordTitle: String
    var recordType: String
    var summary: String
    var flaggedValues: [FlaggedValue]
    var questions: [String]
    var sourceExcerpt: String?
    var daysAgo: Int
}

struct SeedAudit: Decodable {
    var id: String
    var userId: String
    var patientWallet: String
    var actorWallet: String
    var eventType: String
    var provider: String?
    var recordId: String?
    var txHashSeed: String?
    var meta: String?
    var daysAgo: Int
}

struct SeedCritical: Decodable {
    var id: String
    var userId: String
    var bloodGroup: String
    var allergies: String
    var chronicConditions: String
    var currentMedications: String
    var emergencyContact: String?
    var notes: String?
    var published: Bool
    var daysAgo: Int
}

struct SeedToken: Decodable {
    var userId: String
    var token: String
    var patientWallet: String
    var active: Bool
}

struct SeedClaim: Decodable {
    var id: String
    var patientUserId: String
    var providerUserId: String
    var durationSeconds: Int
    var expiresInSeconds: Int
    var txHashSeed: String
}

struct FixtureWorkspaceFile: Decodable {
    var policies: [HospitalPolicy]
    var city: FixtureFacilitySeed
    var riverside: FixtureFacilitySeed

    static let fallback = FixtureWorkspaceFile(
        policies: [],
        city: FixtureFacilitySeed(
            name: "City General Hospital",
            code: "CGH-01",
            region: "Metro Central",
            network: "MediChain Partner Network",
            departments: []
        ),
        riverside: FixtureFacilitySeed(
            name: "Riverside Clinic",
            code: "RIV-01",
            region: "Riverside District",
            network: "MediChain Partner Network",
            departments: []
        )
    )
}

struct FixtureFacilitySeed: Decodable {
    var name: String
    var code: String
    var region: String
    var network: String
    var departments: [HospitalDepartment]
}
