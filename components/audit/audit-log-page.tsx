"use client";

import * as React from "react";
import { ExternalLink, Filter, Search } from "lucide-react";

import { EmptyAuditArt } from "@/components/illustrations/empty-audit-art";
import { AddressMono } from "@/components/shared/address-mono";
import { EmptyState } from "@/components/shared/empty-state";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Badge } from "@/components/ui/badge";
import { cn } from "@/lib/utils";

type AuditRow = {
  id: string;
  source: "db" | "chain";
  eventType: string;
  actorWallet: string;
  provider: string | null;
  recordId: string | null;
  txHash: string | null;
  chainId: number | null;
  timestamp: string;
  explorerUrl: string | null;
  meta: string | null;
};

const EVENT_TYPES = [
  "all",
  "upload",
  "grant",
  "revoke",
  "emergency",
  "view",
  "critical_update",
] as const;

export function AuditLogPage() {
  const [events, setEvents] = React.useState<AuditRow[]>([]);
  const [loading, setLoading] = React.useState(true);
  const [eventType, setEventType] = React.useState<string>("all");
  const [provider, setProvider] = React.useState("");
  const [from, setFrom] = React.useState("");
  const [to, setTo] = React.useState("");
  const [q, setQ] = React.useState("");

  const load = React.useCallback(async () => {
    setLoading(true);
    try {
      const params = new URLSearchParams();
      if (eventType !== "all") params.set("eventType", eventType);
      if (provider) params.set("provider", provider);
      if (from) params.set("from", from);
      if (to) params.set("to", to);
      if (q) params.set("q", q);
      const res = await fetch(`/api/audit?${params.toString()}`);
      const data = await res.json();
      if (res.ok) setEvents(data.events || []);
      else setEvents([]);
    } finally {
      setLoading(false);
    }
  }, [eventType, provider, from, to, q]);

  React.useEffect(() => {
    void load();
  }, [load]);

  return (
    <div className="space-y-6">
      <div>
        <h2 className="font-display text-2xl font-bold sm:text-3xl">
          Audit log
        </h2>
        <p className="mt-1 max-w-prose text-sm text-muted-foreground">
          Searchable trail of uploads, grants, revokes, emergency access, and
          more — off-chain mirror plus on-chain AuditLog when deployed.
        </p>
      </div>

      <Card className="border-border/50 bg-card/60 shadow-soft">
        <CardHeader className="pb-3">
          <CardTitle className="inline-flex items-center gap-2 text-base">
            <Icon icon={Filter} size="sm" />
            Filters
          </CardTitle>
          <CardDescription className="text-xs">
            Event type, provider wallet, date range, free text
          </CardDescription>
        </CardHeader>
        <CardContent className="space-y-4">
          <div className="flex flex-wrap gap-2">
            {EVENT_TYPES.map((t) => (
              <button
                key={t}
                type="button"
                onClick={() => setEventType(t)}
                className={cn(
                  "rounded-pill border px-3 py-1 text-xs font-medium transition-colors",
                  eventType === t
                    ? "border-primary bg-primary/10 text-primary"
                    : "border-border/70 text-muted-foreground hover:border-primary/40"
                )}
              >
                {t === "all" ? "All types" : t}
              </button>
            ))}
          </div>
          <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
            <div className="space-y-1.5 sm:col-span-2 lg:col-span-1">
              <Label htmlFor="audit-q" className="text-xs">
                Search
              </Label>
              <div className="relative">
                <span className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-muted-foreground">
                  <Icon icon={Search} size="sm" />
                </span>
                <Input
                  id="audit-q"
                  value={q}
                  onChange={(e) => setQ(e.target.value)}
                  placeholder="wallet, tx, record…"
                  className="pl-9"
                />
              </div>
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="audit-provider" className="text-xs">
                Provider
              </Label>
              <Input
                id="audit-provider"
                value={provider}
                onChange={(e) => setProvider(e.target.value)}
                placeholder="0x…"
                className="font-mono text-xs"
              />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="audit-from" className="text-xs">
                From
              </Label>
              <Input
                id="audit-from"
                type="date"
                value={from}
                onChange={(e) => setFrom(e.target.value)}
              />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="audit-to" className="text-xs">
                To
              </Label>
              <Input
                id="audit-to"
                type="date"
                value={to}
                onChange={(e) => setTo(e.target.value)}
              />
            </div>
          </div>
          <Button
            type="button"
            variant="outline"
            size="sm"
            onClick={() => void load()}
            className="active:scale-[0.98]"
          >
            Refresh
          </Button>
        </CardContent>
      </Card>

      {loading ? (
        <div className="space-y-3">
          {Array.from({ length: 5 }).map((_, i) => (
            <div
              key={i}
              className="h-20 animate-pulse rounded-2xl bg-muted"
            />
          ))}
        </div>
      ) : events.length === 0 ? (
        <EmptyState
          title="No audit events yet"
          description="Upload records, grant access, or trigger emergency access to populate this log."
          illustration={
            <EmptyAuditArt className="mx-auto h-auto w-full text-foreground" />
          }
        />
      ) : (
        <ul className="space-y-3">
          {events.map((e) => (
            <li key={e.id}>
              <Card className="border-border/50 bg-card/70 shadow-soft transition-transform hover:-translate-y-0.5">
                <CardContent className="flex flex-col gap-3 p-4 sm:flex-row sm:items-center sm:justify-between">
                  <div className="min-w-0 space-y-2">
                    <div className="flex flex-wrap items-center gap-2">
                      <Badge
                        variant={
                          e.eventType === "emergency"
                            ? "destructive"
                            : e.eventType === "grant"
                              ? "success"
                              : "secondary"
                        }
                      >
                        {e.eventType}
                      </Badge>
                      <Badge variant="outline">{e.source}</Badge>
                      <span className="text-xs text-muted-foreground">
                        {new Date(e.timestamp).toLocaleString()}
                      </span>
                    </div>
                    <div className="flex flex-wrap items-center gap-2 text-xs text-muted-foreground">
                      <span>actor</span>
                      <AddressMono value={e.actorWallet} kind="wallet" />
                    </div>
                    {e.provider && (
                      <div className="flex flex-wrap items-center gap-2 text-xs text-muted-foreground">
                        <span>provider</span>
                        <AddressMono value={e.provider} kind="wallet" />
                      </div>
                    )}
                    {e.recordId && (
                      <div className="flex flex-wrap items-center gap-2 text-xs text-muted-foreground">
                        <span>record</span>
                        <AddressMono value={e.recordId} kind="hash" />
                      </div>
                    )}
                  </div>
                  {e.txHash && e.explorerUrl ? (
                    <Button
                      asChild
                      variant="outline"
                      size="sm"
                      className="inline-flex shrink-0 items-center gap-2"
                    >
                      <a
                        href={e.explorerUrl}
                        target="_blank"
                        rel="noreferrer"
                        aria-label="View transaction on explorer"
                      >
                        <Icon icon={ExternalLink} size="sm" />
                        Explorer
                      </a>
                    </Button>
                  ) : e.txHash ? (
                    <AddressMono value={e.txHash} kind="tx" />
                  ) : (
                    <span className="text-xs text-muted-foreground">
                      No tx hash
                    </span>
                  )}
                </CardContent>
              </Card>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
