"use client";

import Link from "next/link";
import {
  ArrowLeft,
  Construction,
  KeyRound,
  Siren,
  Brain,
  ScrollText,
  type LucideIcon,
} from "lucide-react";

import { Button } from "@/components/ui/button";
import { Card, CardContent } from "@/components/ui/card";
import { Icon } from "@/components/ui/icon";

/** String keys only — never pass Lucide components from Server Components */
export type PlaceholderIconName =
  | "construction"
  | "key"
  | "siren"
  | "brain"
  | "scroll";

const ICONS: Record<PlaceholderIconName, LucideIcon> = {
  construction: Construction,
  key: KeyRound,
  siren: Siren,
  brain: Brain,
  scroll: ScrollText,
};

export function PlaceholderPage({
  title,
  description,
  iconName = "construction",
}: {
  title: string;
  description: string;
  iconName?: PlaceholderIconName;
}) {
  const LucideIconComp = ICONS[iconName] ?? Construction;

  return (
    <div className="space-y-6">
      <div>
        <h2 className="font-display text-2xl font-bold tracking-tight sm:text-3xl">
          {title}
        </h2>
        <p className="mt-1 max-w-prose text-sm text-muted-foreground">
          {description}
        </p>
      </div>

      <Card className="border-dashed border-primary/25 bg-card/50 shadow-soft backdrop-blur-xl">
        <CardContent className="flex flex-col items-center px-6 py-16 text-center">
          <span className="inline-flex h-14 w-14 items-center justify-center rounded-2xl bg-gradient-medical text-white shadow-glow-primary">
            <Icon icon={LucideIconComp} size="lg" />
          </span>
          <p className="mt-5 text-lg font-semibold">Coming soon</p>
          <p className="mt-2 max-w-prose-sm text-sm text-muted-foreground">
            This section is scaffolded in the patient shell. Full functionality
            is wired where available (records, AI, emergency, audit).
          </p>
          <Button asChild variant="outline" className="mt-6">
            <Link
              href="/dashboard"
              className="inline-flex items-center gap-2"
            >
              <Icon icon={ArrowLeft} size="sm" />
              Back to overview
            </Link>
          </Button>
        </CardContent>
      </Card>
    </div>
  );
}
