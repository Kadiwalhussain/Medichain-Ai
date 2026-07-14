"use client";

import * as React from "react";
import { QRCodeSVG } from "qrcode.react";
import {
  CheckCircle2,
  Copy,
  Loader2,
  Siren,
  ExternalLink,
} from "lucide-react";
import {
  useAccount,
  useChainId,
  useSwitchChain,
  useWriteContract,
  useWaitForTransactionReceipt,
} from "wagmi";
import { toast } from "sonner";

import { Button } from "@/components/ui/button";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { EmptyState } from "@/components/shared/empty-state";
import { accessControlAbi } from "@/lib/contracts/abis";
import {
  getContractAddresses,
  isContractsConfigured,
} from "@/lib/contracts/addresses";
import { targetChain } from "@/lib/web3-config";
import { cn } from "@/lib/utils";

type FormState = {
  bloodGroup: string;
  allergies: string;
  chronicConditions: string;
  currentMedications: string;
  emergencyContact: string;
  notes: string;
};

const initial: FormState = {
  bloodGroup: "",
  allergies: "",
  chronicConditions: "",
  currentMedications: "",
  emergencyContact: "",
  notes: "",
};

export function EmergencySetupPage() {
  const [form, setForm] = React.useState<FormState>(initial);
  const [loading, setLoading] = React.useState(true);
  const [saving, setSaving] = React.useState(false);
  const [token, setToken] = React.useState<string | null>(null);
  const [hashes, setHashes] = React.useState<{
    bloodGroupHash: `0x${string}`;
    allergiesHash: `0x${string}`;
    chronicConditionsHash: `0x${string}`;
    medicationsHash: `0x${string}`;
    payloadHash: `0x${string}`;
  } | null>(null);
  const [saved, setSaved] = React.useState(false);

  const { address, isConnected } = useAccount();
  const chainId = useChainId();
  const { switchChainAsync } = useSwitchChain();
  const { writeContractAsync } = useWriteContract();
  const [txHash, setTxHash] = React.useState<`0x${string}` | undefined>();
  const { isLoading: txPending, isSuccess: txSuccess } =
    useWaitForTransactionReceipt({ hash: txHash });

  const origin =
    typeof window !== "undefined" ? window.location.origin : "";
  const emergencyUrl = token ? `${origin}/emergency/${token}` : "";

  React.useEffect(() => {
    (async () => {
      try {
        const res = await fetch("/api/emergency/critical-info");
        const data = await res.json();
        if (res.ok && data.info) {
          setForm({
            bloodGroup: data.info.bloodGroup || "",
            allergies: data.info.allergies || "",
            chronicConditions: data.info.chronicConditions || "",
            currentMedications: data.info.currentMedications || "",
            emergencyContact: data.info.emergencyContact || "",
            notes: data.info.notes || "",
          });
          setSaved(true);
        }
        if (data.token?.token) setToken(data.token.token);
        if (data.hashes) setHashes(data.hashes);
      } finally {
        setLoading(false);
      }
    })();
  }, []);

  React.useEffect(() => {
    if (txSuccess) {
      toast.success("Critical info commitments published on-chain");
    }
  }, [txSuccess]);

  async function save(e: React.FormEvent) {
    e.preventDefault();
    setSaving(true);
    try {
      const res = await fetch("/api/emergency/critical-info", {
        method: "PUT",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ ...form, published: true }),
      });
      const data = await res.json();
      if (!res.ok) throw new Error(data.error || "Save failed");

      setToken(data.token.token);
      setHashes(data.hashes);
      setSaved(true);
      toast.success("Emergency critical info saved");

      // Optional on-chain commitment
      if (
        isConnected &&
        address &&
        isContractsConfigured(targetChain.id) &&
        data.hashes
      ) {
        if (chainId !== targetChain.id) {
          await switchChainAsync({ chainId: targetChain.id });
        }
        const { accessControl } = getContractAddresses(targetChain.id);
        toast.message("Confirm in wallet", {
          description: "Publish critical-info hashes on-chain",
        });
        const hash = await writeContractAsync({
          address: accessControl,
          abi: accessControlAbi,
          functionName: "setCriticalInfo",
          args: [
            data.hashes.bloodGroupHash,
            data.hashes.allergiesHash,
            data.hashes.chronicConditionsHash,
            data.hashes.medicationsHash,
            data.hashes.payloadHash,
          ],
          chainId: targetChain.id,
        });
        setTxHash(hash);
      } else if (!isContractsConfigured(targetChain.id)) {
        toast.message("Saved off-chain", {
          description:
            "Deploy AccessControl and set env addresses to publish hashes on-chain.",
        });
      }
    } catch (err) {
      toast.error(err instanceof Error ? err.message : "Save failed");
    } finally {
      setSaving(false);
    }
  }

  function copyUrl() {
    if (!emergencyUrl) return;
    void navigator.clipboard.writeText(emergencyUrl);
    toast.success("Emergency URL copied");
  }

  if (loading) {
    return (
      <div className="space-y-4">
        <div className="h-8 w-48 animate-pulse rounded-soft bg-muted" />
        <div className="h-64 animate-pulse rounded-2xl bg-muted" />
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <div>
        <h2 className="text-2xl font-bold tracking-tight sm:text-3xl">
          Emergency access
        </h2>
        <p className="mt-1 text-sm text-muted-foreground">
          Publish a critical-info subset for ER teams. Full records stay
          separate. Access is time-boxed and wallet-signed.
        </p>
      </div>

      <div className="grid gap-6 lg:grid-cols-5">
        <Card className="border-border/50 bg-card/70 shadow-soft lg:col-span-3">
          <CardHeader>
            <CardTitle className="flex items-center gap-2 text-base">
              <Siren className="h-4 w-4 text-accent" />
              Critical information
            </CardTitle>
            <CardDescription className="text-xs">
              Blood group, allergies, chronic conditions, and current
              medications. On-chain stores hashes only.
            </CardDescription>
          </CardHeader>
          <CardContent>
            <form onSubmit={save} className="space-y-4">
              <div className="space-y-1.5">
                <Label htmlFor="bg">Blood group</Label>
                <Input
                  id="bg"
                  required
                  value={form.bloodGroup}
                  onChange={(e) =>
                    setForm((f) => ({ ...f, bloodGroup: e.target.value }))
                  }
                  placeholder="e.g. O+"
                  className="max-w-[8rem]"
                />
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="allergies">Allergies</Label>
                <textarea
                  id="allergies"
                  required
                  value={form.allergies}
                  onChange={(e) =>
                    setForm((f) => ({ ...f, allergies: e.target.value }))
                  }
                  rows={2}
                  className="w-full rounded-soft border border-input bg-background px-3 py-2 text-sm"
                  placeholder="e.g. Penicillin, shellfish — or None known"
                />
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="chronic">Chronic conditions</Label>
                <textarea
                  id="chronic"
                  required
                  value={form.chronicConditions}
                  onChange={(e) =>
                    setForm((f) => ({
                      ...f,
                      chronicConditions: e.target.value,
                    }))
                  }
                  rows={2}
                  className="w-full rounded-soft border border-input bg-background px-3 py-2 text-sm"
                  placeholder="e.g. Type 2 diabetes, hypertension"
                />
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="meds">Current medications</Label>
                <textarea
                  id="meds"
                  required
                  value={form.currentMedications}
                  onChange={(e) =>
                    setForm((f) => ({
                      ...f,
                      currentMedications: e.target.value,
                    }))
                  }
                  rows={2}
                  className="w-full rounded-soft border border-input bg-background px-3 py-2 text-sm"
                  placeholder="e.g. Metformin 500mg BID, Lisinopril 10mg daily"
                />
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="contact">Emergency contact (optional)</Label>
                <Input
                  id="contact"
                  value={form.emergencyContact}
                  onChange={(e) =>
                    setForm((f) => ({
                      ...f,
                      emergencyContact: e.target.value,
                    }))
                  }
                  placeholder="Name · phone"
                />
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="notes">Notes (optional)</Label>
                <Input
                  id="notes"
                  value={form.notes}
                  onChange={(e) =>
                    setForm((f) => ({ ...f, notes: e.target.value }))
                  }
                />
              </div>
              <Button
                type="submit"
                disabled={saving || txPending}
                className="active:scale-[0.98]"
              >
                {saving || txPending ? (
                  <Loader2 className="h-4 w-4 animate-spin" />
                ) : saved ? (
                  <CheckCircle2 className="h-4 w-4" />
                ) : null}
                {saving
                  ? "Saving…"
                  : txPending
                    ? "Confirming on-chain…"
                    : "Save & generate QR"}
              </Button>
            </form>
          </CardContent>
        </Card>

        <Card className="border-border/50 bg-card/70 shadow-soft lg:col-span-2">
          <CardHeader>
            <CardTitle className="text-base">ER QR code</CardTitle>
            <CardDescription className="text-xs">
              Physicians open this URL, connect a wallet, and sign{" "}
              <code className="text-[10px]">emergencyAccess</code> to unlock
              the critical card for a limited time.
            </CardDescription>
          </CardHeader>
          <CardContent className="flex flex-col items-center gap-4">
            {token && emergencyUrl ? (
              <>
                <div className="rounded-2xl border border-border/60 bg-white p-4 shadow-soft">
                  <QRCodeSVG
                    value={emergencyUrl}
                    size={180}
                    level="M"
                    includeMargin
                    aria-label="Emergency access QR code"
                  />
                </div>
                <p className="w-full break-all rounded-soft bg-muted/50 px-2 py-1.5 font-mono text-[10px] text-muted-foreground">
                  {emergencyUrl}
                </p>
                <div className="flex w-full flex-wrap gap-2">
                  <Button
                    type="button"
                    variant="outline"
                    size="sm"
                    className="flex-1"
                    onClick={copyUrl}
                    aria-label="Copy emergency URL"
                  >
                    <Copy className="h-4 w-4" />
                    Copy link
                  </Button>
                  <Button
                    type="button"
                    variant="outline"
                    size="sm"
                    className="flex-1"
                    asChild
                  >
                    <a
                      href={emergencyUrl}
                      target="_blank"
                      rel="noreferrer"
                      aria-label="Open emergency page"
                    >
                      <ExternalLink className="h-4 w-4" />
                      Preview
                    </a>
                  </Button>
                </div>
                {hashes && (
                  <p
                    className={cn(
                      "w-full text-[10px] text-muted-foreground",
                      "rounded-soft border border-border/50 p-2 font-mono break-all"
                    )}
                  >
                    payloadHash: {hashes.payloadHash}
                  </p>
                )}
              </>
            ) : (
              <EmptyState
                title="No QR yet"
                description="Save critical information to generate a scannable emergency link."
                icon={Siren}
                className="border-0 bg-transparent p-4 shadow-none"
              />
            )}
          </CardContent>
        </Card>
      </div>
    </div>
  );
}
