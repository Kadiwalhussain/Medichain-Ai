/**
 * Server-side access check for medical records.
 *
 * Order of evaluation:
 * 1. Patient owner (session user owns the record)
 * 2. On-chain AccessControl.hasAccess when contracts are configured
 * 3. Offline / hybrid: Postgres audit grants + emergency claims
 *    (used when chain is unset or for demo seed data)
 */

import {
  createPublicClient,
  http,
  type Address,
  type Chain,
  type Hex,
  zeroAddress,
} from "viem";
import { polygonAmoy, sepolia } from "viem/chains";

import { getTargetChainId } from "@/lib/chain";
import { accessControlAbi } from "@/lib/contracts/abis";
import {
  getContractAddresses,
  isContractsConfigured,
} from "@/lib/contracts/addresses";
import { prisma } from "@/lib/prisma";

export type AccessReason =
  | "owner"
  | "granted"
  | "offline_grant"
  | "denied"
  | "no_wallet"
  | "no_contract";

export type AccessResult = {
  allowed: boolean;
  reason: AccessReason;
};

function publicClient() {
  const chainId = getTargetChainId();
  const chain: Chain = chainId === 11155111 ? sepolia : polygonAmoy;

  const rpc =
    process.env.AMOY_RPC_URL ||
    process.env.POLYGON_AMOY_RPC_URL ||
    process.env.SEPOLIA_RPC_URL ||
    chain.rpcUrls.default.http[0];

  return createPublicClient({
    chain,
    transport: http(rpc),
  });
}

function walletEq(a?: string | null, b?: string | null) {
  return Boolean(a && b && a.toLowerCase() === b.toLowerCase());
}

/**
 * Read AccessControl.hasAccess on-chain.
 * Does not consider offline grants.
 */
export async function checkOnChainAccess(params: {
  requesterWallet: Address | null | undefined;
  patientWallet: Address;
  recordId: Hex;
}): Promise<AccessResult> {
  const { requesterWallet, patientWallet, recordId } = params;

  if (!requesterWallet) {
    return { allowed: false, reason: "no_wallet" };
  }

  if (requesterWallet.toLowerCase() === patientWallet.toLowerCase()) {
    return { allowed: true, reason: "owner" };
  }

  const { accessControl } = getContractAddresses();
  if (!accessControl || accessControl === zeroAddress) {
    return { allowed: false, reason: "no_contract" };
  }

  try {
    const client = publicClient();
    const has = await client.readContract({
      address: accessControl,
      abi: accessControlAbi,
      functionName: "hasAccess",
      args: [requesterWallet, patientWallet, recordId],
    });
    return has
      ? { allowed: true, reason: "granted" }
      : { allowed: false, reason: "denied" };
  } catch (err) {
    console.error("[checkOnChainAccess]", err);
    return { allowed: false, reason: "denied" };
  }
}

/**
 * Offline / hybrid grant check from AuditEvent + EmergencyClaim.
 * Matches seed demos (recordId = off-chain id) and live uploads
 * (recordId = onChainRecordId hex).
 *
 * Emergency claims intentionally do NOT unlock full medical files —
 * only the critical-info subset via /api/emergency/*.
 */
export async function checkOfflineGrant(params: {
  requesterWallet: string;
  patientWallet: string;
  /** Off-chain Prisma MedicalRecord.id */
  recordId: string;
  /** On-chain bytes32 record id (0x…) */
  onChainRecordId: string;
}): Promise<AccessResult> {
  const requester = params.requesterWallet.toLowerCase();
  const patient = params.patientWallet.toLowerCase();

  if (!requester) {
    return { allowed: false, reason: "no_wallet" };
  }

  if (requester === patient) {
    return { allowed: true, reason: "owner" };
  }

  const [grants, revokes] = await Promise.all([
    prisma.auditEvent.findMany({
      where: {
        eventType: "grant",
        patientWallet: patient,
        OR: [{ provider: requester }, { actorWallet: requester }],
      },
      orderBy: { createdAt: "desc" },
    }),
    prisma.auditEvent.findMany({
      where: {
        eventType: "revoke",
        patientWallet: patient,
        provider: requester,
      },
      orderBy: { createdAt: "desc" },
    }),
  ]);

  if (grants.length === 0) {
    return { allowed: false, reason: "denied" };
  }

  const isRevoked = (grantRecordId: string | null) => {
    const rid = (grantRecordId || "ALL_RECORDS").toUpperCase();
    // Vault-wide revoke kills everything
    const vaultRevoke = revokes.find(
      (r) => (r.recordId || "").toUpperCase() === "ALL_RECORDS"
    );
    if (vaultRevoke) {
      const grantAt = grants.find(
        (g) => (g.recordId || "ALL_RECORDS").toUpperCase() === rid
      )?.createdAt;
      if (grantAt && vaultRevoke.createdAt >= grantAt) return true;
    }

    return revokes.some((r) => {
      const rr = (r.recordId || "").toUpperCase();
      if (rr !== rid) return false;
      const matchingGrant = grants.find(
        (g) => (g.recordId || "ALL_RECORDS").toUpperCase() === rid
      );
      if (!matchingGrant) return true;
      return r.createdAt >= matchingGrant.createdAt;
    });
  };

  for (const g of grants) {
    const rid = g.recordId || "ALL_RECORDS";
    if (isRevoked(rid)) continue;

    // Vault-wide
    if (rid === "ALL_RECORDS" || rid.toUpperCase() === "ALL_RECORDS") {
      return { allowed: true, reason: "offline_grant" };
    }

    // Seed / UI uses off-chain MedicalRecord.id
    if (rid === params.recordId) {
      return { allowed: true, reason: "offline_grant" };
    }

    // Live chain grants store keccak on-chain id
    if (
      rid.toLowerCase() === params.onChainRecordId.toLowerCase() ||
      rid === params.onChainRecordId
    ) {
      return { allowed: true, reason: "offline_grant" };
    }
  }

  return { allowed: false, reason: "denied" };
}

/**
 * Unified check used by GET /api/records/[id] and decrypt-key.
 */
export async function checkRecordAccess(params: {
  sessionUserId: string;
  sessionWallet?: string | null;
  record: {
    id: string;
    userId: string;
    patientWallet: string;
    onChainRecordId: string;
  };
}): Promise<AccessResult> {
  const { sessionUserId, sessionWallet, record } = params;

  // 1) Owner always allowed
  if (record.userId === sessionUserId) {
    return { allowed: true, reason: "owner" };
  }

  if (!sessionWallet) {
    return { allowed: false, reason: "no_wallet" };
  }

  // 2) On-chain when contracts configured
  if (isContractsConfigured()) {
    try {
      const onChain = await checkOnChainAccess({
        requesterWallet: sessionWallet as Address,
        patientWallet: record.patientWallet as Address,
        recordId: record.onChainRecordId as Hex,
      });
      if (onChain.allowed) return onChain;
      // Fall through to offline grants (hybrid: seed grants + partial chain)
    } catch (err) {
      console.error("[checkRecordAccess on-chain]", err);
    }
  }

  // 3) Offline / hybrid audit grants
  return checkOfflineGrant({
    requesterWallet: sessionWallet,
    patientWallet: record.patientWallet,
    recordId: record.id,
    onChainRecordId: record.onChainRecordId,
  });
}

export { walletEq };
