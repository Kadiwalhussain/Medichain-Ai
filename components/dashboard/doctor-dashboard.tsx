"use client";

import * as React from "react";
import { useQuery } from "@tanstack/react-query";
import {
  Activity,
  AlertTriangle,
  Brain,
  Clock,
  FileStack,
  Loader2,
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
import { cn } from "@/lib/utils";
import type { ClinicalBrief } from "@/lib/ai/mistral";

type Workspace = {
  doctor: {
    id: string;
    name: string | null;
    email: string | null;
    walletAddress: string | null;
    specialty: string;
  };
  patients: {
    id: string;
    name: string;
    email: string;
    walletAddress: string | null;
    grants: {
      recordId: string | null;
      meta: string | null;
      createdAt: string;
      active: boolean;
      scope: "record" | "vault" | "emergency";
    }[];
    records: {
      id: string;
      title: string;
      type: string;
      facility: string | null;
      summary: string | null;
      createdAt: string;
      status: string;
    }[];
    insights: {
      id: string;
      recordTitle: string;
      summary: string;
      flaggedCount: number;
      model: string;
      createdAt: string;
    }[];
    criticalInfo: {
      bloodGroup: string;
      allergies: string;
      chronicConditions: string;
      currentMedications: string;
      emergencyContact: string | null;
      notes: string | null;
    } | null;
    emergencyClaim: {
      id: string;
      expiresAt: string;
      durationSeconds: number;
      active: boolean;
    } | null;
    lastActivityAt: string | null;
  }[];
  stats: {
    sharedPatients: number;
    activeGrants: number;
    emergencyClaims: number;
    recordsAccessible: number;
    pendingReviews: number;
  };
  recentActivity: {
    id: string;
    title: string;
    meta: string | null;
    createdAt: string;
    type: string;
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

function typeColor(type: string) {
  switch (type) {
    case "lab":
      return "bg-sky-500/15 text-sky-700 dark:text-sky-300";
    case "prescription":
      return "bg-violet-500/15 text-violet-700 dark:text-violet-300";
    case "imaging":
      return "bg-amber-500/15 text-amber-800 dark:text-amber-300";
    case "discharge":
      return "bg-teal-500/15 text-teal-700 dark:text-teal-300";
    default:
      return "bg-muted text-muted-foreground";
  }
}

export function DoctorDashboard({ firstName }: { firstName: string }) {
  const [tab, setTab] = React.useState<"overview" | "patients" | "ai" | "activity">(
    "overview"
  );
  const [selectedId, setSelectedId] = React.useState<string | null>(null);
  const [brief, setBrief] = React.useState<ClinicalBrief | null>(null);
  const [briefLoading, setBriefLoading] = React.useState(false);

  const { data, isLoading, error } = useQuery<Workspace>({
    queryKey: ["doctor-workspace"],
    queryFn: async () => {
      const res = await fetch("/api/provider/workspace");
      if (!res.ok) throw new Error("Failed to load workspace");
      return res.json();
    },
    staleTime: 15_000,
  });

  React.useEffect(() => {
    if (!selectedId && data?.patients?.[0]) {
      setSelectedId(data.patients[0].id);
    }
  }, [data, selectedId]);

  const selected = data?.patients.find((p) => p.id === selectedId) || null;

  async function runClinicalBrief(patientId: string) {
    setBriefLoading(true);
    setBrief(null);
    setTab("ai");
    setSelectedId(patientId);
    try {
      const res = await fetch("/api/ai/clinical-brief", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ patientId }),
      });
      const json = await res.json();
      if (!res.ok) throw new Error(json.error || "Brief failed");
      setBrief(json.brief as ClinicalBrief);
      toast.success(
        json.aiConfigured ? "Mistral clinical brief ready" : "Demo brief ready"
      );
    } catch (e) {
      toast.error(e instanceof Error ? e.message : "Brief failed");
    } finally {
      setBriefLoading(false);
    }
  }

  const nav = [
    {
      id: "overview",
      label: "Overview",
      icon: Activity,
      active: tab === "overview",
      onClick: () => setTab("overview"),
    },
    {
      id: "patients",
      label: "Shared patients",
      icon: Users,
      active: tab === "patients",
      onClick: () => setTab("patients"),
    },
    {
      id: "ai",
      label: "AI visit prep",
      icon: Brain,
      active: tab === "ai",
      onClick: () => setTab("ai"),
    },
    {
      id: "activity",
      label: "Activity",
      icon: Clock,
      active: tab === "activity",
      onClick: () => setTab("activity"),
    },
  ];

  if (isLoading) {
    return (
      <DashboardShell
        title={`Dr. ${firstName}`}
        description="Loading your clinical workspace…"
      >
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
          {Array.from({ length: 4 }).map((_, i) => (
            <Skeleton key={i} className="h-28 rounded-2xl" />
          ))}
        </div>
        <Skeleton className="mt-6 h-80 w-full rounded-2xl" />
      </DashboardShell>
    );
  }

  if (error || !data) {
    return (
      <DashboardShell title={`Dr. ${firstName}`} description="Could not load workspace.">
        <Card>
          <CardContent className="py-10 text-center text-sm text-muted-foreground">
            {error instanceof Error ? error.message : "Unknown error"}
          </CardContent>
        </Card>
      </DashboardShell>
    );
  }

  const { stats, patients, recentActivity, doctor } = data;

  return (
    <DashboardShell
      title={`Dr. ${firstName}`}
      description={`${doctor.specialty} · Patient-granted access only · AI co-pilot for visit prep`}
      badge={
        <Badge variant="secondary" className="rounded-full font-medium">
          <Icon icon={Stethoscope} size="sm" className="mr-1" />
          Clinician workspace
        </Badge>
      }
      nav={nav}
    >
      {tab === "overview" && (
        <div className="space-y-6">
          <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
            <StatCard
              label="Shared patients"
              value={String(stats.sharedPatients)}
              hint="With active grants"
              icon={Users}
              accent="text-primary bg-primary/10"
            />
            <StatCard
              label="Accessible records"
              value={String(stats.recordsAccessible)}
              hint="Scoped by patient consent"
              icon={FileStack}
              accent="text-teal-600 bg-teal-500/10 dark:text-teal-300"
            />
            <StatCard
              label="Active grants"
              value={String(stats.activeGrants)}
              hint="Vault + record scopes"
              icon={Activity}
              accent="text-violet-600 bg-violet-500/10 dark:text-violet-300"
            />
            <StatCard
              label="Emergency open"
              value={String(stats.emergencyClaims)}
              hint="Break-glass windows"
              icon={Siren}
              accent="text-rose-600 bg-rose-500/10 dark:text-rose-300"
            />
          </div>

          <div className="grid gap-6 lg:grid-cols-5">
            <Card className="border-border/50 bg-card/70 shadow-soft backdrop-blur-xl lg:col-span-3">
              <CardHeader className="flex flex-row items-center justify-between pb-3">
                <div>
                  <CardTitle className="text-base sm:text-lg">
                    Patients with access
                  </CardTitle>
                  <CardDescription>
                    Live from grants + emergency claims in the seed story
                  </CardDescription>
                </div>
                <Button
                  size="sm"
                  variant="outline"
                  onClick={() => setTab("patients")}
                >
                  View all
                </Button>
              </CardHeader>
              <CardContent className="space-y-2">
                {patients.length === 0 ? (
                  <p className="py-8 text-center text-sm text-muted-foreground">
                    No patients have granted you access yet.
                  </p>
                ) : (
                  patients.slice(0, 5).map((p) => (
                    <button
                      key={p.id}
                      type="button"
                      onClick={() => {
                        setSelectedId(p.id);
                        setTab("patients");
                      }}
                      className="flex w-full items-start gap-3 rounded-2xl border border-border/50 bg-background/50 p-3 text-left transition hover:border-primary/30 hover:bg-primary/[0.03]"
                    >
                      <span className="flex h-11 w-11 shrink-0 items-center justify-center rounded-full bg-gradient-to-br from-primary to-sky-500 text-sm font-bold text-white shadow-soft">
                        {p.name
                          .split(" ")
                          .map((n) => n[0])
                          .join("")
                          .slice(0, 2)}
                      </span>
                      <div className="min-w-0 flex-1">
                        <div className="flex flex-wrap items-center gap-2">
                          <p className="font-semibold">{p.name}</p>
                          {p.emergencyClaim?.active && (
                            <span className="inline-flex items-center gap-1 rounded-full bg-rose-500/15 px-2 py-0.5 text-[10px] font-semibold uppercase tracking-wide text-rose-700 dark:text-rose-300">
                              <Siren className="h-3 w-3" /> ER access
                            </span>
                          )}
                          {p.grants.some((g) => g.scope === "vault" && g.active) && (
                            <span className="rounded-full bg-primary/10 px-2 py-0.5 text-[10px] font-semibold uppercase tracking-wide text-primary">
                              Vault
                            </span>
                          )}
                        </div>
                        <p className="mt-0.5 truncate text-xs text-muted-foreground">
                          {p.records.length} records · {p.insights.length} AI
                          insights
                          {p.lastActivityAt
                            ? ` · ${relTime(p.lastActivityAt)}`
                            : ""}
                        </p>
                      </div>
                      <Button
                        size="sm"
                        variant="secondary"
                        className="shrink-0"
                        onClick={(e) => {
                          e.stopPropagation();
                          void runClinicalBrief(p.id);
                        }}
                      >
                        <Sparkles className="mr-1 h-3.5 w-3.5" />
                        AI
                      </Button>
                    </button>
                  ))
                )}
              </CardContent>
            </Card>

            <Card className="border-border/50 bg-card/70 shadow-soft backdrop-blur-xl lg:col-span-2">
              <CardHeader className="pb-3">
                <CardTitle className="text-base sm:text-lg">
                  Recent activity
                </CardTitle>
                <CardDescription>Grants, views, emergency claims</CardDescription>
              </CardHeader>
              <CardContent>
                <ul className="space-y-3">
                  {recentActivity.slice(0, 7).map((a) => (
                    <li key={a.id} className="flex gap-3">
                      <span
                        className={cn(
                          "mt-0.5 h-2 w-2 shrink-0 rounded-full",
                          a.type === "emergency"
                            ? "bg-rose-500"
                            : a.type === "grant"
                              ? "bg-primary"
                              : "bg-teal-500"
                        )}
                      />
                      <div className="min-w-0">
                        <p className="text-sm font-medium leading-snug">
                          {a.title}
                        </p>
                        <p className="text-xs text-muted-foreground">
                          {relTime(a.createdAt)}
                        </p>
                      </div>
                    </li>
                  ))}
                  {recentActivity.length === 0 && (
                    <p className="text-sm text-muted-foreground">No activity yet.</p>
                  )}
                </ul>
              </CardContent>
            </Card>
          </div>
        </div>
      )}

      {tab === "patients" && (
        <div className="grid gap-6 lg:grid-cols-5">
          <Card className="border-border/50 bg-card/70 lg:col-span-2">
            <CardHeader className="pb-2">
              <CardTitle className="text-base">Patient roster</CardTitle>
              <CardDescription>{patients.length} shared</CardDescription>
            </CardHeader>
            <CardContent className="max-h-[70vh] space-y-2 overflow-y-auto">
              {patients.map((p) => (
                <button
                  key={p.id}
                  type="button"
                  onClick={() => setSelectedId(p.id)}
                  className={cn(
                    "w-full rounded-2xl border p-3 text-left transition",
                    selectedId === p.id
                      ? "border-primary/40 bg-primary/5 shadow-soft"
                      : "border-border/50 hover:bg-muted/40"
                  )}
                >
                  <div className="flex items-center justify-between gap-2">
                    <p className="font-semibold">{p.name}</p>
                    {p.emergencyClaim?.active && (
                      <Siren className="h-4 w-4 text-rose-500" />
                    )}
                  </div>
                  <p className="mt-1 text-xs text-muted-foreground">{p.email}</p>
                  <p className="mt-2 text-xs text-muted-foreground">
                    {p.records.length} records ·{" "}
                    {p.grants.filter((g) => g.active).length} active scopes
                  </p>
                </button>
              ))}
            </CardContent>
          </Card>

          <div className="space-y-4 lg:col-span-3">
            {!selected ? (
              <Card>
                <CardContent className="py-16 text-center text-sm text-muted-foreground">
                  Select a patient to review shared records.
                </CardContent>
              </Card>
            ) : (
              <>
                <Card className="overflow-hidden border-border/50 bg-gradient-to-br from-card via-card to-primary/[0.06]">
                  <CardHeader>
                    <div className="flex flex-wrap items-start justify-between gap-3">
                      <div>
                        <CardTitle className="text-xl">{selected.name}</CardTitle>
                        <CardDescription className="mt-1">
                          {selected.email}
                        </CardDescription>
                        {selected.walletAddress && (
                          <div className="mt-2">
                            <AddressMono
                              value={selected.walletAddress}
                              kind="wallet"
                            />
                          </div>
                        )}
                      </div>
                      <Button
                        onClick={() => void runClinicalBrief(selected.id)}
                        disabled={briefLoading}
                        className="gap-2"
                      >
                        {briefLoading ? (
                          <Loader2 className="h-4 w-4 animate-spin" />
                        ) : (
                          <Sparkles className="h-4 w-4" />
                        )}
                        AI visit prep
                      </Button>
                    </div>
                  </CardHeader>
                  <CardContent className="space-y-3">
                    <div className="flex flex-wrap gap-2">
                      {selected.grants
                        .filter((g) => g.active)
                        .map((g, i) => (
                          <span
                            key={i}
                            className="rounded-full border border-border/60 bg-background/80 px-2.5 py-1 text-xs"
                          >
                            {g.scope === "vault"
                              ? "Vault-wide"
                              : g.scope === "emergency"
                                ? "Emergency"
                                : g.meta || "Record grant"}
                          </span>
                        ))}
                    </div>
                    {selected.emergencyClaim?.active && selected.criticalInfo && (
                      <div className="rounded-2xl border border-rose-500/30 bg-rose-500/10 p-4">
                        <div className="mb-2 flex items-center gap-2 text-sm font-semibold text-rose-700 dark:text-rose-300">
                          <AlertTriangle className="h-4 w-4" />
                          Emergency critical card (time-boxed)
                        </div>
                        <div className="grid gap-2 text-sm sm:grid-cols-2">
                          <p>
                            <span className="text-muted-foreground">Blood:</span>{" "}
                            {selected.criticalInfo.bloodGroup}
                          </p>
                          <p>
                            <span className="text-muted-foreground">Allergies:</span>{" "}
                            {selected.criticalInfo.allergies}
                          </p>
                          <p className="sm:col-span-2">
                            <span className="text-muted-foreground">Conditions:</span>{" "}
                            {selected.criticalInfo.chronicConditions}
                          </p>
                          <p className="sm:col-span-2">
                            <span className="text-muted-foreground">Meds:</span>{" "}
                            {selected.criticalInfo.currentMedications}
                          </p>
                        </div>
                        <p className="mt-2 text-xs text-muted-foreground">
                          Expires {relTime(selected.emergencyClaim.expiresAt)}{" "}
                          (countdown from claim window)
                        </p>
                      </div>
                    )}
                  </CardContent>
                </Card>

                <Card className="border-border/50">
                  <CardHeader className="pb-2">
                    <CardTitle className="text-base">Shared records</CardTitle>
                  </CardHeader>
                  <CardContent className="space-y-2">
                    {selected.records.length === 0 ? (
                      <p className="text-sm text-muted-foreground">
                        No records in current active scope.
                      </p>
                    ) : (
                      selected.records.map((r) => (
                        <div
                          key={r.id}
                          className="rounded-2xl border border-border/50 bg-muted/20 p-3"
                        >
                          <div className="flex flex-wrap items-center gap-2">
                            <span
                              className={cn(
                                "rounded-full px-2 py-0.5 text-[10px] font-semibold uppercase",
                                typeColor(r.type)
                              )}
                            >
                              {r.type}
                            </span>
                            <p className="font-medium">{r.title}</p>
                          </div>
                          {r.summary && (
                            <p className="mt-1 text-xs text-muted-foreground line-clamp-2">
                              {r.summary}
                            </p>
                          )}
                          <p className="mt-1 text-xs text-muted-foreground">
                            {r.facility || "—"} · {relTime(r.createdAt)}
                          </p>
                        </div>
                      ))
                    )}
                  </CardContent>
                </Card>

                {selected.insights.length > 0 && (
                  <Card className="border-border/50">
                    <CardHeader className="pb-2">
                      <CardTitle className="text-base">
                        Patient AI insights
                      </CardTitle>
                      <CardDescription>
                        Educational summaries the patient already generated
                      </CardDescription>
                    </CardHeader>
                    <CardContent className="space-y-3">
                      {selected.insights.map((i) => (
                        <div
                          key={i.id}
                          className="rounded-2xl border border-violet-500/20 bg-violet-500/5 p-3"
                        >
                          <p className="text-sm font-semibold">{i.recordTitle}</p>
                          <p className="mt-1 text-xs text-muted-foreground line-clamp-3">
                            {i.summary}
                          </p>
                          <p className="mt-2 text-[11px] text-muted-foreground">
                            {i.flaggedCount} flags · {i.model}
                          </p>
                        </div>
                      ))}
                    </CardContent>
                  </Card>
                )}
              </>
            )}
          </div>
        </div>
      )}

      {tab === "ai" && (
        <div className="space-y-4">
          <AiDisclaimer />
          <div className="grid gap-6 lg:grid-cols-5">
            <Card className="border-border/50 lg:col-span-2">
              <CardHeader>
                <CardTitle className="text-base">Choose patient</CardTitle>
                <CardDescription>
                  Mistral generates a clinician visit-prep brief from shared
                  metadata + insights
                </CardDescription>
              </CardHeader>
              <CardContent className="space-y-2">
                {patients.map((p) => (
                  <Button
                    key={p.id}
                    variant={selectedId === p.id ? "default" : "outline"}
                    className="h-auto w-full justify-start py-3"
                    disabled={briefLoading}
                    onClick={() => void runClinicalBrief(p.id)}
                  >
                    <span className="text-left">
                      <span className="block font-semibold">{p.name}</span>
                      <span className="block text-xs opacity-80">
                        {p.records.length} records
                      </span>
                    </span>
                  </Button>
                ))}
              </CardContent>
            </Card>

            <Card className="border-border/50 bg-card/80 lg:col-span-3">
              <CardHeader>
                <CardTitle className="flex items-center gap-2 text-base">
                  <Brain className="h-5 w-5 text-violet-500" />
                  Clinical visit prep
                </CardTitle>
              </CardHeader>
              <CardContent>
                {briefLoading && (
                  <div className="flex flex-col items-center py-16">
                    <Loader2 className="h-8 w-8 animate-spin text-primary" />
                    <p className="mt-3 text-sm text-muted-foreground">
                      Mistral is drafting the brief…
                    </p>
                  </div>
                )}
                {!briefLoading && !brief && (
                  <p className="py-12 text-center text-sm text-muted-foreground">
                    Select a patient to generate an AI visit-prep brief.
                  </p>
                )}
                {!briefLoading && brief && (
                  <div className="space-y-5">
                    <div>
                      <h3 className="text-lg font-semibold">{brief.headline}</h3>
                      <div className="mt-2 text-muted-foreground">
                        <MarkdownContent content={brief.patientSnapshot} />
                      </div>
                    </div>
                    <BriefList title="Priorities" items={brief.priorities} />
                    <BriefList
                      title="Red flags / allergies context"
                      items={brief.redFlags}
                      danger
                    />
                    <BriefList
                      title="Suggested questions"
                      items={brief.suggestedQuestions}
                    />
                    <div className="rounded-2xl border border-border/60 bg-muted/30 p-3 text-sm">
                      <p className="font-medium">Handoff notes</p>
                      <div className="mt-1 text-muted-foreground">
                        <MarkdownContent content={brief.handoffNotes} compact />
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
        </div>
      )}

      {tab === "activity" && (
        <Card className="border-border/50">
          <CardHeader>
            <CardTitle className="text-base">Audit trail (provider view)</CardTitle>
            <CardDescription>
              Off-chain mirror of grants, views, and emergency claims involving
              your wallet
            </CardDescription>
          </CardHeader>
          <CardContent>
            <div className="divide-y divide-border/60">
              {recentActivity.map((a) => (
                <div
                  key={a.id}
                  className="flex flex-col gap-1 py-3 sm:flex-row sm:items-center sm:justify-between"
                >
                  <div>
                    <p className="text-sm font-medium">{a.title}</p>
                    <p className="font-mono text-xs text-muted-foreground">
                      {a.meta}
                    </p>
                  </div>
                  <div className="flex items-center gap-2">
                    <Badge variant="outline" className="capitalize">
                      {a.type}
                    </Badge>
                    <span className="text-xs text-muted-foreground">
                      {relTime(a.createdAt)}
                    </span>
                  </div>
                </div>
              ))}
            </div>
          </CardContent>
        </Card>
      )}
    </DashboardShell>
  );
}

function StatCard({
  label,
  value,
  hint,
  icon: StatIcon,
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
          <StatIcon className="h-5 w-5" />
        </span>
      </CardHeader>
      <CardContent>
        <p className="text-2xl font-bold tracking-tight sm:text-3xl">{value}</p>
        <p className="mt-1 text-xs text-muted-foreground">{hint}</p>
      </CardContent>
    </Card>
  );
}

function BriefList({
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
