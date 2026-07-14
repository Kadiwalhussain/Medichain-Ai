/**
 * Server-side access check: patient owner OR AccessControl.hasAccess on-chain.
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
import { getContractAddresses } from "@/lib/contracts/addresses";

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

export async function checkOnChainAccess(params: {
  requesterWallet: Address | null | undefined;
  patientWallet: Address;
  recordId: Hex;
}): Promise<{ allowed: boolean; reason: "owner" | "granted" | "denied" | "no_wallet" | "no_contract" }> {
  const { requesterWallet, patientWallet, recordId } = params;

  if (!requesterWallet) {
    return { allowed: false, reason: "no_wallet" };
  }

  if (requesterWallet.toLowerCase() === patientWallet.toLowerCase()) {
    return { allowed: true, reason: "owner" };
  }

  const { accessControl } = getContractAddresses();
  if (!accessControl || accessControl === zeroAddress) {
    // Without contracts, only the patient owner is allowed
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
