"use client";

import * as React from "react";
import { useRouter } from "next/navigation";
import { ConnectButton } from "@rainbow-me/rainbowkit";
import { motion } from "framer-motion";
import { useSession } from "next-auth/react";
import { CheckCircle2, Link2, Loader2, Wallet } from "lucide-react";
import { useAccount, useDisconnect } from "wagmi";

import { AddressMono } from "@/components/shared/address-mono";
import { Button } from "@/components/ui/button";
import { roleLabel } from "@/lib/roles";
import { dashboardPathForRole } from "@/lib/routing";
import type { Role } from "@prisma/client";
import { cn } from "@/lib/utils";

export function WalletLinkFlow() {
  const router = useRouter();
  const { data: session, update, status } = useSession();
  const { address, isConnected } = useAccount();
  const { disconnect } = useDisconnect();

  const [linking, setLinking] = React.useState(false);
  const [error, setError] = React.useState<string | null>(null);
  const [linked, setLinked] = React.useState(false);

  // If already has wallet in session, go to dashboard
  React.useEffect(() => {
    if (status === "authenticated" && session?.user?.walletAddress) {
      router.replace(dashboardPathForRole(session.user.role as Role));
    }
  }, [status, session, router]);

  async function linkWallet() {
    if (!address || !session?.user) return;
    setLinking(true);
    setError(null);

    try {
      const res = await fetch("/api/user/link-wallet", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ walletAddress: address }),
      });
      const data = await res.json();

      if (!res.ok) {
        setError(data.error || "Failed to link wallet");
        setLinking(false);
        return;
      }

      await update({ walletAddress: data.user.walletAddress });
      setLinked(true);

      setTimeout(() => {
        router.push(dashboardPathForRole(session.user.role as Role));
        router.refresh();
      }, 900);
    } catch {
      setError("Something went wrong while linking your wallet.");
      setLinking(false);
    }
  }

  if (status === "loading") {
    return (
      <div className="flex items-center justify-center py-12">
        <Loader2 className="h-6 w-6 animate-spin text-primary" />
      </div>
    );
  }

  const role = session?.user?.role as Role | undefined;

  return (
    <div className="space-y-6">
      {/* Progress pills */}
      <div className="flex flex-wrap items-center justify-center gap-2 text-xs">
        {[
          { label: "Account", done: true },
          { label: "Role", done: true },
          { label: "Wallet", done: linked || !!session?.user?.walletAddress },
          { label: "Dashboard", done: false },
        ].map((item, i) => (
          <React.Fragment key={item.label}>
            {i > 0 && (
              <span className="h-px w-4 bg-border sm:w-6" aria-hidden />
            )}
            <span
              className={cn(
                "rounded-pill px-2.5 py-1 font-medium",
                item.done
                  ? "bg-primary/10 text-primary"
                  : i === 2
                    ? "bg-primary text-primary-foreground"
                    : "bg-muted text-muted-foreground"
              )}
            >
              {item.label}
            </span>
          </React.Fragment>
        ))}
      </div>

      {role && (
        <motion.div
          initial={{ opacity: 0, y: 8 }}
          animate={{ opacity: 1, y: 0 }}
          className="rounded-2xl border border-border/60 bg-muted/40 p-4 text-center text-sm"
        >
          <p className="text-muted-foreground">Signed in as</p>
          <p className="mt-1 font-semibold text-foreground">
            {session?.user?.name}
          </p>
          <p className="mt-0.5 text-xs text-primary">
            Role: {roleLabel(role)}
          </p>
        </motion.div>
      )}

      <div className="space-y-3 text-center">
        <div className="mx-auto flex h-14 w-14 items-center justify-center rounded-2xl bg-gradient-medical text-white shadow-glow-primary">
          {linked ? (
            <CheckCircle2 className="h-7 w-7" />
          ) : (
            <Wallet className="h-7 w-7" />
          )}
        </div>
        <h2 className="text-lg font-semibold text-foreground">
          {linked ? "Wallet linked" : "Connect your wallet"}
        </h2>
        <p className="text-sm text-muted-foreground">
          {linked
            ? "Redirecting you to your dashboard…"
            : "This wallet will sign permission transactions on Polygon Amoy. Link it once to your MediChain account."}
        </p>
      </div>

      <div className="flex flex-col items-center gap-4">
        <ConnectButton
          chainStatus="icon"
          showBalance={false}
          accountStatus={{
            smallScreen: "avatar",
            largeScreen: "full",
          }}
        />

        {isConnected && address && !linked && (
          <motion.div
            initial={{ opacity: 0, y: 8 }}
            animate={{ opacity: 1, y: 0 }}
            className="w-full space-y-3"
          >
            <div className="flex justify-center rounded-soft border border-border/60 bg-background/60 px-3 py-2">
              <AddressMono value={address} kind="wallet" />
            </div>
            <Button
              className="w-full"
              onClick={linkWallet}
              disabled={linking}
            >
              {linking ? (
                <>
                  <Loader2 className="h-4 w-4 animate-spin" />
                  Linking…
                </>
              ) : (
                <>
                  <Link2 className="h-4 w-4" />
                  Link wallet to account
                </>
              )}
            </Button>
            <Button
              type="button"
              variant="ghost"
              className="w-full"
              onClick={() => disconnect()}
              disabled={linking}
            >
              Use a different wallet
            </Button>
          </motion.div>
        )}
      </div>

      {error && (
        <p className="rounded-soft bg-destructive/10 px-3 py-2 text-center text-xs text-destructive">
          {error}
        </p>
      )}

      {/* Dev helper: link a deterministic test address without a browser wallet */}
      {process.env.NODE_ENV === "development" && !linked && (
        <div className="rounded-2xl border border-dashed border-border/80 bg-muted/30 p-3">
          <p className="mb-2 text-center text-[11px] text-muted-foreground">
            Development only — skip browser wallet for local testing
          </p>
          <Button
            type="button"
            variant="outline"
            size="sm"
            className="w-full"
            disabled={linking}
            onClick={async () => {
              setLinking(true);
              setError(null);
              try {
                // Valid checksummed demo address (not a real private key in-app)
                const demo =
                  "0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb0";
                const res = await fetch("/api/user/link-wallet", {
                  method: "POST",
                  headers: { "Content-Type": "application/json" },
                  body: JSON.stringify({ walletAddress: demo }),
                });
                const data = await res.json();
                if (!res.ok) {
                  setError(data.error || "Failed to link demo wallet");
                  setLinking(false);
                  return;
                }
                await update({ walletAddress: data.user.walletAddress });
                setLinked(true);
                setTimeout(() => {
                  if (session?.user?.role) {
                    router.push(
                      dashboardPathForRole(session.user.role as Role)
                    );
                    router.refresh();
                  }
                }, 600);
              } catch {
                setError("Demo wallet link failed");
                setLinking(false);
              }
            }}
          >
            Link demo wallet (dev)
          </Button>
        </div>
      )}

      <p className="text-center text-[11px] leading-relaxed text-muted-foreground">
        MediChain never stores clinical content on-chain. Your wallet only
        authorizes access grants and metadata references.
      </p>
    </div>
  );
}
