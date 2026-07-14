/**
 * Middle-ellipsis truncation for wallets, txs, CIDs, hashes.
 * e.g. 0x71C765...9F3a / bafydev12...a9f3
 */
export function truncateMiddle(
  value: string,
  lead = 6,
  tail = 4
): string {
  if (!value) return "";
  if (value.length <= lead + tail + 3) return value;
  return `${value.slice(0, lead)}…${value.slice(-tail)}`;
}

export function formatWallet(address: string): string {
  if (!address) return "";
  if (address.startsWith("0x") || address.startsWith("0X")) {
    return truncateMiddle(address, 6, 4);
  }
  return truncateMiddle(address, 8, 6);
}

export function formatTxHash(hash: string): string {
  return truncateMiddle(hash, 8, 6);
}

export function formatCid(cid: string): string {
  return truncateMiddle(cid, 10, 6);
}
