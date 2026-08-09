"use client";

import * as React from "react";
import {
  KeyRound,
  Loader2,
  Plus,
  RefreshCw,
  ShieldOff,
  UserCheck,
} from "lucide-react";
import { toast } from "sonner";

import { AddressMono } from "@/components/shared/address-mono";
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
import { cn } from "@/lib/utils";

type Doctor = {
  id: string;
  name: string;
  email: string;
  walletAddress: string | null;
};

type RecordOpt = {
  id: string;
  title: string;
  type: string;
  onChainRecordId: string;
};

type GrantRow = {
  id: string;
  providerWallet: string;
  providerName: string | null;
  providerEmail: string | null;
  recordId: string | null;
  recordTitle: string;
  scope: string;
  active: boolean;
  meta: string | null;
  txHash: string | null;
  createdAt: string;
};

export function PermissionsPageClient() {
  const [loading, setLoading] = React.useState(true);
  const [busy, setBusy] = React.useState(false);
  const [grants, setGrants] = React.useState<GrantRow[]>([]);
  const [doctors, setDoctors] = React.useState<Doctor[]>([]);
  const [records, setRecords] = React.useState<RecordOpt[]>([]);
  const [contractsConfigured, setContractsConfigured] = React.useState(false);

  const [providerWallet, setProviderWallet] = React.useState("");
  const [recordId, setRecordId] = React.useState("ALL_RECORDS");

  const load = React.useCallback(async () => {
    setLoading(true);
    try {
      const res = await fetch("/api/permissions");
      const data = await res.json();
      if (!res.ok) throw new Error(data.error || "Failed to load");
      setGrants(data.grants || []);
      setDoctors(data.doctors || []);
      setRecords(data.records || []);
      setContractsConfigured(Boolean(data.contractsConfigured));
    } catch (e) {
      toast.error(e instanceof Error ? e.message : "Failed to load permissions");
    } finally {
      setLoading(false);
    }
  }, []);

  React.useEffect(() => {
    void load();
  }, [load]);

  async function submit(action: "grant" | "revoke") {
    if (!/^0x[a-fA-F0-9]{40}$/.test(providerWallet.trim())) {
      toast.error("Enter a valid provider wallet (0x…)");
      return;
    }
    setBusy(true);
    try {
      const res = await fetch("/api/permissions", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          action,
          providerWallet: providerWallet.trim(),
          recordId,
        }),
      });
      const data = await res.json();
      if (!res.ok) throw new Error(data.error || "Request failed");
      toast.success(action === "grant" ? "Access granted" : "Access revoked", {
        description: data.message,
      });
      await load();
    } catch (e) {
      toast.error(e instanceof Error ? e.message : "Failed");
    } finally {
      setBusy(false);
    }
  }

  function pickDoctor(d: Doctor) {
    if (d.walletAddress) setProviderWallet(d.walletAddress);
  }

  return (
    <div className="mx-auto max-w-5xl space-y-6 p-4 sm:p-6">
      <div className="flex flex-col gap-3 sm:flex-row sm:items-end sm:justify-between">
        <div>
          <h1 className="font-display text-2xl font-bold tracking-tight sm:text-3xl">
            Permissions
          </h1>
          <p className="mt-1 max-w-2xl text-sm text-muted-foreground">
            Grant or revoke doctor access to your vault or a single record.
            Grants are stored in the audit log
            {contractsConfigured
              ? " and should be mirrored on-chain via AccessControl."
              : " (offline / hybrid mode — no contracts configured yet)."}
          </p>
        </div>
        <Button
          variant="outline"
          size="sm"
          onClick={() => void load()}
          disabled={loading}
          className="shrink-0"
        >
          <RefreshCw className={cn("mr-2 h-4 w-4", loading && "animate-spin")} />
          Refresh
        </Button>
      </div>

      <div className="grid gap-6 lg:grid-cols-5">
        <Card className="lg:col-span-2">
          <CardHeader>
            <CardTitle className="flex items-center gap-2 text-lg">
              <KeyRound className="h-5 w-5 text-primary" />
              Manage access
            </CardTitle>
            <CardDescription>
              Choose a doctor (or paste a wallet) and the scope of access.
            </CardDescription>
          </CardHeader>
          <CardContent className="space-y-4">
            {doctors.length > 0 && (
              <div className="space-y-2">
                <Label className="text-xs text-muted-foreground">
                  Quick pick — registered doctors
                </Label>
                <div className="flex flex-wrap gap-2">
                  {doctors.map((d) => (
                    <button
                      key={d.id}
                      type="button"
                      onClick={() => pickDoctor(d)}
                      className="rounded-full border border-border/70 bg-muted/40 px-3 py-1 text-xs font-medium transition hover:border-primary/40 hover:bg-primary/5"
                    >
                      {d.name}
                    </button>
                  ))}
                </div>
              </div>
            )}

            <div className="space-y-2">
              <Label htmlFor="provider">Provider wallet</Label>
              <Input
                id="provider"
                placeholder="0x…"
                value={providerWallet}
                onChange={(e) => setProviderWallet(e.target.value)}
                className="font-mono text-xs"
              />
            </div>

            <div className="space-y-2">
              <Label htmlFor="scope">Scope</Label>
              <select
                id="scope"
                value={recordId}
                onChange={(e) => setRecordId(e.target.value)}
                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
              >
                <option value="ALL_RECORDS">All records (vault-wide)</option>
                {records.map((r) => (
                  <option key={r.id} value={r.id}>
                    {r.title} ({r.type})
                  </option>
                ))}
              </select>
            </div>

            <div className="flex flex-col gap-2 sm:flex-row">
              <Button
                className="flex-1"
                disabled={busy}
                onClick={() => void submit("grant")}
              >
                {busy ? (
                  <Loader2 className="mr-2 h-4 w-4 animate-spin" />
                ) : (
                  <Plus className="mr-2 h-4 w-4" />
                )}
                Grant access
              </Button>
              <Button
                variant="outline"
                className="flex-1"
                disabled={busy}
                onClick={() => void submit("revoke")}
              >
                <ShieldOff className="mr-2 h-4 w-4" />
                Revoke
              </Button>
            </div>
          </CardContent>
        </Card>

        <Card className="lg:col-span-3">
          <CardHeader>
            <CardTitle className="flex items-center gap-2 text-lg">
              <UserCheck className="h-5 w-5 text-teal-600" />
              Grant history
            </CardTitle>
            <CardDescription>
              Active grants unlock decrypt for that doctor. Revokes take effect
              immediately in hybrid mode.
            </CardDescription>
          </CardHeader>
          <CardContent>
            {loading ? (
              <div className="flex items-center justify-center py-12 text-muted-foreground">
                <Loader2 className="h-6 w-6 animate-spin" />
              </div>
            ) : grants.length === 0 ? (
              <p className="py-8 text-center text-sm text-muted-foreground">
                No grants yet. Share access with a doctor to get started.
              </p>
            ) : (
              <ul className="divide-y divide-border/60">
                {grants.map((g) => (
                  <li
                    key={g.id}
                    className="flex flex-col gap-2 py-3 sm:flex-row sm:items-center sm:justify-between"
                  >
                    <div className="min-w-0 space-y-1">
                      <div className="flex flex-wrap items-center gap-2">
                        <span className="font-medium">
                          {g.providerName || "Provider"}
                        </span>
                        <span
                          className={cn(
                            "rounded-full px-2 py-0.5 text-[10px] font-semibold uppercase tracking-wide",
                            g.active
                              ? "bg-emerald-500/15 text-emerald-700 dark:text-emerald-300"
                              : "bg-muted text-muted-foreground"
                          )}
                        >
                          {g.active ? "Active" : "Revoked"}
                        </span>
                        <span className="rounded-full bg-primary/10 px-2 py-0.5 text-[10px] font-semibold text-primary">
                          {g.scope}
                        </span>
                      </div>
                      <p className="text-xs text-muted-foreground">
                        {g.recordTitle}
                        {g.meta ? ` · ${g.meta}` : ""}
                      </p>
                      <AddressMono value={g.providerWallet} kind="wallet" />
                    </div>
                    <time className="shrink-0 text-xs text-muted-foreground">
                      {new Date(g.createdAt).toLocaleString()}
                    </time>
                  </li>
                ))}
              </ul>
            )}
          </CardContent>
        </Card>
      </div>
    </div>
  );
}
