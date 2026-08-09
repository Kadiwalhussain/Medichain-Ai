import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";
import { getAddress, type Address } from "viem";

import { authOptions } from "@/lib/auth";
import {
  createPublicClient,
  http,
  zeroAddress,
} from "viem";
import { polygonAmoy, sepolia } from "viem/chains";

import { getTargetChainId } from "@/lib/chain";
import { accessControlAbi } from "@/lib/contracts/abis";
import { getContractAddresses } from "@/lib/contracts/addresses";
import { prisma } from "@/lib/prisma";

function publicClient() {
  const chainId = getTargetChainId();
  const chain = chainId === 11155111 ? sepolia : polygonAmoy;
  const rpc =
    process.env.AMOY_RPC_URL ||
    process.env.SEPOLIA_RPC_URL ||
    chain.rpcUrls.default.http[0];
  return createPublicClient({ chain, transport: http(rpc) });
}

/**
 * Public emergency metadata for QR landing (no critical content until access confirmed).
 */
export async function GET(
  _request: Request,
  context: { params: Promise<{ token: string }> | { token: string } }
) {
  const { token } = await Promise.resolve(context.params);
  const row = await prisma.emergencyAccessToken.findUnique({
    where: { token },
    include: {
      user: { select: { name: true, id: true } },
    },
  });

  if (!row || !row.active) {
    return NextResponse.json({ error: "Invalid or inactive token" }, { status: 404 });
  }

  const hasInfo = await prisma.emergencyCriticalInfo.findUnique({
    where: { userId: row.userId },
    select: { published: true },
  });

  // Public teaser only — never expose blood group or other PHI here
  return NextResponse.json({
    token: row.token,
    patientWallet: row.patientWallet,
    patientName: row.user.name?.split(" ")[0] || "Patient",
    criticalPublished: Boolean(hasInfo?.published),
  });
}

/**
 * After provider has emergency access on-chain (or offline claim), return critical info.
 */
export async function POST(
  request: Request,
  context: { params: Promise<{ token: string }> | { token: string } }
) {
  try {
    const { token } = await Promise.resolve(context.params);
    const body = await request.json().catch(() => ({}));
    const providerWallet = (body.providerWallet as string | undefined)?.toLowerCase();

    const row = await prisma.emergencyAccessToken.findUnique({
      where: { token },
    });
    if (!row || !row.active) {
      return NextResponse.json({ error: "Invalid token" }, { status: 404 });
    }

    const session = await getServerSession(authOptions);
    const wallet =
      providerWallet ||
      session?.user?.walletAddress?.toLowerCase() ||
      null;

    if (!wallet) {
      return NextResponse.json(
        { error: "Connect a provider wallet" },
        { status: 401 }
      );
    }

    // Offline claims must belong to the authenticated provider wallet
    if (
      session?.user?.walletAddress &&
      session.user.walletAddress.toLowerCase() !== wallet
    ) {
      return NextResponse.json(
        {
          error: "Wallet mismatch",
          message: "Use the wallet linked to your signed-in provider account.",
        },
        { status: 403 }
      );
    }

    let allowed = false;

    // Offline claims (only after authenticated claim API wrote them)
    const claim = await prisma.emergencyClaim.findFirst({
      where: {
        patientWallet: row.patientWallet.toLowerCase(),
        providerWallet: wallet,
        expiresAt: { gt: new Date() },
        ...(session?.user?.id
          ? {
              OR: [
                { providerUserId: session.user.id },
                { providerUserId: null },
              ],
            }
          : {}),
      },
      orderBy: { createdAt: "desc" },
    });
    if (claim) allowed = true;

    // On-chain check
    const { accessControl } = getContractAddresses();
    if (!allowed && accessControl && accessControl !== zeroAddress) {
      try {
        const client = publicClient();
        allowed = await client.readContract({
          address: accessControl,
          abi: accessControlAbi,
          functionName: "hasEmergencyAccess",
          args: [getAddress(wallet) as Address, getAddress(row.patientWallet) as Address],
        });
      } catch (e) {
        console.error("[emergency hasAccess]", e);
      }
    }

    // Patient owner can always preview their own emergency card
    if (
      session?.user?.walletAddress?.toLowerCase() ===
      row.patientWallet.toLowerCase()
    ) {
      allowed = true;
    }

    if (!allowed) {
      return NextResponse.json(
        {
          error: "Access Denied",
          code: "NO_EMERGENCY_ACCESS",
          message:
            "Sign emergencyAccess on-chain (or complete offline claim) first.",
        },
        { status: 403 }
      );
    }

    const info = await prisma.emergencyCriticalInfo.findUnique({
      where: { userId: row.userId },
    });

    if (!info || !info.published) {
      return NextResponse.json(
        { error: "Critical info not published" },
        { status: 404 }
      );
    }

    return NextResponse.json({
      patientWallet: row.patientWallet,
      critical: {
        bloodGroup: info.bloodGroup,
        allergies: info.allergies,
        chronicConditions: info.chronicConditions,
        currentMedications: info.currentMedications,
        emergencyContact: info.emergencyContact,
        notes: info.notes,
      },
      claim: claim
        ? {
            expiresAt: claim.expiresAt.toISOString(),
            txHash: claim.txHash,
            providerWallet: claim.providerWallet,
          }
        : null,
    });
  } catch (error) {
    console.error("[emergency token POST]", error);
    return NextResponse.json({ error: "Failed" }, { status: 500 });
  }
}
