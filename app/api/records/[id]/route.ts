import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";
import { getAddress, type Address, type Hex } from "viem";
import { z } from "zod";

import { checkOnChainAccess } from "@/lib/access/check-access";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";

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

    // Owner always can view metadata
    if (record.userId === session.user.id) {
      return NextResponse.json({ record, access: "owner" });
    }

    // Providers: must have linked wallet + on-chain access
    const wallet = session.user.walletAddress;
    if (!wallet) {
      return NextResponse.json(
        { error: "Access Denied", code: "ACCESS_DENIED" },
        { status: 403 }
      );
    }

    let requester: Address;
    let patient: Address;
    try {
      requester = getAddress(wallet);
      patient = getAddress(record.patientWallet);
    } catch {
      return NextResponse.json(
        { error: "Access Denied", code: "ACCESS_DENIED" },
        { status: 403 }
      );
    }

    const access = await checkOnChainAccess({
      requesterWallet: requester,
      patientWallet: patient,
      recordId: record.onChainRecordId as Hex,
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
