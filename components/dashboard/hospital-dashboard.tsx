"use client";

import * as React from "react";
import { useQuery } from "@tanstack/react-query";
import {
  Activity,
  Building2,
  Brain,
  FileStack,
  Loader2,
  ShieldCheck,
  Siren,
  Sparkles,
  Stethoscope,
  Users,
} from "lucide-react";
import { toast } from "sonner";

import { AiDisclaimer } from "@/components/ai/ai-disclaimer";
import { MarkdownContent } from "@/components/ai/markdown-content";
import { DashboardShell } from "@/components/dashboard/dashboard-shell";
import { AddressMono } from "@/components/shared/address-mono";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { Icon } from "@/components/ui/icon";
import { Skeleton } from "@/components/ui/skeleton";
import type { FacilityOpsBrief } from "@/lib/ai/mistral";
import { cn } from "@/lib/utils";

type HospitalWorkspace = {
  facility: {
    name: string;
    code: string;
    region: string;
    adminName: string | null;
    adminEmail: string | null;
    network: string;
    beds: number;
  };
  stats: {
    patients: number;
    providers: number;
    records: number;
    activeGrants: number;
    emergencyClaims: number;
    aiInsights: number;
    avgOccupancy: number;
  };
  providers: {
    id: string;
    name: string;
    email: string;
    walletAddress: string | null;
    specialty: string;
    activeGrants: number;
    views: number;
    status: string;
  }[];
  departments: {
    name: string;
    beds: number;
    occupancy: number;
    staff: number;
  }[];
  policies: {
    id: string;
    title: string;
    detail: string;
    status: string;
  }[];
  recentPatients: {
    id: string;
    name: string;
    email: string;
    walletAddress: string | null;
    records: number;
    insights: number;
    bloodGroup: string;
    conditions: string;
    emergencyPublished: boolean;
    createdAt: string;
  }[];
  emergencyClaims: {
    id: string;
    patientWallet: string;
    providerName: string;
    expiresAt: string;
    active: boolean;
    durationSeconds: number;
    createdAt: string;
  }[];
  recentAudit: {
    id: string;
    eventType: string;
    meta: string | null;
    patientWallet: string;
    actorWallet: string;
    createdAt: string;
  }[];
};

function relTime(iso: string) {
  const diff = Date.now() - new Date(iso).getTime();
  const m = Math.floor(diff / 60000);
  if (m < 60) return `${Math.max(1, m)}m ago`;
  const h = Math.floor(m / 60);
  if (h < 48) return `${h}h ago`;
  return `${Math.floor(h / 24)}d ago`;
}

export function HospitalDashboard() {
  const [tab, setTab] = React.useState<
    "overview" | "staff" | "patients" | "policies" | "ai"
  >("overview");
  const [brief, setBrief] = React.useState<FacilityOpsBrief | null>(null);
  const [briefLoading, setBriefLoading] = React.useState(false);

  const { data, isLoading, error } = useQuery<HospitalWorkspace>({
    queryKey: ["hospital-workspace"],
    queryFn: async () => {
      const res = await fetch("/api/hospital/workspace");
      if (!res.ok) throw new Error("Failed to load facility");
      return res.json();
    },
    staleTime: 15_000,
  });

  async function runOpsBrief() {
    setBriefLoading(true);
    setTab("ai");
    try {
      const res = await fetch("/api/ai/facility-ops", { method: "POST" });
      const json = await res.json();
      if (!res.ok) throw new Error(json.error || "Failed");
      setBrief(json.brief as FacilityOpsBrief);
      toast.success(
        json.aiConfigured ? "Mistral ops brief ready" : "Demo ops brief ready"
      );
    } catch (e) {
      toast.error(e instanceof Error ? e.message : "Failed");
    } finally {
      setBriefLoading(false);
    }
  }

  const nav = [
    {
      id: "overview",
      label: "Overview",
      icon: Building2,
      active: tab === "overview",
      onClick: () => setTab("overview"),
    },
    {
      id: "staff",
      label: "Providers",
      icon: Stethoscope,
      active: tab === "staff",
      onClick: () => setTab("staff"),
    },
    {
      id: "patients",
      label: "Network patients",
      icon: Users,
      active: tab === "patients",
      onClick: () => setTab("patients"),
    },
    {
      id: "policies",
      label: "Access policies",
      icon: ShieldCheck,
      active: tab === "policies",
      onClick: () => setTab("policies"),
    },
    {
      id: "ai",
      label: "AI ops",
      icon: Brain,
      active: tab === "ai",
      onClick: () => setTab("ai"),
    },
  ];

  if (isLoading) {
    return (
      <DashboardShell title="Hospital admin" description="Loading facility…">
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
          {Array.from({ length: 4 }).map((_, i) => (
            <Skeleton key={i} className="h-28 rounded-2xl" />
          ))}
        </div>
        <Skeleton className="mt-6 h-72 w-full rounded-2xl" />
      </DashboardShell>
    );
  }

  if (error || !data) {
    return (
      <DashboardShell title="Hospital admin" description="Could not load facility.">
        <Card>
          <CardContent className="py-10 text-center text-sm text-muted-foreground">
            {error instanceof Error ? error.message : "Unknown error"}
          </CardContent>
        </Card>
      </DashboardShell>
    );
  }

  const { facility, stats, providers, departments, policies, recentPatients, emergencyClaims, recentAudit } =
    data;

  return (
    <DashboardShell
      title={facility.name}
      description={`${facility.code} · ${facility.region} · ${facility.network} · Metadata-only admin view`}
      badge={
        <Badge variant="secondary" className="rounded-full">
          <Icon icon={Building2} size="sm" className="mr-1" />
          Hospital admin
        </Badge>
      }
      nav={nav}
    >
      {tab === "overview" && (
        <div className="space-y-6">
          <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
            <Metric
              label="Network patients"
              value={String(stats.patients)}
              hint="Registered vaults"
              icon={Users}
              accent="text-primary bg-primary/10"
            />
            <Metric
              label="Linked providers"
              value={String(stats.providers)}
              hint="Doctors on MediChain"
              icon={Stethoscope}
              accent="text-teal-600 bg-teal-500/10 dark:text-teal-300"
            />
            <Metric
              label="Encrypted records"
              value={String(stats.records)}
              hint="Ciphertext metadata only"
              icon={FileStack}
              accent="text-violet-600 bg-violet-500/10 dark:text-violet-300"
            />
            <Metric
              label="Avg occupancy"
              value={`${stats.avgOccupancy}%`}
              hint={`${facility.beds} staffed beds`}
              icon={Activity}
              accent="text-amber-700 bg-amber-500/10 dark:text-amber-300"
            />
          </div>

          <div className="grid gap-6 lg:grid-cols-5">
            <Card className="border-border/50 bg-card/70 shadow-soft backdrop-blur-xl lg:col-span-3">
              <CardHeader className="flex flex-row items-center justify-between">
                <div>
                  <CardTitle className="text-base sm:text-lg">
                    Department capacity
                  </CardTitle>
                  <CardDescription>
                    Operational snapshot for {facility.name}
                  </CardDescription>
                </div>
                <Button size="sm" className="gap-2" onClick={() => void runOpsBrief()}>
                  <Sparkles className="h-3.5 w-3.5" />
                  AI ops brief
                </Button>
              </CardHeader>
              <CardContent className="space-y-4">
                {departments.map((d) => (
                  <div key={d.name}>
                    <div className="mb-1.5 flex items-center justify-between text-sm">
                      <span className="font-medium">{d.name}</span>
                      <span className="text-xs text-muted-foreground">
                        {Math.round(d.occupancy * 100)}% · {d.staff} staff
                        {d.beds > 0 ? ` · ${d.beds} beds` : ""}
                      </span>
                    </div>
                    <div className="h-2.5 overflow-hidden rounded-full bg-muted">
                      <div
                        className={cn(
                          "h-full rounded-full transition-all",
                          d.occupancy > 0.85
                            ? "bg-rose-500"
                            : d.occupancy > 0.7
                              ? "bg-amber-500"
                              : "bg-primary"
                        )}
                        style={{ width: `${Math.round(d.occupancy * 100)}%` }}
                      />
                    </div>
                  </div>
                ))}
              </CardContent>
            </Card>

            <Card className="border-border/50 bg-card/70 shadow-soft lg:col-span-2">
              <CardHeader>
                <CardTitle className="text-base sm:text-lg">
                  Live emergency claims
                </CardTitle>
                <CardDescription>
                  Break-glass windows across the network
                </CardDescription>
              </CardHeader>
              <CardContent className="space-y-3">
                {emergencyClaims.length === 0 && (
                  <p className="text-sm text-muted-foreground">No claims logged.</p>
                )}
                {emergencyClaims.slice(0, 6).map((c) => (
                  <div
                    key={c.id}
                    className={cn(
                      "rounded-2xl border p-3",
                      c.active
                        ? "border-rose-500/30 bg-rose-500/10"
                        : "border-border/50 bg-muted/20"
                    )}
                  >
                    <div className="flex items-center gap-2 text-sm font-semibold">
                      <Siren
                        className={cn(
                          "h-4 w-4",
                          c.active ? "text-rose-500" : "text-muted-foreground"
                        )}
                      />
                      {c.providerName}
                    </div>
                    <p className="mt-1 font-mono text-[11px] text-muted-foreground">
                      patient {c.patientWallet.slice(0, 10)}…
                    </p>
                    <p className="mt-1 text-xs text-muted-foreground">
                      {c.active ? "Active" : "Expired"} · {relTime(c.createdAt)}
                    </p>
                  </div>
                ))}
              </CardContent>
            </Card>
          </div>

          <div className="grid gap-4 sm:grid-cols-3">
            <Card className="border-border/50 bg-gradient-to-br from-primary/10 via-card to-card">
              <CardHeader className="pb-2">
                <CardTitle className="text-sm text-muted-foreground">
                  Active grants
                </CardTitle>
              </CardHeader>
              <CardContent>
                <p className="text-3xl font-bold">{stats.activeGrants}</p>
                <p className="mt-1 text-xs text-muted-foreground">
                  Patient → provider permissions
                </p>
              </CardContent>
            </Card>
            <Card className="border-border/50 bg-gradient-to-br from-violet-500/10 via-card to-card">
              <CardHeader className="pb-2">
                <CardTitle className="text-sm text-muted-foreground">
                  AI insights stored
                </CardTitle>
              </CardHeader>
              <CardContent>
                <p className="text-3xl font-bold">{stats.aiInsights}</p>
                <p className="mt-1 text-xs text-muted-foreground">
                  Patient-owned educational summaries
                </p>
              </CardContent>
            </Card>
            <Card className="border-border/50 bg-gradient-to-br from-rose-500/10 via-card to-card">
              <CardHeader className="pb-2">
                <CardTitle className="text-sm text-muted-foreground">
                  Open ER windows
                </CardTitle>
              </CardHeader>
              <CardContent>
                <p className="text-3xl font-bold">{stats.emergencyClaims}</p>
                <p className="mt-1 text-xs text-muted-foreground">
                  Time-boxed break-glass access
                </p>
              </CardContent>
            </Card>
          </div>
        </div>
      )}

      {tab === "staff" && (
        <Card className="border-border/50">
          <CardHeader>
            <CardTitle className="text-base">Linked providers</CardTitle>
            <CardDescription>
              Doctors in the MediChain network with grant/view activity
            </CardDescription>
          </CardHeader>
          <CardContent>
            <div className="grid gap-3 md:grid-cols-2">
              {providers.map((p) => (
                <div
                  key={p.id}
                  className="rounded-2xl border border-border/50 bg-card/60 p-4 shadow-soft"
                >
                  <div className="flex items-start justify-between gap-2">
                    <div>
                      <p className="font-semibold">{p.name}</p>
                      <p className="text-xs text-muted-foreground">{p.email}</p>
                      <p className="mt-1 text-xs text-primary">{p.specialty}</p>
                    </div>
                    <Badge variant="outline" className="capitalize">
                      {p.status}
                    </Badge>
                  </div>
                  <div className="mt-3 grid grid-cols-2 gap-2 text-center">
                    <div className="rounded-xl bg-muted/40 py-2">
                      <p className="text-lg font-bold">{p.activeGrants}</p>
                      <p className="text-[10px] uppercase tracking-wide text-muted-foreground">
                        Grants
                      </p>
                    </div>
                    <div className="rounded-xl bg-muted/40 py-2">
                      <p className="text-lg font-bold">{p.views}</p>
                      <p className="text-[10px] uppercase tracking-wide text-muted-foreground">
                        Views
                      </p>
                    </div>
                  </div>
                  {p.walletAddress && (
                    <div className="mt-3">
                      <AddressMono value={p.walletAddress} kind="wallet" />
                    </div>
                  )}
                </div>
              ))}
            </div>
          </CardContent>
        </Card>
      )}

      {tab === "patients" && (
        <Card className="border-border/50">
          <CardHeader>
            <CardTitle className="text-base">Network patients</CardTitle>
            <CardDescription>
              Admins see aggregates — never plaintext clinical files
            </CardDescription>
          </CardHeader>
          <CardContent>
            <div className="overflow-x-auto">
              <table className="w-full min-w-[640px] text-left text-sm">
                <thead>
                  <tr className="border-b border-border/60 text-xs uppercase tracking-wide text-muted-foreground">
                    <th className="pb-3 pr-3 font-medium">Patient</th>
                    <th className="pb-3 pr-3 font-medium">Records</th>
                    <th className="pb-3 pr-3 font-medium">AI</th>
                    <th className="pb-3 pr-3 font-medium">Blood</th>
                    <th className="pb-3 pr-3 font-medium">Conditions</th>
                    <th className="pb-3 font-medium">ER card</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-border/50">
                  {recentPatients.map((p) => (
                    <tr key={p.id} className="align-top">
                      <td className="py-3 pr-3">
                        <p className="font-medium">{p.name}</p>
                        <p className="text-xs text-muted-foreground">{p.email}</p>
                      </td>
                      <td className="py-3 pr-3">{p.records}</td>
                      <td className="py-3 pr-3">{p.insights}</td>
                      <td className="py-3 pr-3">{p.bloodGroup}</td>
                      <td className="py-3 pr-3 text-xs text-muted-foreground max-w-[200px]">
                        {p.conditions}
                      </td>
                      <td className="py-3">
                        {p.emergencyPublished ? (
                          <span className="inline-flex items-center gap-1 text-xs font-medium text-teal-600 dark:text-teal-300">
                            <ShieldCheck className="h-3.5 w-3.5" /> Published
                          </span>
                        ) : (
                          <span className="text-xs text-muted-foreground">—</span>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </CardContent>
        </Card>
      )}

      {tab === "policies" && (
        <div className="grid gap-6 lg:grid-cols-5">
          <div className="space-y-3 lg:col-span-3">
            {policies.map((p) => (
              <Card key={p.id} className="border-border/50 bg-card/70">
                <CardHeader className="pb-2">
                  <div className="flex items-center justify-between gap-2">
                    <CardTitle className="text-base">{p.title}</CardTitle>
                    <Badge className="bg-teal-500/15 text-teal-700 dark:text-teal-300">
                      {p.status}
                    </Badge>
                  </div>
                </CardHeader>
                <CardContent>
                  <p className="text-sm text-muted-foreground">{p.detail}</p>
                </CardContent>
              </Card>
            ))}
          </div>
          <Card className="border-border/50 lg:col-span-2">
            <CardHeader>
              <CardTitle className="text-base">Recent audit feed</CardTitle>
              <CardDescription>Network-wide event mirror</CardDescription>
            </CardHeader>
            <CardContent className="max-h-[480px] space-y-3 overflow-y-auto">
              {recentAudit.map((a) => (
                <div
                  key={a.id}
                  className="rounded-xl border border-border/50 bg-muted/20 px-3 py-2"
                >
                  <div className="flex items-center justify-between gap-2">
                    <Badge variant="outline" className="capitalize">
                      {a.eventType}
                    </Badge>
                    <span className="text-[11px] text-muted-foreground">
                      {relTime(a.createdAt)}
                    </span>
                  </div>
                  <p className="mt-1 text-xs leading-snug">{a.meta || "—"}</p>
                </div>
              ))}
            </CardContent>
          </Card>
        </div>
      )}

      {tab === "ai" && (
        <div className="space-y-4">
          <AiDisclaimer />
          <Card className="border-border/50 overflow-hidden">
            <div className="bg-gradient-to-r from-primary/15 via-violet-500/10 to-transparent p-6">
              <div className="flex flex-wrap items-center justify-between gap-3">
                <div>
                  <h2 className="flex items-center gap-2 text-lg font-semibold">
                    <Brain className="h-5 w-5 text-violet-500" />
                    Facility ops co-pilot
                  </h2>
                  <p className="mt-1 max-w-xl text-sm text-muted-foreground">
                    Mistral turns capacity, grants, and emergency claims into an
                    actionable admin briefing — no clinical chart access.
                  </p>
                </div>
                <Button
                  onClick={() => void runOpsBrief()}
                  disabled={briefLoading}
                  className="gap-2"
                >
                  {briefLoading ? (
                    <Loader2 className="h-4 w-4 animate-spin" />
                  ) : (
                    <Sparkles className="h-4 w-4" />
                  )}
                  Generate ops brief
                </Button>
              </div>
            </div>
            <CardContent className="p-6">
              {briefLoading && (
                <div className="flex flex-col items-center py-16">
                  <Loader2 className="h-8 w-8 animate-spin text-primary" />
                  <p className="mt-3 text-sm text-muted-foreground">
                    Mistral is analyzing facility metrics…
                  </p>
                </div>
              )}
              {!briefLoading && !brief && (
                <p className="py-12 text-center text-sm text-muted-foreground">
                  Click generate to create a live AI operations brief for{" "}
                  {facility.name}.
                </p>
              )}
              {!briefLoading && brief && (
                <div className="space-y-5">
                  <div>
                    <h3 className="text-xl font-semibold">{brief.headline}</h3>
                    <div className="mt-2 text-muted-foreground">
                      <MarkdownContent content={brief.capacity} />
                    </div>
                  </div>
                  <Section title="Risk watch" items={brief.riskWatch} danger />
                  <Section title="Action items" items={brief.actionItems} />
                  <div className="rounded-2xl border border-border/60 bg-muted/30 p-4 text-sm">
                    <p className="font-medium">Compliance notes</p>
                    <div className="mt-1 text-muted-foreground">
                      <MarkdownContent
                        content={brief.complianceNotes}
                        compact
                      />
                    </div>
                    <p className="mt-2 text-[11px] text-muted-foreground">
                      Model: {brief.model}
                    </p>
                  </div>
                </div>
              )}
            </CardContent>
          </Card>
        </div>
      )}
    </DashboardShell>
  );
}

function Metric({
  label,
  value,
  hint,
  icon: MIcon,
  accent,
}: {
  label: string;
  value: string;
  hint: string;
  icon: React.ComponentType<{ className?: string }>;
  accent: string;
}) {
  return (
    <Card className="border-border/50 bg-card/70 shadow-soft backdrop-blur-xl transition hover:-translate-y-0.5 hover:shadow-soft-lg">
      <CardHeader className="flex flex-row items-start justify-between space-y-0 pb-2">
        <CardTitle className="text-sm font-medium text-muted-foreground">
          {label}
        </CardTitle>
        <span
          className={cn(
            "flex h-10 w-10 items-center justify-center rounded-soft",
            accent
          )}
        >
          <MIcon className="h-5 w-5" />
        </span>
      </CardHeader>
      <CardContent>
        <p className="text-2xl font-bold tracking-tight sm:text-3xl">{value}</p>
        <p className="mt-1 text-xs text-muted-foreground">{hint}</p>
      </CardContent>
    </Card>
  );
}

function Section({
  title,
  items,
  danger,
}: {
  title: string;
  items: string[];
  danger?: boolean;
}) {
  return (
    <div>
      <p className="mb-2 text-sm font-semibold">{title}</p>
      <ul className="space-y-1.5">
        {items.map((item, i) => (
          <li
            key={i}
            className={cn(
              "rounded-xl border px-3 py-2 text-sm",
              danger
                ? "border-rose-500/25 bg-rose-500/5"
                : "border-border/50 bg-muted/20"
            )}
          >
            <MarkdownContent content={item} compact />
          </li>
        ))}
      </ul>
    </div>
  );
}
