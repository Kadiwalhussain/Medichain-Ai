import Foundation

/// Same contract as `NextAPIClient`. Throws until a Mongo base URL is provided.
struct MongoAPIClient: MediChainAPI, Sendable {
    func login(email: String, password: String) async throws -> AuthSession { try fail() }
    func register(_ body: RegisterRequest) async throws -> RegisterResponse { try fail() }
    func me() async throws -> AuthSession { try fail() }
    func linkWallet(address: String) async throws -> LinkWalletResponse { try fail() }

    func listRecords() async throws -> [MedicalRecordDTO] { try fail() }
    func getRecord(id: String) async throws -> RecordDetailResponse { try fail() }
    func createRecord(_ body: CreateRecordRequest) async throws -> MedicalRecordDTO { try fail() }
    func patchRecord(id: String, _ body: PatchRecordRequest) async throws -> PatchedRecordDTO { try fail() }
    func decryptKey(recordId: String) async throws -> DecryptKeyResponse { try fail() }
    func uploadEncryptedEnvelope(_ data: Data, fileName: String) async throws -> IPFSUploadResponse { try fail() }
    func fetchEncryptedBlob(cid: String) async throws -> Data { try fail() }

    func listPermissions() async throws -> PermissionsResponse { try fail() }
    func updatePermission(_ body: PermissionActionRequest) async throws -> PermissionActionResponse { try fail() }

    func getCriticalInfo() async throws -> CriticalInfoResponse { try fail() }
    func putCriticalInfo(_ body: CriticalInfoRequest) async throws -> CriticalInfoResponse { try fail() }
    func getEmergencyTeaser(token: String) async throws -> EmergencyTeaser { try fail() }
    func claimEmergency(_ body: EmergencyClaimRequest) async throws -> EmergencyClaimDTO { try fail() }
    func revealEmergency(token: String, providerWallet: String) async throws -> EmergencyReveal { try fail() }

    func listInsights() async throws -> [AiInsightListItem] { try fail() }
    func getInsight(id: String) async throws -> AiInsightDetail { try fail() }
    func analyzeReport(_ body: AnalyzeReportRequest) async throws -> AnalyzeReportResponse { try fail() }
    func streamChat(insightId: String, question: String) -> AsyncThrowingStream<ChatSSEEvent, Error> {
        failStream()
    }
    func clinicalBrief(patientId: String) async throws -> ClinicalBriefResponse { try fail() }
    func facilityOps() async throws -> FacilityOpsResponse { try fail() }

    func doctorWorkspace() async throws -> DoctorWorkspaceDTO { try fail() }
    func hospitalWorkspace() async throws -> HospitalWorkspaceDTO { try fail() }

    func audit(_ filter: AuditFilter) async throws -> [AuditEventDTO] { try fail() }

    private func fail<T>() throws -> T { throw APIError.notConfigured }

    private func failStream() -> AsyncThrowingStream<ChatSSEEvent, Error> {
        AsyncThrowingStream { $0.finish(throwing: APIError.notConfigured) }
    }
}

/// Fixture adapter lives in PR2c. Auth screens surface this error if the DEBUG switch is still on fixture.
struct UnimplementedAPIClient: MediChainAPI, Sendable {
    func login(email: String, password: String) async throws -> AuthSession { try fail() }
    func register(_ body: RegisterRequest) async throws -> RegisterResponse { try fail() }
    func me() async throws -> AuthSession { try fail() }
    func linkWallet(address: String) async throws -> LinkWalletResponse { try fail() }

    func listRecords() async throws -> [MedicalRecordDTO] { try fail() }
    func getRecord(id: String) async throws -> RecordDetailResponse { try fail() }
    func createRecord(_ body: CreateRecordRequest) async throws -> MedicalRecordDTO { try fail() }
    func patchRecord(id: String, _ body: PatchRecordRequest) async throws -> PatchedRecordDTO { try fail() }
    func decryptKey(recordId: String) async throws -> DecryptKeyResponse { try fail() }
    func uploadEncryptedEnvelope(_ data: Data, fileName: String) async throws -> IPFSUploadResponse { try fail() }
    func fetchEncryptedBlob(cid: String) async throws -> Data { try fail() }

    func listPermissions() async throws -> PermissionsResponse { try fail() }
    func updatePermission(_ body: PermissionActionRequest) async throws -> PermissionActionResponse { try fail() }

    func getCriticalInfo() async throws -> CriticalInfoResponse { try fail() }
    func putCriticalInfo(_ body: CriticalInfoRequest) async throws -> CriticalInfoResponse { try fail() }
    func getEmergencyTeaser(token: String) async throws -> EmergencyTeaser { try fail() }
    func claimEmergency(_ body: EmergencyClaimRequest) async throws -> EmergencyClaimDTO { try fail() }
    func revealEmergency(token: String, providerWallet: String) async throws -> EmergencyReveal { try fail() }

    func listInsights() async throws -> [AiInsightListItem] { try fail() }
    func getInsight(id: String) async throws -> AiInsightDetail { try fail() }
    func analyzeReport(_ body: AnalyzeReportRequest) async throws -> AnalyzeReportResponse { try fail() }
    func streamChat(insightId: String, question: String) -> AsyncThrowingStream<ChatSSEEvent, Error> {
        failStream()
    }
    func clinicalBrief(patientId: String) async throws -> ClinicalBriefResponse { try fail() }
    func facilityOps() async throws -> FacilityOpsResponse { try fail() }

    func doctorWorkspace() async throws -> DoctorWorkspaceDTO { try fail() }
    func hospitalWorkspace() async throws -> HospitalWorkspaceDTO { try fail() }

    func audit(_ filter: AuditFilter) async throws -> [AuditEventDTO] { try fail() }

    private func fail<T>() throws -> T { throw APIError.notImplemented }

    private func failStream() -> AsyncThrowingStream<ChatSSEEvent, Error> {
        AsyncThrowingStream { $0.finish(throwing: APIError.notImplemented) }
    }
}

enum APIClientFactory {
    static func make(
        backend: APIBackend,
        http: HTTPClient
    ) -> any MediChainAPI {
        switch backend {
        case .next:
            return NextAPIClient(http: http)
        case .mongo:
            return MongoAPIClient()
        case .fixture:
            return UnimplementedAPIClient()
        }
    }
}
