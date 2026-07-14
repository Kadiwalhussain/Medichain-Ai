"use client";

import { useQuery, useQueryClient } from "@tanstack/react-query";

import { mapApiRecord } from "@/hooks/use-secure-upload";
import type { MedicalRecord } from "@/types/patient";

export const recordsQueryKey = ["records"] as const;

async function fetchRecords(): Promise<MedicalRecord[]> {
  const res = await fetch("/api/records");
  if (!res.ok) {
    if (res.status === 401) return [];
    throw new Error("Failed to load records");
  }
  const data = await res.json();
  return (data.records || []).map(
    (r: Parameters<typeof mapApiRecord>[0]) => mapApiRecord(r)
  );
}

/** Cached records list — shared across overview, records page, etc. */
export function useRecordsQuery() {
  return useQuery({
    queryKey: recordsQueryKey,
    queryFn: fetchRecords,
    staleTime: 30_000,
  });
}

export function useInvalidateRecords() {
  const qc = useQueryClient();
  return () => qc.invalidateQueries({ queryKey: recordsQueryKey });
}

export function usePrefetchRecords() {
  const qc = useQueryClient();
  return () => {
    void qc.prefetchQuery({
      queryKey: recordsQueryKey,
      queryFn: fetchRecords,
      staleTime: 30_000,
    });
  };
}
