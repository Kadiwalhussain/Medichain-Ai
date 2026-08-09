import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";
import { z } from "zod";

import { checkRecordAccess } from "@/lib/access/check-access";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";

export const dynamic = "force-dynamic";

const patchSchema = z.object({
  status: z.enum(["pending_chain", "confirmed", "failed"]).optional(),
  txHash: z.string().optional(),
  chainId: z.number().int().optional(),
});

export async function GET(
  _request: Request,
  context: { params: Promise<{ id: string }> | { id: string } }
) {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const { id } = await Promise.resolve(context.params);
    const record = await prisma.medicalRecord.findUnique({
      where: { id },
      select: {
        id: true,
        userId: true,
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
      },
    });

    if (!record) {
      return NextResponse.json({ error: "Not found" }, { status: 404 });
    }

    const access = await checkRecordAccess({
      sessionUserId: session.user.id,
      sessionWallet: session.user.walletAddress,
      record: {
        id: record.id,
        userId: record.userId,
        patientWallet: record.patientWallet,
        onChainRecordId: record.onChainRecordId,
      },
    });

    if (!access.allowed) {
      return NextResponse.json(
        {
          error: "Access Denied",
          code: "ACCESS_DENIED",
          reason: access.reason,
        },
        { status: 403 }
      );
    }

    return NextResponse.json({ record, access: access.reason });
  } catch (error) {
    console.error("[records id GET]", error);
    return NextResponse.json({ error: "Failed" }, { status: 500 });
  }
}

export async function PATCH(
  request: Request,
  context: { params: Promise<{ id: string }> | { id: string } }
) {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const { id } = await Promise.resolve(context.params);
    const existing = await prisma.medicalRecord.findUnique({
      where: { id },
      select: { userId: true },
    });
    if (!existing || existing.userId !== session.user.id) {
      return NextResponse.json({ error: "Not found" }, { status: 404 });
    }

    const body = await request.json();
    const parsed = patchSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json({ error: "Invalid body" }, { status: 400 });
    }

    const record = await prisma.medicalRecord.update({
      where: { id },
      data: parsed.data,
      select: {
        id: true,
        status: true,
        txHash: true,
        chainId: true,
        ipfsCid: true,
        onChainRecordId: true,
        ipfsCidHash: true,
      },
    });

    return NextResponse.json({ record });
  } catch (error) {
    console.error("[records id PATCH]", error);
    return NextResponse.json({ error: "Failed to update" }, { status: 500 });
  }
}
