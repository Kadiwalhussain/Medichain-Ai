import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";
import {
  createPublicClient,
  http,
  keccak256,
  stringToHex,
  zeroAddress,
  type Address,
  type Hex,
} from "viem";
import { polygonAmoy, sepolia } from "viem/chains";

import { authOptions } from "@/lib/auth";
import { getTargetChainId } from "@/lib/chain";
import { auditLogAbi } from "@/lib/contracts/abis";
import {
  explorerTxUrl,
  getContractAddresses,
} from "@/lib/contracts/addresses";

export const dynamic = "force-dynamic";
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

function actionLabel(action: Hex | string): string {
  const map: Record<string, string> = {
    [keccak256(stringToHex("GRANT_ACCESS"))]: "grant",
    [keccak256(stringToHex("REVOKE_ACCESS"))]: "revoke",
    [keccak256(stringToHex("UPLOAD_RECORD"))]: "upload",
    [keccak256(stringToHex("EMERGENCY_ACCESS"))]: "emergency",
    [keccak256(stringToHex("CRITICAL_INFO_UPDATE"))]: "critical_update",
    [keccak256(stringToHex("VIEW"))]: "view",
  };
  return map[action as string] || "unknown";
}

export async function GET(request: Request) {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const wallet = session.user.walletAddress?.toLowerCase();
    if (!wallet) {
      return NextResponse.json({ error: "No wallet linked" }, { status: 400 });
    }

    const { searchParams } = new URL(request.url);
    const eventType = searchParams.get("eventType") || "all";
    const provider = searchParams.get("provider")?.toLowerCase() || "";
    const from = searchParams.get("from");
    const to = searchParams.get("to");
    const q = searchParams.get("q")?.toLowerCase() || "";

    // Off-chain mirror
    const dbEvents = await prisma.auditEvent.findMany({
      where: {
        patientWallet: wallet,
        ...(eventType !== "all" ? { eventType } : {}),
        ...(provider ? { provider: { contains: provider } } : {}),
        ...(from || to
          ? {
              createdAt: {
                ...(from ? { gte: new Date(from) } : {}),
                ...(to ? { lte: new Date(to + "T23:59:59") } : {}),
              },
            }
          : {}),
      },
      orderBy: { createdAt: "desc" },
      take: 200,
    });

    type Unified = {
      id: string;
      source: "db" | "chain";
      eventType: string;
      actorWallet: string;
      provider: string | null;
      recordId: string | null;
      txHash: string | null;
      chainId: number | null;
      timestamp: string;
      explorerUrl: string | null;
      meta: string | null;
    };

    const events: Unified[] = dbEvents.map((e) => ({
      id: e.id,
      source: "db" as const,
      eventType: e.eventType,
      actorWallet: e.actorWallet,
      provider: e.provider,
      recordId: e.recordId,
      txHash: e.txHash,
      chainId: e.chainId,
      timestamp: e.createdAt.toISOString(),
      explorerUrl: e.txHash
        ? explorerTxUrl(e.txHash, e.chainId ?? undefined)
        : null,
      meta: e.meta,
    }));

    // On-chain entries when contract configured
    const { auditLog } = getContractAddresses();
    if (auditLog && auditLog !== zeroAddress) {
      try {
        const client = publicClient();
        const chainEntries = await client.readContract({
          address: auditLog,
          abi: auditLogAbi,
          functionName: "getEntriesForPatient",
          args: [wallet as Address, BigInt(100)],
        });

        for (const entry of chainEntries) {
          const type = actionLabel(entry.action as Hex);
          const ts = new Date(Number(entry.timestamp) * 1000).toISOString();
          events.push({
            id: `chain-${entry.id.toString()}`,
            source: "chain",
            eventType: type,
            actorWallet: entry.actor.toLowerCase(),
            provider: entry.actor.toLowerCase(),
            recordId: entry.recordId,
            txHash: null,
            chainId: getTargetChainId(),
            timestamp: ts,
            explorerUrl: null,
            meta: `dataHash=${entry.dataHash}`,
          });
        }
      } catch (err) {
        console.error("[audit chain]", err);
      }
    }

    // Client-side style filters for merged list
    let filtered = events;
    if (eventType !== "all") {
      filtered = filtered.filter((e) => e.eventType === eventType);
    }
    if (provider) {
      filtered = filtered.filter(
        (e) =>
          e.provider?.includes(provider) ||
          e.actorWallet.includes(provider)
      );
    }
    if (from) {
      const t = new Date(from).getTime();
      filtered = filtered.filter((e) => new Date(e.timestamp).getTime() >= t);
    }
    if (to) {
      const t = new Date(to + "T23:59:59").getTime();
      filtered = filtered.filter((e) => new Date(e.timestamp).getTime() <= t);
    }
    if (q) {
      filtered = filtered.filter(
        (e) =>
          e.actorWallet.includes(q) ||
          e.provider?.includes(q) ||
          e.recordId?.toLowerCase().includes(q) ||
          e.txHash?.toLowerCase().includes(q) ||
          e.eventType.includes(q) ||
          e.meta?.toLowerCase().includes(q)
      );
    }

    filtered.sort(
      (a, b) =>
        new Date(b.timestamp).getTime() - new Date(a.timestamp).getTime()
    );

    return NextResponse.json({ events: filtered.slice(0, 250) });
  } catch (error) {
    console.error("[audit GET]", error);
    return NextResponse.json({ error: "Failed to load audit log" }, { status: 500 });
  }
}
