import Foundation

final class NextAPIClient: MediChainAPI, Sendable {
    private let http: HTTPClient

    init(http: HTTPClient) {
        self.http = http
    }

    func login(email: String, password: String) async throws -> AuthSession {
        try await http.send(
            "POST",
            "/api/auth/mobile/login",
            body: LoginRequest(email: email, password: password),
            clearsSessionOnUnauthorized: false
        )
    }

    func register(_ body: RegisterRequest) async throws -> RegisterResponse {
        try await http.send(
            "POST",
            "/api/auth/register",
            body: body,
            clearsSessionOnUnauthorized: false
        )
    }

    func me() async throws -> AuthSession {
        try await http.get("/api/auth/mobile/me")
    }

    func linkWallet(address: String) async throws -> LinkWalletResponse {
        try await http.send(
            "POST",
            "/api/user/link-wallet",
            body: LinkWalletRequest(walletAddress: address)
        )
    }

    func listRecords() async throws -> [MedicalRecordDTO] {
        let envelope: EnvelopeDecoding.Records = try await http.get("/api/records")
        return envelope.records
    }

    func getRecord(id: String) async throws -> RecordDetailResponse {
        try await http.get("/api/records/\(Self.encode(id))")
    }

    func createRecord(_ body: CreateRecordRequest) async throws -> MedicalRecordDTO {
        let envelope: EnvelopeDecoding.Record = try await http.send("POST", "/api/records", body: body)
        return envelope.record
    }

    func patchRecord(id: String, _ body: PatchRecordRequest) async throws -> PatchedRecordDTO {
        let envelope: EnvelopeDecoding.PatchedRecord = try await http.send(
            "PATCH",
            "/api/records/\(Self.encode(id))",
            body: body
        )
        return envelope.record
    }

    func decryptKey(recordId: String) async throws -> DecryptKeyResponse {
        try await http.send("POST", "/api/records/\(Self.encode(recordId))/decrypt-key")
    }

    func uploadEncryptedEnvelope(_ data: Data, fileName: String) async throws -> IPFSUploadResponse {
        try await http.upload(path: "/api/ipfs/upload", file: data, fileName: fileName)
    }

    func fetchEncryptedBlob(cid: String) async throws -> Data {
        try await http.raw(method: "GET", path: "/api/ipfs/\(Self.encode(cid))")
    }

    func listPermissions() async throws -> PermissionsResponse {
        try await http.get("/api/permissions")
    }

    func updatePermission(_ body: PermissionActionRequest) async throws -> PermissionActionResponse {
        try await http.send("POST", "/api/permissions", body: body)
    }

    func getCriticalInfo() async throws -> CriticalInfoResponse {
        try await http.get("/api/emergency/critical-info")
    }

    func putCriticalInfo(_ body: CriticalInfoRequest) async throws -> CriticalInfoResponse {
        try await http.send("PUT", "/api/emergency/critical-info", body: body)
    }

    func getEmergencyTeaser(token: String) async throws -> EmergencyTeaser {
        try await http.get(
            "/api/emergency/token/\(Self.encode(token))",
            clearsSessionOnUnauthorized: false
        )
    }

    func claimEmergency(_ body: EmergencyClaimRequest) async throws -> EmergencyClaimDTO {
        let envelope: EnvelopeDecoding.Claim = try await http.send(
            "POST",
            "/api/emergency/claim",
            body: body
        )
        return envelope.claim
    }

    func revealEmergency(token: String, providerWallet: String) async throws -> EmergencyReveal {
        try await http.send(
            "POST",
            "/api/emergency/token/\(Self.encode(token))",
            body: RevealEmergencyRequest(providerWallet: providerWallet)
        )
    }

    func listInsights() async throws -> [AiInsightListItem] {
        let envelope: EnvelopeDecoding.Insights = try await http.get("/api/ai/insights")
        return envelope.insights
    }

    func getInsight(id: String) async throws -> AiInsightDetail {
        let envelope: EnvelopeDecoding.Insight = try await http.get("/api/ai/insights/\(Self.encode(id))")
        return envelope.insight
    }

    func analyzeReport(_ body: AnalyzeReportRequest) async throws -> AnalyzeReportResponse {
        try await http.send("POST", "/api/ai/analyze-report", body: body, timeout: APITimeout.ai)
    }

    func streamChat(insightId: String, question: String) -> AsyncThrowingStream<ChatSSEEvent, Error> {
        http.stream(
            path: "/api/ai/chat",
            body: ChatRequest(insightId: insightId, question: question),
            timeout: APITimeout.ai
        )
    }

    func clinicalBrief(patientId: String) async throws -> ClinicalBriefResponse {
        try await http.send(
            "POST",
            "/api/ai/clinical-brief",
            body: ClinicalBriefRequest(patientId: patientId),
            timeout: APITimeout.ai
        )
    }

    func facilityOps() async throws -> FacilityOpsResponse {
        try await http.send(
            "POST",
            "/api/ai/facility-ops",
            body: EmptyBody(),
            timeout: APITimeout.ai
        )
    }

    func doctorWorkspace() async throws -> DoctorWorkspaceDTO {
        try await http.get("/api/provider/workspace")
    }

    func hospitalWorkspace() async throws -> HospitalWorkspaceDTO {
        try await http.get("/api/hospital/workspace")
    }

    func audit(_ filter: AuditFilter) async throws -> [AuditEventDTO] {
        let envelope: EnvelopeDecoding.Events = try await http.get(
            "/api/audit",
            query: [
                "eventType": filter.eventType,
                "provider": filter.provider,
                "from": filter.from,
                "to": filter.to,
                "q": filter.q
            ]
        )
        return envelope.events
    }

    private static func encode(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? value
    }
}

private struct EmptyBody: Encodable {}
