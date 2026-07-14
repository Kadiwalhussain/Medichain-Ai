"use client";

import {
  Brain,
  FileStack,
  KeyRound,
  ShieldCheck,
  Siren,
} from "lucide-react";

import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { mockPatientSummary } from "@/lib/mock/patient-data";
import { cn } from "@/lib/utils";

const cards = [
  {
    key: "records",
    label: "Total records",
    getValue: () => String(mockPatientSummary.totalRecords),
    hint: "Encrypted vault items",
    icon: FileStack,
    accent: "text-primary bg-primary/10",
  },
  {
    key: "perms",
    label: "Active permissions",
    getValue: () => String(mockPatientSummary.activePermissions),
    hint: "Providers with access",
    icon: KeyRound,
    accent: "text-teal-600 bg-teal-500/10 dark:text-teal-300",
  },
  {
    key: "ai",
    label: "Last AI insight",
    getValue: () => mockPatientSummary.lastAiInsight,
    hint: "Mistral summary",
    icon: Brain,
    accent: "text-violet-600 bg-violet-500/10 dark:text-violet-300",
    compact: true,
  },
  {
    key: "emergency",
    label: "Emergency card",
    getValue: () =>
      mockPatientSummary.emergencyCardActive ? "Active" : "Inactive",
    hint: mockPatientSummary.emergencyCardActive
      ? "ICE access ready"
      : "Set up emergency access",
    icon: Siren,
    accent: mockPatientSummary.emergencyCardActive
      ? "text-accent bg-accent/10"
      : "text-muted-foreground bg-muted",
  },
] as const;

export function SummaryCards() {
  return (
    <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
      {cards.map((card) => {
        const Icon = card.icon;
        const value = card.getValue();
        return (
          <Card
            key={card.key}
            className="border-border/50 bg-card/60 shadow-soft backdrop-blur-xl transition-all hover:-translate-y-0.5 hover:shadow-soft-lg"
          >
            <CardHeader className="flex flex-row items-start justify-between space-y-0 pb-2">
              <CardTitle className="text-sm font-medium text-muted-foreground">
                {card.label}
              </CardTitle>
              <span
                className={cn(
                  "flex h-10 w-10 items-center justify-center rounded-soft",
                  card.accent
                )}
              >
                <Icon className="h-5 w-5" />
              </span>
            </CardHeader>
            <CardContent>
              <p
                className={cn(
                  "font-bold tracking-tight text-foreground",
                  "compact" in card && card.compact
                    ? "text-sm leading-snug sm:text-base"
                    : "text-2xl sm:text-3xl"
                )}
              >
                {value}
              </p>
              <p className="mt-1 flex items-center gap-1 text-xs text-muted-foreground">
                {card.key === "emergency" &&
                  mockPatientSummary.emergencyCardActive && (
                    <ShieldCheck className="h-3.5 w-3.5 text-accent" />
                  )}
                {card.hint}
              </p>
            </CardContent>
          </Card>
        );
      })}
    </div>
  );
}
