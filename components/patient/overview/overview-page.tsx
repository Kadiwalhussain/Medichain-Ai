"use client";

import { useSession } from "next-auth/react";

import { ActivityFeed } from "@/components/patient/overview/activity-feed";
import { HealthChart } from "@/components/patient/overview/health-chart";
import { SummaryCards } from "@/components/patient/overview/summary-cards";

export function OverviewPage() {
  const { data: session } = useSession();
  const first = session?.user?.name?.split(" ")[0] ?? "there";

  return (
    <div className="space-y-6">
      <div>
        <h2 className="text-2xl font-bold tracking-tight sm:text-3xl">
          Welcome back, {first}
        </h2>
        <p className="mt-1 text-sm text-muted-foreground sm:text-base">
          Your patient-owned vault at a glance — records, permissions, and
          insights.
        </p>
      </div>

      <SummaryCards />

      <div className="grid gap-6 lg:grid-cols-5">
        <div className="lg:col-span-3">
          <HealthChart />
        </div>
        <div className="lg:col-span-2">
          <ActivityFeed />
        </div>
      </div>
    </div>
  );
}
