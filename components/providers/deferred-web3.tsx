"use client";

import * as React from "react";
import { usePathname } from "next/navigation";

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
 * Keeps landing / login / register snappy (no WalletConnect init tax).
 * Children always render — provider wraps once the chunk is ready.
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
      if (loadingRef.current || Provider) return;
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

    // Warm the chunk after first paint so dashboard opens faster later
    let idleId: number | undefined;
    let timeoutId: number | undefined;

    if (typeof window !== "undefined" && "requestIdleCallback" in window) {
      idleId = window.requestIdleCallback(load, { timeout: 2500 });
    } else {
      timeoutId = window.setTimeout(load, 1200);
    }

    return () => {
      if (idleId != null && "cancelIdleCallback" in window) {
        window.cancelIdleCallback(idleId);
      }
      if (timeoutId != null) window.clearTimeout(timeoutId);
    };
  }, [needsNow, Provider]);

  if (!Provider) {
    return <>{children}</>;
  }

  return <Provider>{children}</Provider>;
}
