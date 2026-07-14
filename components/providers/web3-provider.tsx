"use client";

import * as React from "react";
import {
  RainbowKitProvider,
  darkTheme,
  lightTheme,
} from "@rainbow-me/rainbowkit";
import { WagmiProvider } from "wagmi";
import { useTheme } from "next-themes";

import { targetChain, wagmiConfig } from "@/lib/web3-config";

import "@rainbow-me/rainbowkit/styles.css";

function RainbowKitThemed({ children }: { children: React.ReactNode }) {
  const { resolvedTheme } = useTheme();
  const [mounted, setMounted] = React.useState(false);

  React.useEffect(() => {
    setMounted(true);
  }, []);

  // Avoid theme mismatch / SSR flash for RainbowKit
  if (!mounted) {
    return <>{children}</>;
  }

  const theme =
    resolvedTheme === "dark"
      ? darkTheme({
          accentColor: "#0B5FFF",
          accentColorForeground: "white",
          borderRadius: "large",
          fontStack: "system",
        })
      : lightTheme({
          accentColor: "#0B5FFF",
          accentColorForeground: "white",
          borderRadius: "large",
          fontStack: "system",
        });

  return (
    <RainbowKitProvider
      theme={theme}
      initialChain={targetChain}
      modalSize="compact"
      coolMode={false}
      showRecentTransactions={false}
    >
      {children}
    </RainbowKitProvider>
  );
}

/**
 * Wagmi + RainbowKit. Expects a parent QueryClientProvider
 * (see Providers) so we don't create a second React Query tree.
 */
export function Web3Provider({ children }: { children: React.ReactNode }) {
  return (
    <WagmiProvider config={wagmiConfig} reconnectOnMount={false}>
      <RainbowKitThemed>{children}</RainbowKitThemed>
    </WagmiProvider>
  );
}
