"use client";

import { Building2, Calendar, FileText, UserRound } from "lucide-react";

import { RecordAiInsightTab } from "@/components/ai/record-ai-insight-tab";
import { RecordTypeIcon } from "@/components/patient/records/record-type-icon";
import { SecureViewer } from "@/components/patient/records/secure-viewer";
import { Badge } from "@/components/ui/badge";
import {
  Sheet,
  SheetContent,
  SheetDescription,
  SheetHeader,
  SheetTitle,
} from "@/components/ui/sheet";
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs";
import {
  formatFileSize,
  RECORD_TYPE_LABELS,
} from "@/lib/mock/patient-data";
import { usePatientRecordsStore } from "@/store/patient-records";

export function RecordDetailSheet() {
  const { records, selectedId, setSelectedId } = usePatientRecordsStore();
  const record = records.find((r) => r.id === selectedId) ?? null;
  const open = !!record;

  return (
    <Sheet
      open={open}
      onOpenChange={(next) => {
        if (!next) setSelectedId(null);
      }}
    >
      <SheetContent className="flex w-full flex-col overflow-y-auto sm:max-w-lg">
        {record && (
          <>
            <SheetHeader className="space-y-3 text-left">
              <div className="flex items-start gap-3 pr-6">
                <RecordTypeIcon type={record.type} size="lg" />
                <div className="min-w-0">
                  <SheetTitle className="text-xl leading-snug">
                    {record.title}
                  </SheetTitle>
                  <SheetDescription className="mt-1">
                    {RECORD_TYPE_LABELS[record.type]}
                    {record.ipfsCid ? " · encrypted on IPFS" : ""}
                  </SheetDescription>
                </div>
              </div>
              <div className="flex flex-wrap gap-2">
                <Badge variant="secondary">
                  {RECORD_TYPE_LABELS[record.type]}
                </Badge>
                {(record.status === "pending" ||
                  record.status === "pending_chain") && (
                  <Badge variant="warning">Pending chain</Badge>
                )}
                {(record.status === "ready" ||
                  record.status === "confirmed") && (
                  <Badge variant="success">Secured</Badge>
                )}
                {record.status === "failed" && (
                  <Badge variant="destructive">Failed</Badge>
                )}
              </div>
            </SheetHeader>

            <Tabs defaultValue="document" className="mt-6">
              <TabsList className="grid w-full grid-cols-2">
                <TabsTrigger value="document">Document</TabsTrigger>
                <TabsTrigger value="ai">AI Insight</TabsTrigger>
              </TabsList>

              <TabsContent value="document" className="space-y-4">
                <div className="space-y-4 text-sm">
                  <MetaRow
                    icon={Calendar}
                    label="Date"
                    value={new Date(
                      record.date + "T12:00:00"
                    ).toLocaleDateString("en-US", {
                      weekday: "short",
                      month: "long",
                      day: "numeric",
                      year: "numeric",
                    })}
                  />
                  <MetaRow
                    icon={Building2}
                    label="Facility"
                    value={record.facility}
                  />
                  {record.provider && (
                    <MetaRow
                      icon={UserRound}
                      label="Provider"
                      value={record.provider}
                    />
                  )}
                  {record.fileName && (
                    <MetaRow
                      icon={FileText}
                      label="File"
                      value={`${record.fileName}${
                        record.fileSize
                          ? ` · ${formatFileSize(record.fileSize)}`
                          : ""
                      }`}
                    />
                  )}
                </div>

                {record.summary && (
                  <div className="rounded-2xl border border-border/60 bg-muted/40 p-4">
                    <p className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                      Summary
                    </p>
                    <p className="mt-2 text-sm leading-relaxed text-foreground">
                      {record.summary}
                    </p>
                  </div>
                )}

                <SecureViewer record={record} />
              </TabsContent>

              <TabsContent value="ai">
                <RecordAiInsightTab record={record} />
              </TabsContent>
            </Tabs>
          </>
        )}
      </SheetContent>
    </Sheet>
  );
}

function MetaRow({
  icon: Icon,
  label,
  value,
}: {
  icon: React.ComponentType<{ className?: string }>;
  label: string;
  value: string;
}) {
  return (
    <div className="flex gap-3">
      <span className="mt-0.5 flex h-8 w-8 shrink-0 items-center justify-center rounded-soft bg-muted text-muted-foreground">
        <Icon className="h-4 w-4" />
      </span>
      <div className="min-w-0">
        <p className="text-xs text-muted-foreground">{label}</p>
        <p className="break-words font-medium text-foreground">{value}</p>
      </div>
    </div>
  );
}
