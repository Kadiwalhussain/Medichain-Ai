/**
 * Server-safe chain selection (no RainbowKit / browser-only deps).
 */

export type ChainName = "polygonAmoy" | "sepolia";

export function getTargetChainName(): ChainName {
  const env = process.env.NEXT_PUBLIC_CHAIN ?? "polygonAmoy";
  return env === "sepolia" ? "sepolia" : "polygonAmoy";
}

export function getTargetChainId(): number {
  return getTargetChainName() === "sepolia" ? 11155111 : 80002;
}
