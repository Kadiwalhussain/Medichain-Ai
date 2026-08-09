import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";
import { z } from "zod";

import { logAuditEvent } from "@/lib/audit/log-event";
import { authOptions } from "@/lib/auth";
import { isContractsConfigured } from "@/lib/contracts/addresses";
import { prisma } from "@/lib/prisma";

export const dynamic = "force-dynamic";

/**
 * List active grants for the logged-in patient (from AuditEvent mirror).
 * On-chain grants should also be written here after wallet confirm for hybrid mode.
 */
export async function GET() {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    if (session.user.role !== "PATIENT") {
      return NextResponse.json({ error: "Patients only" }, { status: 403 });
    }

    const wallet = session.user.walletAddress?.toLowerCase();
    if (!wallet) {
      return NextResponse.json(
        { error: "Link a wallet first", grants: [] },
        { status: 400 }
      );
    }

    const [grants, revokes, doctors, records] = await Promise.all([
      prisma.auditEvent.findMany({
        where: { eventType: "grant", patientWallet: wallet },
        orderBy: { createdAt: "desc" },
      }),
      prisma.auditEvent.findMany({
        where: { eventType: "revoke", patientWallet: wallet },
        orderBy: { createdAt: "desc" },
      }),
      prisma.user.findMany({
        where: { role: "DOCTOR" },
        select: {
          id: true,
          name: true,
          email: true,
          walletAddress: true,
        },
      }),
      prisma.medicalRecord.findMany({
        where: { userId: session.user.id },
        select: { id: true, title: true, type: true, onChainRecordId: true },
        orderBy: { createdAt: "desc" },
      }),
    ]);

    const doctorByWallet = new Map(
      doctors
        .filter((d) => d.walletAddress)
        .map((d) => [d.walletAddress!.toLowerCase(), d])
    );

    const isRevoked = (
      provider: string,
      recordId: string | null,
      grantAt: Date
    ) => {
      const rid = (recordId || "ALL_RECORDS").toUpperCase();
      return revokes.some((r) => {
        if ((r.provider || "").toLowerCase() !== provider) return false;
        if (r.createdAt < grantAt) return false;
        const rr = (r.recordId || "ALL_RECORDS").toUpperCase();
        return rr === rid || rr === "ALL_RECORDS";
      });
    };

    const list = grants.map((g) => {
      const provider = (g.provider || g.actorWallet || "").toLowerCase();
      const active = !isRevoked(provider, g.recordId, g.createdAt);
      const doc = doctorByWallet.get(provider);
      const rec = records.find(
        (r) =>
          r.id === g.recordId ||
          r.onChainRecordId === g.recordId ||
          r.onChainRecordId?.toLowerCase() === g.recordId?.toLowerCase()
      );
      return {
        id: g.id,
        providerWallet: provider,
        providerName: doc?.name || null,
        providerEmail: doc?.email || null,
        recordId: g.recordId,
        recordTitle:
          g.recordId === "ALL_RECORDS"
            ? "All records (vault-wide)"
            : rec?.title || g.recordId,
        scope: g.recordId === "ALL_RECORDS" ? "vault" : "record",
        active,
        meta: g.meta,
        txHash: g.txHash,
        createdAt: g.createdAt.toISOString(),
      };
    });

    return NextResponse.json({
      grants: list,
      doctors,
      records,
      contractsConfigured: isContractsConfigured(),
    });
  } catch (error) {
    console.error("[permissions GET]", error);
    return NextResponse.json(
      { error: "Failed to load permissions" },
      { status: 500 }
    );
  }
}

const grantSchema = z.object({
  action: z.enum(["grant", "revoke"]),
  providerWallet: z.string().regex(/^0x[a-fA-F0-9]{40}$/),
  /** Off-chain record id, or "ALL_RECORDS" for vault-wide */
  recordId: z.string().min(1).default("ALL_RECORDS"),
  meta: z.string().max(500).optional(),
  txHash: z.string().optional(),
  chainId: z.number().int().optional(),
});

/**
 * Record a grant or revoke in the audit mirror (hybrid / offline mode).
 * When contracts are configured, the client should also call AccessControl on-chain
 * and pass txHash here for explorer links.
 */
export async function POST(request: Request) {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    if (session.user.role !== "PATIENT") {
      return NextResponse.json({ error: "Patients only" }, { status: 403 });
    }

    const patientWallet = session.user.walletAddress;
    if (!patientWallet) {
      return NextResponse.json(
        { error: "Link a wallet before managing permissions" },
        { status: 400 }
      );
    }

    const body = await request.json();
    const parsed = grantSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { error: "Validation failed", issues: parsed.error.flatten() },
        { status: 400 }
      );
    }

    const data = parsed.data;
    const provider = data.providerWallet.toLowerCase();

    if (provider === patientWallet.toLowerCase()) {
      return NextResponse.json(
        { error: "Cannot grant access to your own wallet" },
        { status: 400 }
      );
    }

    // Validate scoped record belongs to patient
    if (data.recordId !== "ALL_RECORDS") {
      const rec = await prisma.medicalRecord.findFirst({
        where: {
          userId: session.user.id,
          OR: [
            { id: data.recordId },
            { onChainRecordId: data.recordId },
          ],
        },
        select: { id: true, title: true },
      });
      if (!rec) {
        return NextResponse.json(
          { error: "Record not found in your vault" },
          { status: 404 }
        );
      }
    }

    const eventType = data.action === "grant" ? "grant" : "revoke";
    const defaultMeta =
      data.action === "grant"
        ? data.recordId === "ALL_RECORDS"
          ? `Granted vault-wide access to ${provider.slice(0, 10)}…`
          : `Granted access to record ${data.recordId}`
        : data.recordId === "ALL_RECORDS"
          ? `Revoked vault-wide access from ${provider.slice(0, 10)}…`
          : `Revoked access to record ${data.recordId}`;

    await logAuditEvent({
      userId: session.user.id,
      patientWallet,
      actorWallet: patientWallet,
      eventType,
      provider,
      recordId: data.recordId,
      txHash: data.txHash,
      chainId: data.chainId,
      meta: data.meta || defaultMeta,
    });

    return NextResponse.json(
      {
        ok: true,
        action: data.action,
        providerWallet: provider,
        recordId: data.recordId,
        hybrid: !isContractsConfigured(),
        message: isContractsConfigured()
          ? "Permission logged. Confirm the matching on-chain AccessControl tx if you have not already."
          : "Permission saved offline (audit mirror). Deploy contracts for on-chain enforcement.",
      },
      { status: 201 }
    );
  } catch (error) {
    console.error("[permissions POST]", error);
    return NextResponse.json(
      { error: "Failed to update permission" },
      { status: 500 }
    );
  }
}
