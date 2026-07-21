"use client";

import * as React from "react";
import { usePathname } from "next/navigation";
import { Loader2 } from "lucide-react";

type ProviderComponent = React.ComponentType<{
  children: React.ReactNode;
}>;

function pathNeedsWeb3(pathname: string | null) {
  if (!pathname) return false;
  return (
    pathname.startsWith("/dashboard") ||
    pathname.startsWith("/onboarding") ||
    pathname.startsWith("/emergency")
  );
}

/**
 * Load RainbowKit/wagmi only when the route needs wallets, or after idle.
 * For wallet routes, children wait until WagmiProvider is mounted so
 * hooks like useAccount never throw WagmiProviderNotFoundError.
 */
export function DeferredWeb3({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const needsNow = pathNeedsWeb3(pathname);
  const [Provider, setProvider] = React.useState<ProviderComponent | null>(
    null
  );
  const loadingRef = React.useRef(false);

  React.useEffect(() => {
    if (Provider || loadingRef.current) return;

    const load = () => {
      if (loadingRef.current) return;
      loadingRef.current = true;
      import("@/components/providers/web3-provider")
        .then((m) => {
          setProvider(() => m.Web3Provider);
        })
        .catch((err) => {
          console.error("[DeferredWeb3]", err);
          loadingRef.current = false;
        });
    };

    if (needsNow) {
      load();
      return;
    }

    let idleId: number | undefined;
    let timeoutId: ReturnType<typeof setTimeout> | undefined;

    const w = window as Window &
      typeof globalThis & {
        requestIdleCallback?: (cb: () => void, opts?: { timeout: number }) => number;
        cancelIdleCallback?: (id: number) => void;
      };

    if (typeof w.requestIdleCallback === "function") {
      idleId = w.requestIdleCallback(load, { timeout: 2500 });
    } else {
      timeoutId = setTimeout(load, 1200);
    }

    return () => {
      if (idleId != null && typeof w.cancelIdleCallback === "function") {
        w.cancelIdleCallback(idleId);
      }
      if (timeoutId != null) clearTimeout(timeoutId);
    };
  }, [needsNow, Provider]);

  // Marketing / auth pages: render immediately without wagmi
  if (!needsNow && !Provider) {
    return <>{children}</>;
  }

  // Wallet routes: wait for Wagmi so useAccount / ConnectButton never crash
  if (needsNow && !Provider) {
    return (
      <div className="flex min-h-[40vh] flex-col items-center justify-center gap-3 text-sm text-muted-foreground">
        <Loader2 className="h-6 w-6 animate-spin text-primary" />
        <p>Loading secure wallet layer…</p>
      </div>
    );
  }

  if (!Provider) {
    return <>{children}</>;
  }

  return <Provider>{children}</Provider>;
}
