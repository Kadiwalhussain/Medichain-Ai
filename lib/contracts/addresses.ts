import { type Address, zeroAddress } from "viem";

import { getTargetChainId } from "@/lib/chain";

/**
 * Contract addresses per chain.
 * Set via env after `npx hardhat run scripts/deploy.ts --network polygonAmoy`.
 */
const byChain: Record<
  number,
  {
    auditLog: Address;
    accessControl: Address;
    patientRecords: Address;
  }
> = {
  // Polygon Amoy
  80002: {
    auditLog: (process.env.NEXT_PUBLIC_AUDIT_LOG_ADDRESS ||
      zeroAddress) as Address,
    accessControl: (process.env.NEXT_PUBLIC_ACCESS_CONTROL_ADDRESS ||
      zeroAddress) as Address,
    patientRecords: (process.env.NEXT_PUBLIC_PATIENT_RECORDS_ADDRESS ||
      zeroAddress) as Address,
  },
  // Sepolia
  11155111: {
    auditLog: (process.env.NEXT_PUBLIC_AUDIT_LOG_ADDRESS ||
      zeroAddress) as Address,
    accessControl: (process.env.NEXT_PUBLIC_ACCESS_CONTROL_ADDRESS ||
      zeroAddress) as Address,
    patientRecords: (process.env.NEXT_PUBLIC_PATIENT_RECORDS_ADDRESS ||
      zeroAddress) as Address,
  },
  // Hardhat local
  31337: {
    auditLog: (process.env.NEXT_PUBLIC_AUDIT_LOG_ADDRESS ||
      zeroAddress) as Address,
    accessControl: (process.env.NEXT_PUBLIC_ACCESS_CONTROL_ADDRESS ||
      zeroAddress) as Address,
    patientRecords: (process.env.NEXT_PUBLIC_PATIENT_RECORDS_ADDRESS ||
      zeroAddress) as Address,
  },
};

export function getContractAddresses(chainId?: number) {
  const id = chainId ?? getTargetChainId();
  return (
    byChain[id] ?? {
      auditLog: zeroAddress,
      accessControl: zeroAddress,
      patientRecords: zeroAddress,
    }
  );
}

export function isContractsConfigured(chainId?: number): boolean {
  const a = getContractAddresses(chainId);
  const looksLikeAddress = (addr: Address) =>
    typeof addr === "string" &&
    addr.length === 42 &&
    addr.startsWith("0x") &&
    addr !== zeroAddress;

  return (
    looksLikeAddress(a.patientRecords) &&
    looksLikeAddress(a.accessControl) &&
    looksLikeAddress(a.auditLog)
  );
}

export function explorerTxUrl(txHash: string, chainId?: number): string {
  const id = chainId ?? getTargetChainId();
  if (id === 80002) return `https://amoy.polygonscan.com/tx/${txHash}`;
  if (id === 11155111) return `https://sepolia.etherscan.io/tx/${txHash}`;
  return `#${txHash}`;
}
