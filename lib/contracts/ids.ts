import { type Hex, keccak256, stringToHex, toHex } from "viem";

/** Deterministic on-chain recordId from off-chain cuid + patient wallet. */
export function toOnChainRecordId(offChainId: string, patientWallet: string): Hex {
  return keccak256(stringToHex(`${offChainId}:${patientWallet.toLowerCase()}`));
}

/** keccak256 of the IPFS CID string — stored on-chain as ipfsCidHash. */
export function toIpfsCidHash(cid: string): Hex {
  return keccak256(stringToHex(cid));
}

export function bytes32FromHex(hex: string): Hex {
  if (hex.startsWith("0x") && hex.length === 66) return hex as Hex;
  return toHex(hex as `0x${string}`);
}
