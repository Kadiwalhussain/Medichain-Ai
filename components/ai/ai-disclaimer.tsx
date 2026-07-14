"use client";

import { AlertTriangle } from "lucide-react";

import { cn } from "@/lib/utils";

const DISCLAIMER =
  "This is an AI-generated summary for educational purposes only and does not replace professional medical advice.";

/**
 * Non-dismissible medical AI disclaimer — always visible wherever AI content appears.
 * Not a one-time toast; re-renders on every AI-related view.
 */
export function AiDisclaimer({
  className,
  compact,
}: {
  className?: string;
  compact?: boolean;
}) {
  return (
    <div
      role="note"
      aria-label="Medical AI disclaimer"
      className={cn(
        "flex gap-2.5 rounded-soft border border-amber-500/40 bg-amber-500/10 text-amber-950 dark:text-amber-100",
        compact ? "px-3 py-2" : "px-3.5 py-3",
        className
      )}
    >
      <AlertTriangle
        className={cn(
          "shrink-0 text-amber-600 dark:text-amber-400",
          compact ? "mt-0.5 h-3.5 w-3.5" : "mt-0.5 h-4 w-4"
        )}
        aria-hidden
      />
      <p
        className={cn(
          "font-medium leading-snug",
          compact ? "text-[11px]" : "text-xs sm:text-sm"
        )}
      >
        {DISCLAIMER}
      </p>
    </div>
  );
}

export { DISCLAIMER as AI_DISCLAIMER_TEXT };
