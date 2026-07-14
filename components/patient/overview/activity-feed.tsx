"use client";

import {
  Brain,
  FileUp,
  KeyRound,
  Siren,
  Stethoscope,
  type LucideIcon,
} from "lucide-react";

import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import {
  formatRelativeTime,
  mockActivities,
} from "@/lib/mock/patient-data";
import type { ActivityItem } from "@/types/patient";
import { cn } from "@/lib/utils";

const iconMap: Record<
  ActivityItem["type"],
  { Icon: LucideIcon; className: string }
> = {
  access: {
    Icon: Stethoscope,
    className: "bg-primary/10 text-primary",
  },
  upload: {
    Icon: FileUp,
    className: "bg-teal-500/10 text-teal-600 dark:text-teal-300",
  },
  permission: {
    Icon: KeyRound,
    className: "bg-amber-500/10 text-amber-700 dark:text-amber-300",
  },
  ai: {
    Icon: Brain,
    className: "bg-violet-500/10 text-violet-600 dark:text-violet-300",
  },
  emergency: {
    Icon: Siren,
    className: "bg-accent/10 text-accent",
  },
  system: {
    Icon: FileUp,
    className: "bg-muted text-muted-foreground",
  },
};

export function ActivityFeed() {
  return (
    <Card className="h-full border-border/50 bg-card/60 shadow-soft backdrop-blur-xl">
      <CardHeader className="pb-3">
        <CardTitle className="text-base sm:text-lg">Recent activity</CardTitle>
        <p className="text-sm text-muted-foreground">
          Mock feed — real events will stream from chain + app logs later
        </p>
      </CardHeader>
      <CardContent>
        <ul className="space-y-1">
          {mockActivities.map((item, index) => {
            const { Icon, className } = iconMap[item.type];
            return (
              <li
                key={`${item.id}-${index}`}
                className="flex gap-3 rounded-soft px-1 py-2.5 transition-colors hover:bg-muted/40"
              >
                <span
                  className={cn(
                    "flex h-10 w-10 shrink-0 items-center justify-center rounded-soft",
                    className
                  )}
                >
                  <Icon className="h-4 w-4" />
                </span>
                <div className="min-w-0 flex-1">
                  <p className="text-sm font-medium leading-snug">
                    {item.title}
                  </p>
                  <p className="mt-0.5 text-xs text-muted-foreground line-clamp-2">
                    {item.description}
                  </p>
                  <p className="mt-1 text-xs text-muted-foreground/80">
                    {formatRelativeTime(item.timestamp)}
                  </p>
                </div>
              </li>
            );
          })}
        </ul>
      </CardContent>
    </Card>
  );
}
