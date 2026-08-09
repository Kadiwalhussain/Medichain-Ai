"use client";

import * as React from "react";
import Link from "next/link";
import {
  AlertTriangle,
  Loader2,
  ShieldAlert,
  Siren,
  Wallet,
} from "lucide-react";
import {
  useAccount,
  useChainId,
  useSwitchChain,
  useWriteContract,
  useWaitForTransactionReceipt,
} from "wagmi";
import { ConnectButton } from "@rainbow-me/rainbowkit";
import { toast } from "sonner";

import { Button } from "@/components/ui/button";
import { accessControlAbi } from "@/lib/contracts/abis";
import {
  explorerTxUrl,
  getContractAddresses,
  isContractsConfigured,
} from "@/lib/contracts/addresses";
import { targetChain } from "@/lib/web3-config";

const DEFAULT_DURATION = 3600; // 1 hour

export function EmergencyViewPage({ token }: { token: string }) {
  const [meta, setMeta] = React.useState<{
    patientWallet: string;
    patientName: string;
    criticalPublished: boolean;
  } | null>(null);
  const [critical, setCritical] = React.useState<{
    bloodGroup: string;
    allergies: string;
    chronicConditions: string;
    currentMedications: string;
    emergencyContact?: string | null;
    notes?: string | null;
  } | null>(null);
  const [error, setError] = React.useState<string | null>(null);
  const [loading, setLoading] = React.useState(true);
  const [claiming, setClaiming] = React.useState(false);
  const [expiresAt, setExpiresAt] = React.useState<string | null>(null);

  const { address, isConnected } = useAccount();
  const chainId = useChainId();
  const { switchChainAsync } = useSwitchChain();
  const { writeContractAsync } = useWriteContract();
  const [txHash, setTxHash] = React.useState<`0x${string}` | undefined>();
  const { isSuccess: txSuccess } = useWaitForTransactionReceipt({
    hash: txHash,
  });

  React.useEffect(() => {
    (async () => {
      try {
        const res = await fetch(`/api/emergency/token/${token}`);
        const data = await res.json();
        if (!res.ok) throw new Error(data.error || "Invalid link");
        setMeta({
          patientWallet: data.patientWallet,
          patientName: data.patientName,
          criticalPublished: data.criticalPublished,
        });
      } catch (e) {
        setError(e instanceof Error ? e.message : "Failed to load");
      } finally {
        setLoading(false);
      }
    })();
  }, [token]);

  async function fetchCritical(providerWallet: string) {
    const res = await fetch(`/api/emergency/token/${token}`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ providerWallet }),
    });
    const data = await res.json();
    if (!res.ok) {
      throw new Error(data.message || data.error || "Access denied");
    }
    setCritical(data.critical);
    if (data.claim?.expiresAt) setExpiresAt(data.claim.expiresAt);
  }

  React.useEffect(() => {
    if (!txSuccess || !address || !meta) return;
    (async () => {
      try {
        await fetch("/api/emergency/claim", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            token,
            providerWallet: address,
            durationSeconds: DEFAULT_DURATION,
            txHash,
            chainId,
          }),
        });
        await fetchCritical(address);
        toast.success("Emergency access confirmed");
      } catch (e) {
        setError(e instanceof Error ? e.message : "Claim finalize failed");
      }
    })();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [txSuccess]);

  async function requestAccess() {
    if (!meta || !address) {
      toast.error("Connect your wallet first");
      return;
    }
    setClaiming(true);
    setError(null);
    try {
      if (isContractsConfigured(targetChain.id)) {
        if (chainId !== targetChain.id) {
          await switchChainAsync({ chainId: targetChain.id });
        }
        const { accessControl } = getContractAddresses(targetChain.id);
        toast.message("Confirm in wallet", {
          description: "emergencyAccess — time-boxed critical info only",
        });
        const hash = await writeContractAsync({
          address: accessControl,
          abi: accessControlAbi,
          functionName: "emergencyAccess",
          args: [
            meta.patientWallet as `0x${string}`,
            address,
            BigInt(DEFAULT_DURATION),
          ],
          chainId: targetChain.id,
        });
        setTxHash(hash);
        toast.message("Transaction pending", {
          description: hash.slice(0, 14) + "…",
        });
      } else {
        // Offline / hybrid path — requires signed-in provider with linked wallet
        const claimRes = await fetch("/api/emergency/claim", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            token,
            providerWallet: address,
            durationSeconds: DEFAULT_DURATION,
          }),
        });
        const claimData = await claimRes.json().catch(() => ({}));
        if (!claimRes.ok) {
          throw new Error(
            claimData.message ||
              claimData.error ||
              "Sign in as a doctor/hospital provider with a linked wallet to claim access."
          );
        }
        await fetchCritical(address);
        toast.success("Emergency access granted (offline mode)");
      }
    } catch (e) {
      const msg = e instanceof Error ? e.message : "Request failed";
      setError(msg);
      toast.error(msg);
    } finally {
      setClaiming(false);
    }
  }

  if (loading) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-black text-white">
        <Loader2 className="h-10 w-10 animate-spin text-red-400" aria-label="Loading" />
      </div>
    );
  }

  if (error && !meta) {
    return (
      <div className="flex min-h-screen flex-col items-center justify-center bg-black px-6 text-center text-white">
        <ShieldAlert className="h-14 w-14 text-red-500" />
        <h1 className="mt-4 text-2xl font-bold">Invalid emergency link</h1>
        <p className="mt-2 text-lg text-zinc-400">{error}</p>
        <Button asChild className="mt-8" variant="secondary">
          <Link href="/">Back home</Link>
        </Button>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-black text-white">
      <header className="border-b border-zinc-800 bg-zinc-950 px-4 py-4 sm:px-6">
        <div className="mx-auto flex max-w-3xl items-center justify-between gap-3">
          <div className="flex items-center gap-3">
            <span className="flex h-11 w-11 items-center justify-center rounded-xl bg-red-600">
              <Siren className="h-6 w-6" aria-hidden />
            </span>
            <div>
              <p className="text-xs font-semibold uppercase tracking-widest text-red-400">
                Emergency view
              </p>
              <p className="text-lg font-bold sm:text-xl">
                {meta?.patientName}&apos;s critical card
              </p>
            </div>
          </div>
          <ConnectButton
            chainStatus="none"
            showBalance={false}
            accountStatus="avatar"
          />
        </div>
      </header>

      <main className="mx-auto max-w-3xl px-4 py-8 sm:px-6 sm:py-12">
        <div
          role="note"
          className="mb-8 flex gap-3 rounded-xl border-2 border-amber-500/50 bg-amber-500/10 px-4 py-3 text-base text-amber-100"
        >
          <AlertTriangle className="mt-0.5 h-6 w-6 shrink-0" aria-hidden />
          <p>
            Critical subset only. Not a full medical record. Verify identity
            and reconfirm allergies/meds with the patient when possible.
          </p>
        </div>

        {!critical ? (
          <div className="space-y-6 rounded-2xl border-2 border-zinc-700 bg-zinc-950 p-6 sm:p-8">
            <h2 className="text-2xl font-bold sm:text-3xl">
              Request emergency access
            </h2>
            <p className="text-lg leading-relaxed text-zinc-300">
              Connect your clinician wallet and sign a time-boxed{" "}
              <strong className="text-white">emergencyAccess</strong>{" "}
              transaction (1 hour). This is logged on-chain as an emergency
              event.
            </p>
            {!meta?.criticalPublished && (
              <p className="text-base text-red-400">
                Patient has not published critical info yet.
              </p>
            )}
            {error && (
              <p className="rounded-lg bg-red-950 px-3 py-2 text-base text-red-300">
                {error}
              </p>
            )}
            <div className="flex flex-col gap-3 sm:flex-row">
              {!isConnected ? (
                <div className="flex items-center gap-2 text-zinc-400">
                  <Wallet className="h-5 w-5" />
                  Use Connect above
                </div>
              ) : (
                <Button
                  size="lg"
                  disabled={claiming || !meta?.criticalPublished}
                  onClick={requestAccess}
                  className="h-14 bg-red-600 text-lg font-bold hover:bg-red-500 active:scale-[0.98]"
                >
                  {claiming ? (
                    <Loader2 className="h-5 w-5 animate-spin" />
                  ) : (
                    <Siren className="h-5 w-5" />
                  )}
                  Sign emergency access (1h)
                </Button>
              )}
            </div>
            {txHash && (
              <a
                href={explorerTxUrl(txHash, chainId)}
                target="_blank"
                rel="noreferrer"
                className="block font-mono text-sm text-red-300 underline"
              >
                {txHash}
              </a>
            )}
          </div>
        ) : (
          <div className="space-y-5">
            {expiresAt && (
              <p className="text-base text-zinc-400">
                Access expires:{" "}
                <strong className="text-white">
                  {new Date(expiresAt).toLocaleString()}
                </strong>
              </p>
            )}
            <CriticalBlock label="Blood group" value={critical.bloodGroup} huge />
            <CriticalBlock label="Allergies" value={critical.allergies} />
            <CriticalBlock
              label="Chronic conditions"
              value={critical.chronicConditions}
            />
            <CriticalBlock
              label="Current medications"
              value={critical.currentMedications}
            />
            {critical.emergencyContact && (
              <CriticalBlock
                label="Emergency contact"
                value={critical.emergencyContact}
              />
            )}
            {critical.notes && (
              <CriticalBlock label="Notes" value={critical.notes} />
            )}
          </div>
        )}
      </main>
    </div>
  );
}

function CriticalBlock({
  label,
  value,
  huge,
}: {
  label: string;
  value: string;
  huge?: boolean;
}) {
  return (
    <section className="rounded-2xl border-2 border-zinc-700 bg-zinc-950 px-5 py-5 sm:px-6 sm:py-6">
      <h3 className="text-sm font-bold uppercase tracking-widest text-red-400">
        {label}
      </h3>
      <p
        className={
          huge
            ? "mt-2 text-5xl font-black tracking-tight text-white sm:text-6xl"
            : "mt-2 text-2xl font-semibold leading-snug text-white sm:text-3xl"
        }
      >
        {value}
      </p>
    </section>
  );
}
