import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";
import { z } from "zod";

import { logAuditEvent } from "@/lib/audit/log-event";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";

export const dynamic = "force-dynamic";

const schema = z.object({
  token: z.string().min(8),
  providerWallet: z.string().regex(/^0x[a-fA-F0-9]{40}$/),
  durationSeconds: z.number().int().min(60).max(7 * 24 * 3600).default(3600),
  txHash: z.string().optional(),
  chainId: z.number().int().optional(),
});

/**
 * Record emergency claim after wallet tx (or offline when contracts unset).
 * Requires an authenticated provider session whose linked wallet matches
 * providerWallet — prevents anonymous token-only PHI unlock.
 */
export async function POST(request: Request) {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json(
        {
          error: "Unauthorized",
          message: "Sign in as a provider before claiming emergency access.",
        },
        { status: 401 }
      );
    }

    if (session.user.role === "PATIENT") {
      return NextResponse.json(
        {
          error: "Forbidden",
          message: "Patients cannot claim emergency access on others.",
        },
        { status: 403 }
      );
    }

    const body = await request.json();
    const parsed = schema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json({ error: "Invalid body" }, { status: 400 });
    }

    const data = parsed.data;
    const sessionWallet = session.user.walletAddress?.toLowerCase();
    if (!sessionWallet) {
      return NextResponse.json(
        {
          error: "Wallet required",
          message: "Link a provider wallet before claiming emergency access.",
        },
        { status: 400 }
      );
    }

    if (sessionWallet !== data.providerWallet.toLowerCase()) {
      return NextResponse.json(
        {
          error: "Wallet mismatch",
          message:
            "providerWallet must match the wallet linked to your account.",
        },
        { status: 403 }
      );
    }

    const tokenRow = await prisma.emergencyAccessToken.findUnique({
      where: { token: data.token },
      include: { user: { select: { id: true } } },
    });

    if (!tokenRow || !tokenRow.active) {
      return NextResponse.json({ error: "Invalid token" }, { status: 404 });
    }

    if (
      tokenRow.patientWallet.toLowerCase() === data.providerWallet.toLowerCase()
    ) {
      return NextResponse.json(
        { error: "Cannot claim emergency access on your own token" },
        { status: 400 }
      );
    }

    const info = await prisma.emergencyCriticalInfo.findUnique({
      where: { userId: tokenRow.userId },
    });
    if (!info?.published) {
      return NextResponse.json(
        { error: "Patient has not published critical info" },
        { status: 400 }
      );
    }

    const expiresAt = new Date(Date.now() + data.durationSeconds * 1000);

    const claim = await prisma.emergencyClaim.create({
      data: {
        patientWallet: tokenRow.patientWallet.toLowerCase(),
        providerWallet: data.providerWallet.toLowerCase(),
        providerUserId: session.user.id,
        durationSeconds: data.durationSeconds,
        expiresAt,
        txHash: data.txHash,
        chainId: data.chainId,
      },
    });

    await logAuditEvent({
      userId: tokenRow.userId,
      patientWallet: tokenRow.patientWallet,
      actorWallet: data.providerWallet,
      eventType: "emergency",
      provider: data.providerWallet,
      txHash: data.txHash,
      chainId: data.chainId,
      meta: `duration=${data.durationSeconds}`,
    });

    return NextResponse.json({ claim }, { status: 201 });
  } catch (error) {
    console.error("[emergency claim]", error);
    return NextResponse.json({ error: "Claim failed" }, { status: 500 });
  }
}
