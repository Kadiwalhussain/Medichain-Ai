"use client";

import { Building2, Clock } from "lucide-react";

import { RecordTypeIcon } from "@/components/patient/records/record-type-icon";
import { Badge } from "@/components/ui/badge";
import { Card, CardContent } from "@/components/ui/card";
import { RECORD_TYPE_LABELS } from "@/lib/mock/patient-data";
import type { MedicalRecord } from "@/types/patient";
import { cn } from "@/lib/utils";

export function RecordCard({
  record,
  viewMode,
  onClick,
}: {
  record: MedicalRecord;
  viewMode: "grid" | "list";
  onClick: () => void;
}) {
  const dateLabel = new Date(record.date + "T12:00:00").toLocaleDateString(
    "en-US",
    { month: "short", day: "numeric", year: "numeric" }
  );

  if (viewMode === "list") {
    return (
      <button
        type="button"
        onClick={onClick}
        className="w-full text-left"
      >
        <Card
          className={cn(
            "border-border/50 bg-card/60 shadow-soft backdrop-blur-sm transition-all hover:-translate-y-0.5 hover:border-primary/25 hover:shadow-soft-lg",
            (record.status === "pending" ||
            record.status === "pending_chain") &&
            "border-dashed border-amber-500/40"
          )}
        >
          <CardContent className="flex flex-col gap-3 p-4 sm:flex-row sm:items-center sm:gap-4">
            <RecordTypeIcon type={record.type} />
            <div className="min-w-0 flex-1">
              <div className="flex flex-wrap items-center gap-2">
                <p className="truncate font-semibold text-foreground">
                  {record.title}
                </p>
                {(record.status === "pending" ||
                  record.status === "pending_chain") && (
                  <Badge variant="warning">Pending chain</Badge>
                )}
              </div>
              <p className="mt-0.5 text-xs text-muted-foreground">
                {RECORD_TYPE_LABELS[record.type]} · {dateLabel}
              </p>
            </div>
            <div className="flex items-center gap-1.5 text-xs text-muted-foreground sm:max-w-[12rem] sm:text-right">
              <Building2 className="h-3.5 w-3.5 shrink-0" />
              <span className="truncate">{record.facility}</span>
            </div>
          </CardContent>
        </Card>
      </button>
    );
  }

  return (
    <button type="button" onClick={onClick} className="h-full w-full text-left">
      <Card
        className={cn(
          "h-full border-border/50 bg-card/60 shadow-soft backdrop-blur-xl transition-all hover:-translate-y-1 hover:border-primary/25 hover:shadow-soft-lg",
          (record.status === "pending" ||
            record.status === "pending_chain") &&
            "border-dashed border-amber-500/40"
        )}
      >
        <CardContent className="flex h-full flex-col gap-4 p-5">
          <div className="flex items-start justify-between gap-3">
            <RecordTypeIcon type={record.type} />
            {record.status === "pending" ||
            record.status === "pending_chain" ? (
              <Badge variant="warning" className="gap-1">
                <Clock className="h-3 w-3" />
                Pending
              </Badge>
            ) : record.status === "failed" ? (
              <Badge variant="destructive">Failed</Badge>
            ) : (
              <Badge variant="secondary">
                {RECORD_TYPE_LABELS[record.type]}
              </Badge>
            )}
          </div>
          <div className="min-w-0 flex-1">
            <h3 className="line-clamp-2 font-semibold leading-snug text-foreground">
              {record.title}
            </h3>
            <p className="mt-2 text-xs text-muted-foreground">{dateLabel}</p>
          </div>
          <div className="flex items-center gap-1.5 border-t border-border/50 pt-3 text-xs text-muted-foreground">
            <Building2 className="h-3.5 w-3.5 shrink-0" />
            <span className="truncate">{record.facility}</span>
          </div>
        </CardContent>
      </Card>
    </button>
  );
}
