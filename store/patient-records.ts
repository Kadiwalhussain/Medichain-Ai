"use client";

import { create } from "zustand";

import type { MedicalRecord, RecordType } from "@/types/patient";

interface PatientRecordsState {
  records: MedicalRecord[];
  selectedId: string | null;
  uploadOpen: boolean;
  viewMode: "grid" | "list";
  search: string;
  typeFilter: RecordType | "all";
  dateFrom: string;
  dateTo: string;
  hydrated: boolean;
  setRecords: (records: MedicalRecord[]) => void;
  upsertRecord: (record: MedicalRecord) => void;
  setSelectedId: (id: string | null) => void;
  setUploadOpen: (open: boolean) => void;
  setViewMode: (mode: "grid" | "list") => void;
  setSearch: (q: string) => void;
  setTypeFilter: (t: RecordType | "all") => void;
  setDateFrom: (d: string) => void;
  setDateTo: (d: string) => void;
  setHydrated: (v: boolean) => void;
  getFiltered: () => MedicalRecord[];
}

export const usePatientRecordsStore = create<PatientRecordsState>(
  (set, get) => ({
    records: [],
    selectedId: null,
    uploadOpen: false,
    viewMode: "grid",
    search: "",
    typeFilter: "all",
    dateFrom: "",
    dateTo: "",
    hydrated: false,
    setRecords: (records) => set({ records, hydrated: true }),
    upsertRecord: (record) =>
      set((s) => {
        const idx = s.records.findIndex((r) => r.id === record.id);
        if (idx === -1) return { records: [record, ...s.records] };
        const next = [...s.records];
        next[idx] = { ...next[idx], ...record };
        return { records: next };
      }),
    setSelectedId: (id) => set({ selectedId: id }),
    setUploadOpen: (open) => set({ uploadOpen: open }),
    setViewMode: (mode) => set({ viewMode: mode }),
    setSearch: (q) => set({ search: q }),
    setTypeFilter: (t) => set({ typeFilter: t }),
    setDateFrom: (d) => set({ dateFrom: d }),
    setDateTo: (d) => set({ dateTo: d }),
    setHydrated: (v) => set({ hydrated: v }),
    getFiltered: () => {
      const { records, search, typeFilter, dateFrom, dateTo } = get();
      const q = search.trim().toLowerCase();
      return records.filter((r) => {
        if (typeFilter !== "all" && r.type !== typeFilter) return false;
        if (dateFrom && r.date < dateFrom) return false;
        if (dateTo && r.date > dateTo) return false;
        if (!q) return true;
        return (
          r.title.toLowerCase().includes(q) ||
          r.facility.toLowerCase().includes(q) ||
          (r.provider?.toLowerCase().includes(q) ?? false) ||
          (r.summary?.toLowerCase().includes(q) ?? false) ||
          (r.ipfsCid?.toLowerCase().includes(q) ?? false)
        );
      });
    },
  })
);
