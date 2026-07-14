"use client";

import { useQuery, useQueryClient } from "@tanstack/react-query";

export const insightsQueryKey = ["insights"] as const;

async function fetchInsights() {
  const res = await fetch("/api/ai/insights");
  if (!res.ok) {
    if (res.status === 401) return [];
    throw new Error("Failed to load insights");
  }
  const data = await res.json();
  return data.insights || data || [];
}

export function useInsightsQuery() {
  return useQuery({
    queryKey: insightsQueryKey,
    queryFn: fetchInsights,
    staleTime: 20_000,
  });
}

export function useInvalidateInsights() {
  const qc = useQueryClient();
  return () => qc.invalidateQueries({ queryKey: insightsQueryKey });
}

export function usePrefetchInsights() {
  const qc = useQueryClient();
  return () => {
    void qc.prefetchQuery({
      queryKey: insightsQueryKey,
      queryFn: fetchInsights,
      staleTime: 20_000,
    });
  };
}
