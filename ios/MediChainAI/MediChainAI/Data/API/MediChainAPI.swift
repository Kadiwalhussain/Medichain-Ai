import Foundation

protocol MediChainAPI: Sendable {
    func login(email: String, password: String) async throws -> AuthSession
    func register(_ body: RegisterRequest) async throws -> RegisterResponse
    func me() async throws -> AuthSession
    func linkWallet(address: String) async throws -> LinkWalletResponse

    func listRecords() async throws -> [MedicalRecordDTO]
    func getRecord(id: String) async throws -> RecordDetailResponse
    func createRecord(_ body: CreateRecordRequest) async throws -> MedicalRecordDTO
    func patchRecord(id: String, _ body: PatchRecordRequest) async throws -> PatchedRecordDTO
    func decryptKey(recordId: String) async throws -> DecryptKeyResponse
    func uploadEncryptedEnvelope(_ data: Data, fileName: String) async throws -> IPFSUploadResponse
    func fetchEncryptedBlob(cid: String) async throws -> Data

    func listPermissions() async throws -> PermissionsResponse
    func updatePermission(_ body: PermissionActionRequest) async throws -> PermissionActionResponse

    func getCriticalInfo() async throws -> CriticalInfoResponse
    func putCriticalInfo(_ body: CriticalInfoRequest) async throws -> CriticalInfoResponse
    func getEmergencyTeaser(token: String) async throws -> EmergencyTeaser
    func claimEmergency(_ body: EmergencyClaimRequest) async throws -> EmergencyClaimDTO
    func revealEmergency(token: String, providerWallet: String) async throws -> EmergencyReveal

    func listInsights() async throws -> [AiInsightListItem]
    func getInsight(id: String) async throws -> AiInsightDetail
    func analyzeReport(_ body: AnalyzeReportRequest) async throws -> AnalyzeReportResponse
    func streamChat(insightId: String, question: String) -> AsyncThrowingStream<ChatSSEEvent, Error>
    func clinicalBrief(patientId: String) async throws -> ClinicalBriefResponse
    func facilityOps() async throws -> FacilityOpsResponse

    func doctorWorkspace() async throws -> DoctorWorkspaceDTO
    func hospitalWorkspace() async throws -> HospitalWorkspaceDTO

    func audit(_ filter: AuditFilter) async throws -> [AuditEventDTO]
}

enum ChatSSEEvent: Sendable, Equatable {
    case text(String)
    case done
    case error(String)
}
