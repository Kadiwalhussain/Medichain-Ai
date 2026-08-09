import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";
import { z } from "zod";

import { logAuditEvent } from "@/lib/audit/log-event";
import { authOptions } from "@/lib/auth";
import { wrapAesKey } from "@/lib/crypto/key-wrap-server";
import { toIpfsCidHash, toOnChainRecordId } from "@/lib/contracts/ids";
import { prisma } from "@/lib/prisma";

export const dynamic = "force-dynamic";

const createSchema = z.object({
  title: z.string().min(1).max(200),
  type: z.enum(["prescription", "lab", "imaging", "discharge", "other"]),
  facility: z.string().max(200).optional(),
  provider: z.string().max(200).optional(),
  summary: z.string().max(2000).optional(),
  mimeType: z.string().min(1),
  fileName: z.string().min(1),
  fileSize: z.number().int().positive(),
  ipfsCid: z.string().min(10),
  /** Raw AES key base64 — wrapped server-side immediately; never stored plain. */
  aesKeyRawBase64: z.string().min(16),
  iv: z.string().min(8),
  patientWallet: z
    .string()
    .regex(/^0x[a-fA-F0-9]{40}$/),
});

export async function GET() {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const records = await prisma.medicalRecord.findMany({
      where: { userId: session.user.id },
      orderBy: { createdAt: "desc" },
      select: {
        id: true,
        title: true,
        type: true,
        facility: true,
        provider: true,
        summary: true,
        mimeType: true,
        fileName: true,
        fileSize: true,
        ipfsCid: true,
        ipfsCidHash: true,
        onChainRecordId: true,
        patientWallet: true,
        status: true,
        txHash: true,
        chainId: true,
        createdAt: true,
        // never return wrappedAesKey in list
      },
    });

    return NextResponse.json(
      { records },
      {
        headers: {
          // Short private cache — cuts repeat navigations while staying fresh
          "Cache-Control": "private, max-age=15, stale-while-revalidate=30",
        },
      }
    );
  } catch (error) {
    console.error("[records GET]", error);
    return NextResponse.json({ error: "Failed to list records" }, { status: 500 });
  }
}

export async function POST(request: Request) {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const body = await request.json();
    const parsed = createSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { error: "Validation failed", issues: parsed.error.flatten() },
        { status: 400 }
      );
    }

    const data = parsed.data;

    if (session.user.role !== "PATIENT") {
      return NextResponse.json(
        { error: "Only patient accounts can upload vault records" },
        { status: 403 }
      );
    }

    const sessionWallet = session.user.walletAddress?.toLowerCase();
    if (!sessionWallet) {
      return NextResponse.json(
        { error: "Link a wallet before uploading records" },
        { status: 400 }
      );
    }
    if (sessionWallet !== data.patientWallet.toLowerCase()) {
      return NextResponse.json(
        { error: "Wallet does not match linked account" },
        { status: 403 }
      );
    }

    // Create id first so on-chain recordId is stable
    const id = `rec_${Date.now().toString(36)}_${Math.random().toString(36).slice(2, 9)}`;
    const onChainRecordId = toOnChainRecordId(id, data.patientWallet);
    const ipfsCidHash = toIpfsCidHash(data.ipfsCid);

    // PROTOTYPE: wrap AES key with server KEK before any DB write
    const wrappedAesKey = wrapAesKey(data.aesKeyRawBase64);

    const record = await prisma.medicalRecord.create({
      data: {
        id,
        userId: session.user.id,
        title: data.title,
        type: data.type,
        facility: data.facility,
        provider: data.provider,
        summary: data.summary,
        mimeType: data.mimeType,
        fileName: data.fileName,
        fileSize: data.fileSize,
        ipfsCid: data.ipfsCid,
        ipfsCidHash,
        onChainRecordId,
        patientWallet: data.patientWallet.toLowerCase(),
        wrappedAesKey,
        iv: data.iv,
        status: "pending_chain",
      },
      select: {
        id: true,
        title: true,
        type: true,
        facility: true,
        mimeType: true,
        fileName: true,
        fileSize: true,
        ipfsCid: true,
        ipfsCidHash: true,
        onChainRecordId: true,
        patientWallet: true,
        status: true,
        createdAt: true,
      },
    });

    await logAuditEvent({
      userId: session.user.id,
      patientWallet: data.patientWallet,
      actorWallet: data.patientWallet,
      eventType: "upload",
      recordId: onChainRecordId,
      meta: `ipfs=${data.ipfsCid}`,
    });

    return NextResponse.json({ record }, { status: 201 });
  } catch (error) {
    console.error("[records POST]", error);
    return NextResponse.json(
      { error: "Failed to create record metadata" },
      { status: 500 }
    );
  }
}
