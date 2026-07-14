import type {
  ActivityItem,
  HealthReading,
  MedicalRecord,
  PatientSummary,
} from "@/types/patient";

export const mockPatientSummary: PatientSummary = {
  totalRecords: 12,
  activePermissions: 3,
  lastAiInsight: "Glucose trend improved over the last 30 days",
  emergencyCardActive: true,
};

export const mockHealthTrends: HealthReading[] = [
  { date: "2026-01-05", systolic: 128, diastolic: 82, glucose: 112 },
  { date: "2026-01-12", systolic: 126, diastolic: 80, glucose: 108 },
  { date: "2026-01-19", systolic: 132, diastolic: 84, glucose: 118 },
  { date: "2026-01-26", systolic: 124, diastolic: 78, glucose: 104 },
  { date: "2026-02-02", systolic: 122, diastolic: 76, glucose: 101 },
  { date: "2026-02-09", systolic: 130, diastolic: 81, glucose: 110 },
  { date: "2026-02-16", systolic: 121, diastolic: 75, glucose: 98 },
  { date: "2026-02-23", systolic: 119, diastolic: 74, glucose: 96 },
  { date: "2026-03-02", systolic: 125, diastolic: 79, glucose: 105 },
  { date: "2026-03-09", systolic: 118, diastolic: 73, glucose: 94 },
  { date: "2026-03-16", systolic: 120, diastolic: 74, glucose: 97 },
  { date: "2026-03-23", systolic: 117, diastolic: 72, glucose: 92 },
];

export const mockActivities: ActivityItem[] = [
  {
    id: "a1",
    title: "Dr. Sharma requested access",
    description: "Cardiology consult — scoped to imaging + labs for 7 days",
    type: "access",
    timestamp: new Date(Date.now() - 1000 * 60 * 35).toISOString(),
  },
  {
    id: "a2",
    title: "Lab report uploaded",
    description: "Comprehensive metabolic panel · City Diagnostics",
    type: "upload",
    timestamp: new Date(Date.now() - 1000 * 60 * 60 * 5).toISOString(),
  },
  {
    id: "a3",
    title: "Permission granted",
    description: "Dr. Patel · prescriptions only · expires in 30 days",
    type: "permission",
    timestamp: new Date(Date.now() - 1000 * 60 * 60 * 26).toISOString(),
  },
  {
    id: "a4",
    title: "AI summary ready",
    description: "Visit brief generated for upcoming PCP appointment",
    type: "ai",
    timestamp: new Date(Date.now() - 1000 * 60 * 60 * 48).toISOString(),
  },
  {
    id: "a5",
    title: "Emergency access verified",
    description: "ICE card status: active · contacts confirmed",
    type: "emergency",
    timestamp: new Date(Date.now() - 1000 * 60 * 60 * 72).toISOString(),
  },
  {
    id: "a6",
    title: "Discharge summary added",
    description: "Riverside General · observation stay Mar 2–3",
    type: "upload",
    timestamp: new Date(Date.now() - 1000 * 60 * 60 * 96).toISOString(),
  },
];

export const mockRecords: MedicalRecord[] = [
  {
    id: "r1",
    title: "Metformin 500mg — refill",
    type: "prescription",
    date: "2026-03-18",
    facility: "Harbor Family Clinic",
    provider: "Dr. Anika Patel",
    summary: "Take twice daily with meals. 90-day supply.",
    status: "ready",
  },
  {
    id: "r2",
    title: "Comprehensive metabolic panel",
    type: "lab",
    date: "2026-03-15",
    facility: "City Diagnostics",
    provider: "Lab Corp Network",
    summary: "Glucose, eGFR, electrolytes within target range.",
    status: "ready",
  },
  {
    id: "r3",
    title: "Chest X-ray (PA/LAT)",
    type: "imaging",
    date: "2026-03-10",
    facility: "Riverside Imaging Center",
    provider: "Dr. Luis Ortega",
    summary: "No acute cardiopulmonary process identified.",
    status: "ready",
  },
  {
    id: "r4",
    title: "Observation discharge summary",
    type: "discharge",
    date: "2026-03-03",
    facility: "Riverside General Hospital",
    provider: "Dr. Mei Chen",
    summary: "Discharged stable. Follow-up with PCP in 7 days.",
    status: "ready",
  },
  {
    id: "r5",
    title: "Lipid panel",
    type: "lab",
    date: "2026-02-20",
    facility: "City Diagnostics",
    summary: "LDL improved vs prior; continue lifestyle plan.",
    status: "ready",
  },
  {
    id: "r6",
    title: "Lisinopril 10mg",
    type: "prescription",
    date: "2026-02-12",
    facility: "Harbor Family Clinic",
    provider: "Dr. Anika Patel",
    summary: "Once daily. Monitor home BP weekly.",
    status: "ready",
  },
  {
    id: "r7",
    title: "Abdominal ultrasound",
    type: "imaging",
    date: "2026-01-28",
    facility: "Metro Radiology",
    provider: "Dr. Samir Khan",
    summary: "Unremarkable study.",
    status: "ready",
  },
  {
    id: "r8",
    title: "HbA1c",
    type: "lab",
    date: "2026-01-15",
    facility: "City Diagnostics",
    summary: "6.4% — improved from 6.9% three months prior.",
    status: "ready",
  },
];

export function formatRelativeTime(iso: string): string {
  const diff = Date.now() - new Date(iso).getTime();
  const mins = Math.floor(diff / 60000);
  if (mins < 1) return "just now";
  if (mins < 60) return `${mins}m ago`;
  const hours = Math.floor(mins / 60);
  if (hours < 24) return `${hours}h ago`;
  const days = Math.floor(hours / 24);
  if (days < 7) return `${days}d ago`;
  return new Date(iso).toLocaleDateString("en-US", {
    month: "short",
    day: "numeric",
  });
}

export function formatFileSize(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
}

export const RECORD_TYPE_LABELS: Record<
  import("@/types/patient").RecordType,
  string
> = {
  prescription: "Prescription",
  lab: "Lab report",
  imaging: "Imaging",
  discharge: "Discharge",
  other: "Other",
};
