import { prisma } from "@/lib/prisma";

export type AuditEventType =
  | "upload"
  | "grant"
  | "revoke"
  | "emergency"
  | "view"
  | "critical_update";

export async function logAuditEvent(input: {
  userId?: string | null;
  patientWallet: string;
  actorWallet: string;
  eventType: AuditEventType;
  provider?: string | null;
  recordId?: string | null;
  txHash?: string | null;
  chainId?: number | null;
  meta?: string | null;
}) {
  try {
    await prisma.auditEvent.create({
      data: {
        userId: input.userId || undefined,
        patientWallet: input.patientWallet.toLowerCase(),
        actorWallet: input.actorWallet.toLowerCase(),
        eventType: input.eventType,
        provider: input.provider?.toLowerCase() || undefined,
        recordId: input.recordId || undefined,
        txHash: input.txHash || undefined,
        chainId: input.chainId ?? undefined,
        meta: input.meta || undefined,
      },
    });
  } catch (err) {
    console.error("[audit]", err);
  }
}
