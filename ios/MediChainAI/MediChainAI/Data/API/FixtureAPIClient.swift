import Foundation

/// In-memory DEMO_ACCOUNTS graph. Mutations stay on this actor.
actor FixtureAPIClient: MediChainAPI {
    private let tokenProvider: @Sendable () -> String?
    private let clock: @Sendable () -> Date
    private var store: FixtureStore
    private var issueCounter = 0

    init(
        tokenProvider: @escaping @Sendable () -> String? = { nil },
        now: Date? = nil,
        clock: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.tokenProvider = tokenProvider
        self.clock = clock
        let seedNow = now ?? clock()
        do {
            self.store = try FixtureLoader.seeded(now: seedNow)
        } catch {
            self.store = FixtureStore(
                users: [:],
                records: [:],
                insights: [:],
                audits: [],
                critical: [:],
                tokens: [:],
                claims: [],
                blobs: [:],
                keys: [:],
                workspaces: .fallback,
                issuedAt: [:],
                now: seedNow
            )
        }
    }

    func reset(now: Date? = nil) {
        let seedNow = now ?? clock()
        store = (try? FixtureLoader.seeded(now: seedNow)) ?? store
        issueCounter = 0
    }

    private func now() -> Date { clock() }

    // MARK: Auth

    func login(email: String, password: String) async throws -> AuthSession {
        let normalized = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard let user = store.user(email: normalized), user.password == password else {
            throw APIError.unauthorized("Invalid email or password")
        }
        return issueSession(user)
    }

    func register(_ body: RegisterRequest) async throws -> RegisterResponse {
        if let nameError = AuthValidation.nameError(body.name) {
            throw APIError.badRequest(nameError)
        }
        if let emailError = AuthValidation.emailError(body.email) {
            throw APIError.badRequest(emailError)
        }
        if let passwordError = AuthValidation.passwordError(body.password) {
            throw APIError.badRequest(passwordError)
        }
        if let confirmError = AuthValidation.confirmPasswordError(password: body.password, confirm: body.confirmPassword) {
            throw APIError.badRequest(confirmError)
        }
        let email = body.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if store.user(email: email) != nil {
            throw APIError.conflict("An account with this email already exists.")
        }
        let user = FixtureUser(
            id: store.nextID("user"),
            name: body.name.trimmingCharacters(in: .whitespacesAndNewlines),
            email: email,
            role: body.role,
            walletAddress: nil,
            password: body.password
        )
        store.users[user.id] = user
        return RegisterResponse(
            message: "Account created successfully",
            user: profile(user)
        )
    }

    func me() async throws -> AuthSession {
        issueSession(try requireUser())
    }

    func linkWallet(address: String) async throws -> LinkWalletResponse {
        var user = try requireUser()
        guard let wallet = WalletAddress.normalize(address) else {
            throw APIError.badRequest("Enter a valid 0x wallet address")
        }
        if let existing = store.user(wallet: wallet), existing.id != user.id {
            throw APIError.conflict("This wallet is already linked to another account.")
        }
        user.walletAddress = wallet
        store.users[user.id] = user
        let session = issueSession(user)
        return LinkWalletResponse(
            message: "Wallet linked successfully",
            user: LinkWalletUser(id: user.id, walletAddress: wallet, role: user.role),
            token: session.token,
            expiresAt: session.expiresAt
        )
    }

    // MARK: Records

    func listRecords() async throws -> [MedicalRecordDTO] {
        let user = try requireUser()
        return store.records(forUser: user.id).map(dto)
    }

    func getRecord(id: String) async throws -> RecordDetailResponse {
        let user = try requireUser()
        guard let record = store.record(id) else { throw APIError.notFound("Not found") }
        let access = store.access(session: user, record: record)
        guard access.allowed else {
            throw APIError.forbidden("Access Denied")
        }
        return RecordDetailResponse(record: detail(record), access: access.reason)
    }

    func createRecord(_ body: CreateRecordRequest) async throws -> MedicalRecordDTO {
        let user = try requireUser()
        guard user.role == .patient else {
            throw APIError.forbidden("Only patient accounts can upload vault records")
        }
        guard let sessionWallet = user.walletAddress else {
            throw APIError.badRequest("Link a wallet before uploading records")
        }
        guard sessionWallet == body.patientWallet.lowercased() else {
            throw APIError.forbidden("Wallet does not match linked account")
        }
        guard body.title.count >= 1, body.fileName.count >= 1, body.ipfsCid.count >= 10 else {
            throw APIError.badRequest("Validation failed")
        }
        let id = "rec_\(String(Int(store.now.timeIntervalSince1970), radix: 36))_\(store.nextID("n").suffix(7))"
        let wallet = body.patientWallet.lowercased()
        let record = FixtureRecord(
            id: id,
            userId: user.id,
            title: body.title,
            type: body.type,
            facility: body.facility,
            provider: body.provider,
            summary: body.summary,
            mimeType: body.mimeType,
            fileName: body.fileName,
            fileSize: body.fileSize,
            ipfsCid: body.ipfsCid,
            ipfsCidHash: FixtureDigest.ipfsCidHash(body.ipfsCid),
            onChainRecordId: FixtureDigest.onChainRecordId(id, wallet: wallet),
            patientWallet: wallet,
            status: .pendingChain,
            txHash: nil,
            chainId: nil,
            createdAt: now(),
            iv: body.iv
        )
        store.records[id] = record
        store.keys[id] = body.aesKeyRawBase64
        store.appendAudit(
            userId: user.id,
            patientWallet: wallet,
            actorWallet: wallet,
            eventType: "upload",
            recordId: id,
            meta: "Uploaded \(body.title)",
            createdAt: now()
        )
        return dto(record)
    }

    func patchRecord(id: String, _ body: PatchRecordRequest) async throws -> PatchedRecordDTO {
        let user = try requireUser()
        guard var record = store.record(id), record.userId == user.id else {
            throw APIError.notFound("Not found")
        }
        if let status = body.status { record.status = status }
        if let txHash = body.txHash { record.txHash = txHash }
        if let chainId = body.chainId { record.chainId = chainId }
        store.records[id] = record
        return PatchedRecordDTO(
            id: record.id,
            status: record.status.rawValue,
            txHash: record.txHash,
            chainId: record.chainId,
            ipfsCid: record.ipfsCid,
            onChainRecordId: record.onChainRecordId,
            ipfsCidHash: record.ipfsCidHash
        )
    }

    func decryptKey(recordId: String) async throws -> DecryptKeyResponse {
        let user = try requireUser()
        if user.role == .hospitalAdmin {
            throw APIError.forbidden("Access Denied")
        }
        guard let record = store.record(recordId) else { throw APIError.notFound("Not found") }
        let access = store.access(session: user, record: record)
        guard access.allowed else {
            throw APIError.forbidden(
                access.reason == .no_wallet
                    ? "You do not have permission to decrypt this record. Connect a wallet with an active grant."
                    : "No active grant for your wallet. Request access from the patient."
            )
        }
        // Bundled keys.json, then in-session uploads. Never RECORD_KEK.
        guard let key = store.keys[record.id] else {
            throw APIError.notFound("Decrypt key is not in the fixture map")
        }
        if access.reason != .owner, let wallet = user.walletAddress {
            store.appendAudit(
                userId: record.userId,
                patientWallet: record.patientWallet,
                actorWallet: wallet,
                eventType: "view",
                provider: wallet,
                recordId: record.id,
                meta: "decrypt-key · \(access.reason.rawValue)",
                createdAt: now()
            )
        }
        return DecryptKeyResponse(
            aesKeyRawBase64: key,
            ipfsCid: record.ipfsCid,
            mimeType: record.mimeType,
            fileName: record.fileName,
            iv: record.iv,
            access: access.reason
        )
    }

    func uploadEncryptedEnvelope(_ data: Data, fileName: String) async throws -> IPFSUploadResponse {
        _ = try requireUser()
        if data.count > 30 * 1024 * 1024 {
            throw APIError.badRequest("Encrypted payload too large (max 30MB)")
        }
        guard data.first == UInt8(ascii: "{") else {
            throw APIError.badRequest("Rejected: payload must be an encrypted JSON envelope. Encrypt client-side first.")
        }
        let cid = FixtureDigest.cid(for: data)
        store.blobs[cid] = data
        return IPFSUploadResponse(
            cid: cid,
            gatewayUrl: "/api/ipfs/\(cid)",
            provider: "local",
            pinataConfigured: false
        )
    }

    func fetchEncryptedBlob(cid: String) async throws -> Data {
        _ = try requireUser()
        guard cid.count >= 10 else { throw APIError.badRequest("Invalid CID") }
        let known = store.records.values.contains { $0.ipfsCid == cid }
        guard known, let data = store.blobs[cid] else {
            throw APIError.notFound("Blob not found")
        }
        return data
    }

    // MARK: Permissions

    func listPermissions() async throws -> PermissionsResponse {
        let user = try requireUser()
        guard user.role == .patient else { throw APIError.forbidden("Patients only") }
        guard let wallet = user.walletAddress else {
            throw APIError.badRequest("Link a wallet first")
        }
        let grants = store.audits
            .filter { $0.eventType == "grant" && $0.patientWallet.lowercased() == wallet }
            .sorted { $0.createdAt > $1.createdAt }
        let revokes = store.audits
            .filter { $0.eventType == "revoke" && $0.patientWallet.lowercased() == wallet }
            .sorted { $0.createdAt > $1.createdAt }
        let doctors = store.users.values.filter { $0.role == .doctor }
        let records = store.records(forUser: user.id)

        func isRevoked(provider: String, recordId: String?, grantAt: Date) -> Bool {
            let rid = (recordId ?? "ALL_RECORDS").uppercased()
            return revokes.contains { revoke in
                guard (revoke.provider ?? "").lowercased() == provider else { return false }
                guard revoke.createdAt >= grantAt else { return false }
                let rr = (revoke.recordId ?? "ALL_RECORDS").uppercased()
                return rr == rid || rr == "ALL_RECORDS"
            }
        }

        let list: [PermissionGrantDTO] = grants.map { grant in
            let provider = (grant.provider ?? grant.actorWallet).lowercased()
            let rec = records.first {
                $0.id == grant.recordId
                    || $0.onChainRecordId == grant.recordId
                    || $0.onChainRecordId.lowercased() == grant.recordId?.lowercased()
            }
            return PermissionGrantDTO(
                id: grant.id,
                providerWallet: provider,
                providerName: store.user(wallet: provider)?.name,
                providerEmail: store.user(wallet: provider)?.email,
                recordId: grant.recordId,
                recordTitle: grant.recordId == "ALL_RECORDS"
                    ? "All records (vault-wide)"
                    : (rec?.title ?? grant.recordId),
                scope: grant.recordId == "ALL_RECORDS" ? .vault : .record,
                active: !isRevoked(provider: provider, recordId: grant.recordId, grantAt: grant.createdAt),
                meta: grant.meta,
                txHash: grant.txHash,
                createdAt: grant.createdAt
            )
        }

        return PermissionsResponse(
            grants: list,
            doctors: doctors.map {
                PermissionDoctorDTO(id: $0.id, name: $0.name, email: $0.email, walletAddress: $0.walletAddress)
            },
            records: records.map {
                PermissionRecordDTO(id: $0.id, title: $0.title, type: $0.type.rawValue, onChainRecordId: $0.onChainRecordId)
            },
            contractsConfigured: false
        )
    }

    func updatePermission(_ body: PermissionActionRequest) async throws -> PermissionActionResponse {
        let user = try requireUser()
        guard user.role == .patient else { throw APIError.forbidden("Patients only") }
        guard let patientWallet = user.walletAddress else {
            throw APIError.badRequest("Link a wallet before managing permissions")
        }
        guard body.action == "grant" || body.action == "revoke" else {
            throw APIError.badRequest("Validation failed")
        }
        guard let provider = WalletAddress.normalize(body.providerWallet) else {
            throw APIError.badRequest("Validation failed")
        }
        if provider == patientWallet.lowercased() {
            throw APIError.badRequest("Cannot grant access to your own wallet")
        }
        if body.recordId.isEmpty {
            throw APIError.badRequest("Validation failed")
        }
        let recordId = body.recordId
        if recordId != "ALL_RECORDS" {
            let owned = store.records(forUser: user.id).contains {
                $0.id == recordId || $0.onChainRecordId.lowercased() == recordId.lowercased()
            }
            if !owned { throw APIError.notFound("Record not found in your vault") }
        }
        let defaultMeta: String
        if body.action == "grant" {
            defaultMeta = recordId == "ALL_RECORDS"
                ? "Granted vault-wide access to \(provider.prefix(10))…"
                : "Granted access to record \(recordId)"
        } else {
            defaultMeta = recordId == "ALL_RECORDS"
                ? "Revoked vault-wide access from \(provider.prefix(10))…"
                : "Revoked access to record \(recordId)"
        }
        store.appendAudit(
            userId: user.id,
            patientWallet: patientWallet,
            actorWallet: patientWallet,
            eventType: body.action,
            provider: provider,
            recordId: recordId,
            meta: body.meta ?? defaultMeta,
            createdAt: now()
        )
        return PermissionActionResponse(
            ok: true,
            action: body.action,
            providerWallet: provider,
            recordId: recordId,
            hybrid: true,
            message: "Permission saved offline (audit mirror). Deploy contracts for on-chain enforcement."
        )
    }

    // MARK: Emergency

    func getCriticalInfo() async throws -> CriticalInfoResponse {
        let user = try requireUser()
        return criticalResponse(for: user.id)
    }

    func putCriticalInfo(_ body: CriticalInfoRequest) async throws -> CriticalInfoResponse {
        let user = try requireUser()
        guard user.role == .patient else { throw APIError.forbidden("Patients only") }
        guard let wallet = user.walletAddress else { throw APIError.badRequest("Link a wallet first") }
        guard !body.bloodGroup.isEmpty, !body.allergies.isEmpty,
              !body.chronicConditions.isEmpty, !body.currentMedications.isEmpty
        else {
            throw APIError.badRequest("Invalid body")
        }
        let hash = FixtureDigest.payloadHash(
            bloodGroup: body.bloodGroup,
            allergies: body.allergies,
            chronicConditions: body.chronicConditions,
            currentMedications: body.currentMedications
        )
        var info = store.critical[user.id] ?? FixtureCritical(
            id: store.nextID("info"),
            userId: user.id,
            bloodGroup: body.bloodGroup,
            allergies: body.allergies,
            chronicConditions: body.chronicConditions,
            currentMedications: body.currentMedications,
            emergencyContact: body.emergencyContact,
            notes: body.notes,
            published: body.published,
            payloadHash: hash,
            updatedAt: store.now,
            createdAt: store.now
        )
        info.bloodGroup = body.bloodGroup
        info.allergies = body.allergies
        info.chronicConditions = body.chronicConditions
        info.currentMedications = body.currentMedications
        info.emergencyContact = body.emergencyContact
        info.notes = body.notes
        info.published = body.published
        info.payloadHash = hash
        info.updatedAt = store.now
        store.critical[user.id] = info

        if store.tokens.values.first(where: { $0.userId == user.id }) == nil {
            let token = FixtureDigest.sha256Hex("er-\(user.id)-\(store.now.timeIntervalSince1970)")
            store.tokens[token] = FixtureToken(
                userId: user.id,
                token: token,
                patientWallet: wallet,
                active: true
            )
        }
        store.appendAudit(
            userId: user.id,
            patientWallet: wallet,
            actorWallet: wallet,
            eventType: "critical_update",
            meta: "Updated emergency critical info",
            createdAt: now()
        )
        return criticalResponse(for: user.id)
    }

    func getEmergencyTeaser(token: String) async throws -> EmergencyTeaser {
        guard let row = store.tokens[token], row.active else {
            throw APIError.notFound("Invalid or inactive token")
        }
        let published = store.critical[row.userId]?.published ?? false
        let first = store.user(id: row.userId)?.name.split(separator: " ").first.map(String.init) ?? "Patient"
        return EmergencyTeaser(
            token: row.token,
            patientWallet: row.patientWallet,
            patientName: first,
            criticalPublished: published
        )
    }

    func claimEmergency(_ body: EmergencyClaimRequest) async throws -> EmergencyClaimDTO {
        let user = try requireUser()
        if user.role == .patient {
            throw APIError.forbidden("Patients cannot claim emergency access on others.")
        }
        guard let sessionWallet = user.walletAddress else {
            throw APIError.badRequest("Link a provider wallet before claiming emergency access.")
        }
        guard sessionWallet == body.providerWallet.lowercased() else {
            throw APIError.forbidden("providerWallet must match the wallet linked to your account.")
        }
        guard body.durationSeconds >= 60, body.durationSeconds <= 7 * 24 * 3600 else {
            throw APIError.badRequest("Invalid body")
        }
        guard let tokenRow = store.tokens[body.token], tokenRow.active else {
            throw APIError.notFound("Invalid token")
        }
        if tokenRow.patientWallet == sessionWallet {
            throw APIError.badRequest("Cannot claim emergency access on your own token")
        }
        guard store.critical[tokenRow.userId]?.published == true else {
            throw APIError.badRequest("Patient has not published critical info")
        }
        let claim = FixtureClaim(
            id: store.nextID("claim"),
            patientWallet: tokenRow.patientWallet,
            providerWallet: sessionWallet,
            providerUserId: user.id,
            durationSeconds: body.durationSeconds,
            expiresAt: now().addingTimeInterval(TimeInterval(body.durationSeconds)),
            txHash: body.txHash,
            chainId: body.chainId,
            createdAt: now()
        )
        store.claims.append(claim)
        store.appendAudit(
            userId: tokenRow.userId,
            patientWallet: tokenRow.patientWallet,
            actorWallet: sessionWallet,
            eventType: "emergency",
            provider: sessionWallet,
            txHash: body.txHash,
            chainId: body.chainId,
            meta: "duration=\(body.durationSeconds)",
            createdAt: now()
        )
        return claimDTO(claim)
    }

    func revealEmergency(token: String, providerWallet: String) async throws -> EmergencyReveal {
        let user = try requireUser()
        guard let row = store.tokens[token], row.active else {
            throw APIError.notFound("Invalid token")
        }
        guard let sessionWallet = user.walletAddress else {
            throw APIError.unauthorized("Connect a provider wallet")
        }
        if !providerWallet.isEmpty, providerWallet.lowercased() != sessionWallet {
            throw APIError.forbidden("Use the wallet linked to your signed-in provider account.")
        }
        let claim = store.claims
            .filter {
                $0.patientWallet == row.patientWallet
                    && $0.providerWallet == sessionWallet
                    && $0.expiresAt > now()
                    && ($0.providerUserId == user.id || $0.providerUserId == nil)
            }
            .sorted { $0.createdAt > $1.createdAt }
            .first
        let isOwner = sessionWallet == row.patientWallet
        guard claim != nil || isOwner else {
            throw APIError.forbidden("Sign emergencyAccess on-chain (or complete offline claim) first.")
        }
        guard let info = store.critical[row.userId], info.published else {
            throw APIError.notFound("Critical info not published")
        }
        return EmergencyReveal(
            patientWallet: row.patientWallet,
            critical: CriticalSubset(
                bloodGroup: info.bloodGroup,
                allergies: info.allergies,
                chronicConditions: info.chronicConditions,
                currentMedications: info.currentMedications,
                emergencyContact: info.emergencyContact,
                notes: info.notes
            ),
            claim: claim.map {
                RevealClaim(expiresAt: $0.expiresAt, txHash: $0.txHash, providerWallet: $0.providerWallet)
            }
        )
    }

    // MARK: AI

    func listInsights() async throws -> [AiInsightListItem] {
        let user = try requireUser()
        return store.insights.values
            .filter { $0.userId == user.id }
            .sorted { $0.createdAt > $1.createdAt }
            .map(listItem)
    }

    func getInsight(id: String) async throws -> AiInsightDetail {
        let user = try requireUser()
        guard let insight = store.insights[id], insight.userId == user.id else {
            throw APIError.notFound("Not found")
        }
        return detail(insight)
    }

    func analyzeReport(_ body: AnalyzeReportRequest) async throws -> AnalyzeReportResponse {
        let user = try requireUser()
        if (body.text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true) && body.imageBase64 == nil {
            throw APIError.badRequest("Provide report text or an image for analysis")
        }
        var recordTitle = body.title ?? "Medical report"
        var recordType = body.recordType ?? "other"
        var recordId = body.recordId
        if let requested = body.recordId {
            guard let record = store.record(requested), record.userId == user.id else {
                throw APIError.notFound("Record not found")
            }
            recordTitle = record.title
            recordType = record.type.rawValue
            recordId = record.id
        }
        let analysis = cannedAnalysis(title: recordTitle, text: body.text ?? "")
        if body.persist {
            let insight = FixtureInsight(
                id: store.nextID("insight"),
                userId: user.id,
                recordId: recordId ?? "",
                recordTitle: recordTitle,
                recordType: recordType,
                summary: analysis.summary,
                flaggedValues: analysis.flaggedValues,
                questions: analysis.questionsForDoctor,
                sourceExcerpt: body.text.map { String($0.prefix(800)) },
                model: "mock-local",
                createdAt: store.now
            )
            store.insights[insight.id] = insight
            return AnalyzeReportResponse(
                analysis: analysis,
                insightId: insight.id,
                aiConfigured: false,
                mistralConfigured: false,
                claudeConfigured: false
            )
        }
        return AnalyzeReportResponse(
            analysis: analysis,
            insightId: nil,
            aiConfigured: false,
            mistralConfigured: false,
            claudeConfigured: false
        )
    }

    nonisolated func streamChat(insightId: String, question: String) -> AsyncThrowingStream<ChatSSEEvent, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    let mock = try await cannedChat(insightId: insightId, question: question)
                    let chunks = mock.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
                    var buffer = ""
                    for (index, chunk) in chunks.enumerated() {
                        buffer += chunk
                        if index < chunks.count - 1 { buffer += " " }
                        if buffer.count >= 80 || index == chunks.count - 1 {
                            continuation.yield(.text(buffer))
                            buffer = ""
                        }
                    }
                    continuation.yield(.done)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    private func cannedChat(insightId: String, question: String) throws -> String {
        let user = try requireUser()
        if question.trimmingCharacters(in: .whitespacesAndNewlines).count < 3 {
            throw APIError.badRequest("Invalid body")
        }
        guard let insight = store.insights[insightId], insight.userId == user.id else {
            throw APIError.notFound("Insight not found")
        }
        return """
        Based on the educational summary of “\(insight.recordTitle)”, here’s a careful clarifying note (demo mode without MISTRAL_API_KEY):

        \(insight.summary.prefix(400))

        Regarding your question (“\(question)”): I can only offer general health literacy context. Please bring this report to your clinician for personal medical advice. Flagged items count: \(insight.flaggedValues.count).
        """
    }

    func clinicalBrief(patientId: String) async throws -> ClinicalBriefResponse {
        let user = try requireUser()
        guard user.role == .doctor else { throw APIError.forbidden("Doctors only") }
        let workspace = doctorWorkspace(for: user)
        guard let patient = workspace.patients.first(where: { $0.id == patientId }) else {
            throw APIError.notFound("Patient not in your shared list")
        }
        let snapshot: String
        if let info = patient.criticalInfo {
            snapshot = "\(patient.name) has \(patient.records.count) shared record(s) on MediChain. Known context: \(info.chronicConditions). Allergies: \(info.allergies). Meds: \(info.currentMedications)."
        } else {
            snapshot = "\(patient.name) has \(patient.records.count) shared record(s) on MediChain. No emergency critical card is currently unlocked for this session."
        }
        let brief = ClinicalBrief(
            headline: "Visit prep — \(patient.name)",
            patientSnapshot: snapshot + (patient.emergencyClaim?.active == true ? " ⚠ Active emergency access window." : ""),
            priorities: [
                patient.insights.first.map { "Review AI insight: \($0.recordTitle)" } ?? "Confirm reason for visit and current symptoms",
                "Reconcile medications against latest prescriptions",
                "Verify open labs against clinical goals"
            ],
            redFlags: patient.criticalInfo.map { ["Allergies: \($0.allergies)", $0.chronicConditions] }
                ?? ["No critical card unlocked — ask patient for allergies / meds verbally"],
            suggestedQuestions: [
                "What symptoms or goals brought you in today?",
                "Any changes to medications or new side effects?",
                "Which recent lab results concern you most?"
            ],
            handoffNotes: "Educational brief only — confirm all findings with source records and clinical judgment. (Offline demo mode — set MISTRAL_API_KEY for live Mistral briefs.)",
            model: "mock-local",
            generatedAt: store.now
        )
        return ClinicalBriefResponse(brief: brief, aiConfigured: false)
    }

    func facilityOps() async throws -> FacilityOpsResponse {
        let user = try requireUser()
        guard user.role == .hospitalAdmin else { throw APIError.forbidden("Hospital admins only") }
        let workspace = hospitalWorkspace(for: user)
        let brief = FacilityOpsBrief(
            headline: "\(workspace.facility.name) — ops snapshot",
            capacity: "Average occupancy ~\(workspace.stats.avgOccupancy)%. \(workspace.departments.prefix(2).map { "\($0.name) \(Int($0.occupancy * 100))%" }.joined(separator: " · ")).",
            riskWatch: [
                workspace.stats.emergencyClaims > 0
                    ? "\(workspace.stats.emergencyClaims) active emergency break-glass claim(s)"
                    : "No active emergency claims",
                "Review access grants older than 30 days for least-privilege cleanup",
                "Ensure AI usage stays on-demand (cost control)"
            ],
            actionItems: [
                "Audit providers with zero views but open grants",
                "Confirm emergency QR tokens are current for high-risk patients",
                "Share weekly compliance digest with department leads"
            ],
            complianceNotes: "Admins see metadata and aggregates only — plaintext clinical files stay encrypted. (Offline demo mode if no MISTRAL_API_KEY.)",
            model: "mock-local",
            generatedAt: store.now
        )
        return FacilityOpsResponse(brief: brief, aiConfigured: false)
    }

    // MARK: Workspaces

    func doctorWorkspace() async throws -> DoctorWorkspaceDTO {
        let user = try requireUser()
        guard user.role == .doctor else { throw APIError.forbidden("Doctors only") }
        return doctorWorkspace(for: user)
    }

    func hospitalWorkspace() async throws -> HospitalWorkspaceDTO {
        let user = try requireUser()
        guard user.role == .hospitalAdmin else { throw APIError.forbidden("Hospital admins only") }
        return hospitalWorkspace(for: user)
    }

    func audit(_ filter: AuditFilter) async throws -> [AuditEventDTO] {
        let user = try requireUser()
        guard let wallet = user.walletAddress else {
            throw APIError.badRequest("No wallet linked")
        }
        var events = store.audits.filter { $0.patientWallet.lowercased() == wallet }
        if let type = filter.eventType, type != "all", !type.isEmpty {
            events = events.filter { $0.eventType == type }
        }
        if let provider = filter.provider?.lowercased(), !provider.isEmpty {
            events = events.filter {
                ($0.provider?.contains(provider) ?? false) || $0.actorWallet.contains(provider)
            }
        }
        if let from = filter.from, let start = DateCodec.date(from: from) ?? isoDate(from) {
            events = events.filter { $0.createdAt >= start }
        }
        if let to = filter.to {
            let end = DateCodec.date(from: to)
                ?? isoDate(to + "T23:59:59")
                ?? isoDate(to)
            if let end { events = events.filter { $0.createdAt <= end } }
        }
        if let q = filter.q?.lowercased(), !q.isEmpty {
            events = events.filter {
                $0.actorWallet.contains(q)
                    || ($0.provider?.contains(q) ?? false)
                    || ($0.recordId?.lowercased().contains(q) ?? false)
                    || ($0.txHash?.lowercased().contains(q) ?? false)
                    || $0.eventType.contains(q)
                    || ($0.meta?.lowercased().contains(q) ?? false)
            }
        }
        return events
            .sorted { $0.createdAt > $1.createdAt }
            .prefix(250)
            .map { audit in
                AuditEventDTO(
                    id: audit.id,
                    source: .db,
                    eventType: audit.eventType,
                    actorWallet: audit.actorWallet,
                    provider: audit.provider,
                    recordId: audit.recordId,
                    txHash: audit.txHash,
                    chainId: audit.chainId,
                    timestamp: audit.createdAt,
                    explorerUrl: nil,
                    meta: audit.meta
                )
            }
    }

    // MARK: Internals

    private func requireUser() throws -> FixtureUser {
        guard let token = tokenProvider(), let user = store.user(forToken: token) else {
            throw APIError.unauthorized("Unauthorized")
        }
        return user
    }

    private func issueSession(_ user: FixtureUser) -> AuthSession {
        issueCounter += 1
        let token = "fixture.\(user.id).\(issueCounter)"
        return AuthSession(
            token: token,
            expiresAt: store.now.addingTimeInterval(30 * 24 * 60 * 60),
            user: profile(user)
        )
    }

    private func profile(_ user: FixtureUser) -> UserProfile {
        UserProfile(
            id: user.id,
            name: user.name,
            email: user.email,
            role: user.role,
            walletAddress: user.walletAddress
        )
    }

    private func dto(_ record: FixtureRecord) -> MedicalRecordDTO {
        MedicalRecordDTO(
            id: record.id,
            title: record.title,
            type: record.type,
            facility: record.facility,
            provider: record.provider,
            summary: record.summary,
            mimeType: record.mimeType,
            fileName: record.fileName,
            fileSize: record.fileSize,
            ipfsCid: record.ipfsCid,
            ipfsCidHash: record.ipfsCidHash,
            onChainRecordId: record.onChainRecordId,
            patientWallet: record.patientWallet,
            status: record.status,
            txHash: record.txHash,
            chainId: record.chainId,
            createdAt: record.createdAt
        )
    }

    private func detail(_ record: FixtureRecord) -> RecordDetailRecord {
        RecordDetailRecord(
            id: record.id,
            userId: record.userId,
            title: record.title,
            type: record.type,
            facility: record.facility,
            provider: record.provider,
            summary: record.summary,
            mimeType: record.mimeType,
            fileName: record.fileName,
            fileSize: record.fileSize,
            ipfsCid: record.ipfsCid,
            ipfsCidHash: record.ipfsCidHash,
            onChainRecordId: record.onChainRecordId,
            patientWallet: record.patientWallet,
            status: record.status,
            txHash: record.txHash,
            chainId: record.chainId,
            createdAt: record.createdAt
        )
    }

    private func listItem(_ insight: FixtureInsight) -> AiInsightListItem {
        AiInsightListItem(
            id: insight.id,
            recordId: insight.recordId,
            recordTitle: insight.recordTitle,
            recordType: insight.recordType,
            summary: insight.summary,
            flaggedCount: insight.flaggedValues.count,
            model: insight.model,
            createdAt: insight.createdAt
        )
    }

    private func detail(_ insight: FixtureInsight) -> AiInsightDetail {
        AiInsightDetail(
            id: insight.id,
            recordId: insight.recordId,
            recordTitle: insight.recordTitle,
            recordType: insight.recordType,
            summary: insight.summary,
            flaggedCount: insight.flaggedValues.count,
            model: insight.model,
            createdAt: insight.createdAt,
            flaggedValues: insight.flaggedValues,
            questionsForDoctor: insight.questions,
            sourceExcerpt: insight.sourceExcerpt
        )
    }

    private func claimDTO(_ claim: FixtureClaim) -> EmergencyClaimDTO {
        EmergencyClaimDTO(
            id: claim.id,
            patientWallet: claim.patientWallet,
            providerWallet: claim.providerWallet,
            providerUserId: claim.providerUserId,
            durationSeconds: claim.durationSeconds,
            expiresAt: claim.expiresAt,
            txHash: claim.txHash,
            chainId: claim.chainId,
            createdAt: claim.createdAt
        )
    }

    private func criticalResponse(for userId: String) -> CriticalInfoResponse {
        let info = store.critical[userId]
        let token = store.tokens.values.first { $0.userId == userId }
        return CriticalInfoResponse(
            info: info.map {
                CriticalInfoRecord(
                    id: $0.id,
                    userId: $0.userId,
                    bloodGroup: $0.bloodGroup,
                    allergies: $0.allergies,
                    chronicConditions: $0.chronicConditions,
                    currentMedications: $0.currentMedications,
                    emergencyContact: $0.emergencyContact,
                    notes: $0.notes,
                    published: $0.published,
                    payloadHash: $0.payloadHash,
                    updatedAt: $0.updatedAt,
                    createdAt: $0.createdAt
                )
            },
            token: token.map {
                EmergencyTokenDTO(token: $0.token, active: $0.active, patientWallet: $0.patientWallet)
            },
            hashes: info.map {
                CriticalInfoHashes(
                    bloodGroupHash: FixtureDigest.fieldHash($0.bloodGroup),
                    allergiesHash: FixtureDigest.fieldHash($0.allergies),
                    chronicConditionsHash: FixtureDigest.fieldHash($0.chronicConditions),
                    medicationsHash: FixtureDigest.fieldHash($0.currentMedications),
                    payloadHash: $0.payloadHash ?? FixtureDigest.payloadHash(
                        bloodGroup: $0.bloodGroup,
                        allergies: $0.allergies,
                        chronicConditions: $0.chronicConditions,
                        currentMedications: $0.currentMedications
                    )
                )
            }
        )
    }

    private func doctorWorkspace(for doctor: FixtureUser) -> DoctorWorkspaceDTO {
        let wallet = doctor.walletAddress?.lowercased() ?? ""
        let grantEvents = store.audits
            .filter { $0.eventType == "grant" && (($0.provider?.lowercased() == wallet) || $0.actorWallet.lowercased() == wallet) }
            .sorted { $0.createdAt > $1.createdAt }
        let claims = store.claims
            .filter { $0.providerUserId == doctor.id || $0.providerWallet == wallet }
            .sorted { $0.createdAt > $1.createdAt }
        let viewEvents = store.audits
            .filter { $0.eventType == "view" && (($0.provider?.lowercased() == wallet) || $0.actorWallet.lowercased() == wallet) }
            .sorted { $0.createdAt > $1.createdAt }

        var grantMap: [String: [ProviderGrantDTO]] = [:]
        for grant in grantEvents {
            let pw = grant.patientWallet.lowercased()
            let rid = grant.recordId ?? "ALL_RECORDS"
            let vault = rid.uppercased() == "ALL_RECORDS"
            let slices = (
                store.grants(patientWallet: pw, requesterWallet: wallet),
                store.revokes(patientWallet: pw, requesterWallet: wallet)
            )
            let onChain = store.records.values.first {
                $0.patientWallet.lowercased() == pw
                    && ($0.id == rid || $0.onChainRecordId.lowercased() == rid.lowercased())
            }?.onChainRecordId ?? rid
            let active = FixtureAccess.checkOfflineGrant(
                requesterWallet: wallet,
                patientWallet: pw,
                recordId: vault ? "ALL_RECORDS" : rid,
                onChainRecordId: onChain,
                grants: slices.0,
                revokes: slices.1
            ).allowed
            var list = grantMap[pw] ?? []
            list.append(
                ProviderGrantDTO(
                    recordId: grant.recordId,
                    meta: grant.meta,
                    createdAt: grant.createdAt,
                    active: active,
                    scope: vault ? .vault : .record
                )
            )
            grantMap[pw] = list
        }
        for claim in claims {
            let pw = claim.patientWallet.lowercased()
            var list = grantMap[pw] ?? []
            list.append(
                ProviderGrantDTO(
                    recordId: nil,
                    meta: "Emergency access · \(Int((Double(claim.durationSeconds) / 60.0).rounded())) min window",
                    createdAt: claim.createdAt,
                    active: claim.expiresAt > now(),
                    scope: .emergency
                )
            )
            grantMap[pw] = list
        }

        var patients: [ProviderPatientDTO] = []
        for (pw, grants) in grantMap {
            guard let patient = store.user(wallet: pw), patient.role == .patient else { continue }
            let hasVault = grants.contains { $0.scope == .vault && $0.active }
            let emergency = claims.first { $0.patientWallet == pw && $0.expiresAt > now() }
            let emergencyAny = claims.first { $0.patientWallet == pw }
            let allRecords = store.records(forUser: patient.id)
            // Same engine as decryptKey — ER grants never add files.
            let visible = allRecords.filter { store.access(session: doctor, record: $0).allowed }
            let insights = store.insights.values
                .filter { $0.userId == patient.id }
                .filter { insight in
                    if hasVault { return true }
                    return visible.contains { $0.title == insight.recordTitle }
                }
                .sorted { $0.createdAt > $1.createdAt }
                .prefix(6)
                .map {
                    ProviderInsightDTO(
                        id: $0.id,
                        recordTitle: $0.recordTitle,
                        summary: $0.summary,
                        model: $0.model,
                        flaggedCount: $0.flaggedValues.count,
                        createdAt: $0.createdAt
                    )
                }
            let info = emergency.flatMap { _ in store.critical[patient.id] }
            patients.append(
                ProviderPatientDTO(
                    id: patient.id,
                    name: patient.name,
                    email: patient.email,
                    walletAddress: patient.walletAddress,
                    grants: grants,
                    records: visible.map {
                        ProviderRecordDTO(
                            id: $0.id,
                            title: $0.title,
                            type: $0.type.rawValue,
                            facility: $0.facility,
                            summary: $0.summary,
                            createdAt: $0.createdAt,
                            status: $0.status.rawValue
                        )
                    },
                    insights: Array(insights),
                    criticalInfo: info.map {
                        CriticalSubset(
                            bloodGroup: $0.bloodGroup,
                            allergies: $0.allergies,
                            chronicConditions: $0.chronicConditions,
                            currentMedications: $0.currentMedications,
                            emergencyContact: $0.emergencyContact,
                            notes: $0.notes
                        )
                    },
                    emergencyClaim: emergencyAny.map {
                        ProviderEmergencyClaim(
                            id: $0.id,
                            expiresAt: $0.expiresAt,
                            durationSeconds: $0.durationSeconds,
                            active: $0.expiresAt > now()
                        )
                    },
                    lastActivityAt: grants.first?.createdAt ?? visible.first?.createdAt
                )
            )
        }

        patients.sort { lhs, rhs in
            let ea = lhs.emergencyClaim?.active == true ? 1 : 0
            let eb = rhs.emergencyClaim?.active == true ? 1 : 0
            if ea != eb { return ea > eb }
            return (lhs.lastActivityAt ?? .distantPast) > (rhs.lastActivityAt ?? .distantPast)
        }

        let activity: [WorkspaceActivity] = (
            grantEvents.prefix(8).map {
                WorkspaceActivity(id: $0.id, title: $0.meta ?? "Access grant", type: "grant", meta: $0.patientWallet, createdAt: $0.createdAt)
            }
            + viewEvents.prefix(8).map {
                WorkspaceActivity(id: $0.id, title: $0.meta ?? "Record view", type: "view", meta: $0.recordId, createdAt: $0.createdAt)
            }
            + claims.prefix(4).map {
                WorkspaceActivity(id: $0.id, title: "Emergency access claim", type: "emergency", meta: $0.patientWallet, createdAt: $0.createdAt)
            }
        )
        .sorted { $0.createdAt > $1.createdAt }
        .prefix(12)
        .map { $0 }

        return DoctorWorkspaceDTO(
            doctor: DoctorInfo(
                id: doctor.id,
                name: doctor.name,
                email: doctor.email,
                walletAddress: doctor.walletAddress,
                specialty: doctor.email.contains("doctor2")
                    ? "Endocrinology"
                    : "Internal Medicine · Cardiology consult"
            ),
            patients: patients,
            stats: DoctorStats(
                sharedPatients: patients.count,
                activeGrants: patients.reduce(0) { $0 + $1.grants.filter(\.active).count },
                emergencyClaims: patients.filter { $0.emergencyClaim?.active == true }.count,
                recordsAccessible: patients.reduce(0) { $0 + $1.records.count },
                pendingReviews: min(3, patients.count)
            ),
            recentActivity: activity
        )
    }

    private func hospitalWorkspace(for admin: FixtureUser) -> HospitalWorkspaceDTO {
        let riverside = admin.email.contains("hospital2")
        let seed = riverside ? store.workspaces.riverside : store.workspaces.city
        let patients = store.users.values.filter { $0.role == .patient }
        let doctors = store.users.values.filter { $0.role == .doctor }
        let records = store.records.values
        let grants = store.audits.filter { $0.eventType == "grant" }
        let insights = store.insights.values
        let claims = store.claims.sorted { $0.createdAt > $1.createdAt }
        let audits = store.audits.sorted { $0.createdAt > $1.createdAt }

        let providers: [HospitalProvider] = doctors.map { doctor in
            let wallet = doctor.walletAddress?.lowercased() ?? ""
            let grantCount = store.audits.filter { $0.eventType == "grant" && $0.provider?.lowercased() == wallet }.count
            let viewCount = store.audits.filter {
                $0.eventType == "view" && (($0.provider?.lowercased() == wallet) || $0.actorWallet.lowercased() == wallet)
            }.count
            return HospitalProvider(
                id: doctor.id,
                name: doctor.name,
                email: doctor.email,
                specialty: doctor.email.contains("doctor2")
                    ? "Endocrinology"
                    : "Internal Medicine · Cardiology consult",
                status: grantCount > 0 ? "active" : "onboarded",
                walletAddress: doctor.walletAddress,
                activeGrants: grantCount,
                views: viewCount
            )
        }

        let recentPatients: [HospitalPatient] = patients
            .sorted { ($0.email) < ($1.email) }
            .prefix(8)
            .map { patient in
                let info = store.critical[patient.id]
                let published = info?.published ?? false
                return HospitalPatient(
                    id: patient.id,
                    name: patient.name,
                    email: patient.email,
                    bloodGroup: published ? (info?.bloodGroup ?? "—") : "—",
                    conditions: published ? (info?.chronicConditions ?? "—") : "—",
                    walletAddress: patient.walletAddress,
                    records: store.records(forUser: patient.id).count,
                    insights: store.insights.values.filter { $0.userId == patient.id }.count,
                    emergencyPublished: published,
                    createdAt: store.now.addingTimeInterval(-86_400)
                )
            }

        return HospitalWorkspaceDTO(
            facility: HospitalFacility(
                name: seed.name,
                code: seed.code,
                region: seed.region,
                network: seed.network,
                adminName: admin.name,
                adminEmail: admin.email,
                beds: seed.departments.reduce(0) { $0 + $1.beds }
            ),
            stats: HospitalStats(
                patients: patients.count,
                providers: doctors.count,
                records: records.count,
                activeGrants: grants.count,
                emergencyClaims: claims.filter { $0.expiresAt > now() }.count,
                aiInsights: insights.count,
                avgOccupancy: seed.departments.isEmpty
                    ? 0
                    : Int((seed.departments.map(\.occupancy).reduce(0, +) / Double(seed.departments.count) * 100).rounded())
            ),
            providers: providers,
            departments: seed.departments,
            policies: store.workspaces.policies,
            recentPatients: Array(recentPatients),
            emergencyClaims: claims.prefix(20).map { claim in
                HospitalEmergencyClaim(
                    id: claim.id,
                    patientWallet: claim.patientWallet,
                    providerName: store.user(wallet: claim.providerWallet)?.name ?? claim.providerWallet,
                    expiresAt: claim.expiresAt,
                    createdAt: claim.createdAt,
                    active: claim.expiresAt > now(),
                    durationSeconds: claim.durationSeconds
                )
            },
            recentAudit: audits.prefix(25).map {
                HospitalAuditRow(
                    id: $0.id,
                    eventType: $0.eventType,
                    patientWallet: $0.patientWallet,
                    actorWallet: $0.actorWallet,
                    meta: $0.meta,
                    createdAt: $0.createdAt
                )
            }
        )
    }

    private func cannedAnalysis(title: String, text: String) -> ReportAnalysis {
        var flagged: [FlaggedValue] = []
        if let match = text.range(of: #"(?:hba1c|a1c)[^\d]{0,20}(\d+(?:\.\d+)?)"#, options: [.regularExpression, .caseInsensitive]) {
            let slice = String(text[match])
            if let number = slice.split(whereSeparator: { !$0.isNumber && $0 != "." }).compactMap({ Double($0) }).last, number >= 5.7 {
                flagged.append(
                    FlaggedValue(
                        name: "HbA1c",
                        value: "\(number)%",
                        referenceRange: "Often < 5.7% without diabetes diagnosis",
                        severity: number >= 6.5 ? .high : .moderate,
                        explanation: "HbA1c reflects average blood sugar over roughly 2–3 months. Interpretation depends on your history and goals."
                    )
                )
            }
        }
        if flagged.isEmpty {
            flagged.append(
                FlaggedValue(
                    name: "General review",
                    value: "See summary",
                    referenceRange: "",
                    severity: .info,
                    explanation: "No strong automated flags were detected from the provided text. A clinician can still review nuances that software may miss."
                )
            )
        }
        return ReportAnalysis(
            summary: "This is a plain-language overview of “\(title)” (offline demo mode — set MISTRAL_API_KEY for live Mistral analysis).\n\nThe report appears to contain laboratory or clinical results. Values that may warrant a conversation with your care team are listed below when they could be identified from the text. This explanation is for education only and is not a diagnosis or care plan.",
            flaggedValues: flagged,
            questionsForDoctor: [
                "Which of these results, if any, are most important for my personal health goals?",
                "Do any of these values change my medications, diet, or follow-up schedule?",
                "When should I repeat this test, and what result would you consider an improvement?",
                "Are there symptoms I should watch for related to these findings?"
            ],
            model: "mock-local",
            analyzedAt: store.now
        )
    }

    private func isoDate(_ raw: String) -> Date? {
        DateCodec.date(from: raw) ?? DateCodec.date(from: raw + "Z")
    }
}
