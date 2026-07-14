"use client";

import { useEffect, useMemo } from "react";
import { Upload } from "lucide-react";

import { EmptyRecordsArt } from "@/components/illustrations/empty-records-art";
import { RecordCard } from "@/components/patient/records/record-card";
import { RecordDetailSheet } from "@/components/patient/records/record-detail-sheet";
import { RecordFilters } from "@/components/patient/records/record-filters";
import { UploadDialog } from "@/components/patient/records/upload-dialog";
import { EmptyState } from "@/components/shared/empty-state";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { Skeleton } from "@/components/ui/skeleton";
import { useRecordsQuery } from "@/hooks/use-records";
import { usePatientRecordsStore } from "@/store/patient-records";
import { cn } from "@/lib/utils";

export function RecordsPage() {
  const { data: remoteRecords, isLoading } = useRecordsQuery();
  const records = usePatientRecordsStore((s) => s.records);
  const setRecords = usePatientRecordsStore((s) => s.setRecords);
  const search = usePatientRecordsStore((s) => s.search);
  const typeFilter = usePatientRecordsStore((s) => s.typeFilter);
  const dateFrom = usePatientRecordsStore((s) => s.dateFrom);
  const dateTo = usePatientRecordsStore((s) => s.dateTo);
  const viewMode = usePatientRecordsStore((s) => s.viewMode);
  const setSelectedId = usePatientRecordsStore((s) => s.setSelectedId);
  const setUploadOpen = usePatientRecordsStore((s) => s.setUploadOpen);
  const getFiltered = usePatientRecordsStore((s) => s.getFiltered);

  // Sync React Query cache → local filter store (keeps existing filters UX)
  useEffect(() => {
    if (remoteRecords) setRecords(remoteRecords);
  }, [remoteRecords, setRecords]);

  const list = useMemo(() => {
    void search;
    void typeFilter;
    void dateFrom;
    void dateTo;
    void records;
    return getFiltered();
  }, [search, typeFilter, dateFrom, dateTo, records, getFiltered]);

  // Show skeletons only on first load without cached data
  const loading = isLoading && records.length === 0;

  return (
    <div className="space-y-6">
      <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
        <div>
          <h2 className="font-display text-2xl font-bold sm:text-3xl">
            My records
          </h2>
          <p className="mt-1 max-w-prose text-sm text-muted-foreground">
            Encrypted client-side, pinned to IPFS, indexed on-chain by CID hash.
          </p>
        </div>
        <Button
          onClick={() => setUploadOpen(true)}
          className="inline-flex shrink-0 items-center gap-2"
        >
          <Icon icon={Upload} size="sm" />
          Upload record
        </Button>
      </div>

      <RecordFilters />

      {loading ? (
        <div
          className={cn(
            viewMode === "grid"
              ? "grid gap-4 sm:grid-cols-2 xl:grid-cols-3"
              : "space-y-3"
          )}
        >
          {Array.from({ length: 6 }).map((_, i) => (
            <Skeleton
              key={i}
              className={
                viewMode === "grid"
                  ? "h-44 w-full rounded-2xl"
                  : "h-20 w-full rounded-2xl"
              }
            />
          ))}
        </div>
      ) : list.length === 0 ? (
        <EmptyState
          title="No records yet"
          description="Upload a file to encrypt it, pin the ciphertext to IPFS, and write the CID hash on-chain."
          illustration={
            <EmptyRecordsArt className="mx-auto h-auto w-full text-foreground" />
          }
          action={
            <Button
              onClick={() => setUploadOpen(true)}
              className="inline-flex items-center gap-2"
            >
              <Icon icon={Upload} size="sm" />
              Upload record
            </Button>
          }
        />
      ) : (
        <div
          className={cn(
            viewMode === "grid"
              ? "grid gap-4 sm:grid-cols-2 xl:grid-cols-3"
              : "space-y-3"
          )}
        >
          {list.map((record) => (
            <RecordCard
              key={record.id}
              record={record}
              viewMode={viewMode}
              onClick={() => setSelectedId(record.id)}
            />
          ))}
        </div>
      )}

      <RecordDetailSheet />
      <UploadDialog />
    </div>
  );
}
