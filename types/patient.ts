export type RecordType =
  | "prescription"
  | "lab"
  | "imaging"
  | "discharge"
  | "other";

export type RecordStatus =
  | "ready"
  | "pending"
  | "processing"
  | "pending_chain"
  | "confirmed"
  | "failed";

export interface MedicalRecord {
  id: string;
  title: string;
  type: RecordType;
  date: string; // ISO date
  facility: string;
  provider?: string;
  summary?: string;
  status: RecordStatus;
  fileName?: string;
  fileSize?: number;
  mimeType?: string;
  /** IPFS CID of encrypted envelope */
  ipfsCid?: string;
  ipfsCidHash?: string;
  onChainRecordId?: string;
  patientWallet?: string;
  txHash?: string | null;
  chainId?: number | null;
  gatewayUrl?: string;
}

export interface ActivityItem {
  id: string;
  title: string;
  description: string;
  type: "access" | "upload" | "permission" | "ai" | "emergency" | "system";
  timestamp: string; // ISO
}

export interface HealthReading {
  date: string;
  systolic: number;
  diastolic: number;
  glucose: number;
}

export interface PatientSummary {
  totalRecords: number;
  activePermissions: number;
  lastAiInsight: string;
  emergencyCardActive: boolean;
}

export type UploadStep =
  | "idle"
  | "encrypting"
  | "uploading"
  | "saving"
  | "confirming"
  | "done"
  | "error";
