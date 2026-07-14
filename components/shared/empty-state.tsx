"use client";

import type { LucideIcon } from "lucide-react";
import { Inbox } from "lucide-react";

import { Icon } from "@/components/ui/icon";
import { cn } from "@/lib/utils";

export function EmptyState({
  title,
  description,
  icon: LucideIconComp = Inbox,
  illustration,
  action,
  className,
}: {
  title: string;
  description?: string;
  icon?: LucideIcon;
  /** Optional custom SVG illustration (preferred over icon alone) */
  illustration?: React.ReactNode;
  action?: React.ReactNode;
  className?: string;
}) {
  return (
    <div
      className={cn(
        "flex flex-col items-center justify-center rounded-2xl border border-dashed border-border/80 bg-card/40 px-6 py-12 text-center shadow-soft",
        className
      )}
    >
      {illustration ? (
        <div className="mb-2 w-full max-w-[200px]">{illustration}</div>
      ) : (
        <span className="inline-flex h-12 w-12 items-center justify-center rounded-2xl bg-muted text-muted-foreground">
          <Icon icon={LucideIconComp} size="lg" />
        </span>
      )}
      <p className="mt-4 text-sm font-semibold text-foreground">{title}</p>
      {description && (
        <p className="mx-auto mt-1 max-w-prose-sm text-xs leading-relaxed text-muted-foreground">
          {description}
        </p>
      )}
      {action && <div className="mt-4">{action}</div>}
    </div>
  );
}
