"use client";

import { LayoutGrid, List, Search } from "lucide-react";

import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { RECORD_TYPE_LABELS } from "@/lib/mock/patient-data";
import { usePatientRecordsStore } from "@/store/patient-records";
import type { RecordType } from "@/types/patient";
import { cn } from "@/lib/utils";

const types: Array<RecordType | "all"> = [
  "all",
  "prescription",
  "lab",
  "imaging",
  "discharge",
  "other",
];

export function RecordFilters() {
  const {
    search,
    setSearch,
    typeFilter,
    setTypeFilter,
    dateFrom,
    setDateFrom,
    dateTo,
    setDateTo,
    viewMode,
    setViewMode,
  } = usePatientRecordsStore();

  return (
    <div className="space-y-4 rounded-2xl border border-border/50 bg-card/50 p-4 shadow-soft backdrop-blur-xl sm:p-5">
      <div className="flex flex-col gap-3 lg:flex-row lg:items-end">
        <div className="relative min-w-0 flex-1">
          <Label htmlFor="record-search" className="sr-only">
            Search records
          </Label>
          <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
          <Input
            id="record-search"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search by title, facility, provider…"
            className="pl-9"
          />
        </div>
        <div className="grid grid-cols-2 gap-3 sm:flex sm:items-end">
          <div className="space-y-1.5">
            <Label htmlFor="date-from" className="text-xs">
              From
            </Label>
            <Input
              id="date-from"
              type="date"
              value={dateFrom}
              onChange={(e) => setDateFrom(e.target.value)}
              className="w-full sm:w-[9.5rem]"
            />
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="date-to" className="text-xs">
              To
            </Label>
            <Input
              id="date-to"
              type="date"
              value={dateTo}
              onChange={(e) => setDateTo(e.target.value)}
              className="w-full sm:w-[9.5rem]"
            />
          </div>
        </div>
        <div className="flex rounded-soft border border-border/60 p-1">
          <Button
            type="button"
            size="sm"
            variant={viewMode === "grid" ? "default" : "ghost"}
            className="flex-1 sm:flex-none"
            onClick={() => setViewMode("grid")}
            aria-label="Grid view"
          >
            <LayoutGrid className="h-4 w-4" />
            <span className="sm:hidden">Grid</span>
          </Button>
          <Button
            type="button"
            size="sm"
            variant={viewMode === "list" ? "default" : "ghost"}
            className="flex-1 sm:flex-none"
            onClick={() => setViewMode("list")}
            aria-label="List view"
          >
            <List className="h-4 w-4" />
            <span className="sm:hidden">List</span>
          </Button>
        </div>
      </div>

      <div className="flex flex-wrap gap-2">
        {types.map((t) => (
          <button
            key={t}
            type="button"
            onClick={() => setTypeFilter(t)}
            className={cn(
              "rounded-pill border px-3 py-1 text-xs font-medium transition-colors",
              typeFilter === t
                ? "border-primary bg-primary/10 text-primary"
                : "border-border/70 bg-background/50 text-muted-foreground hover:border-primary/30 hover:text-foreground"
            )}
          >
            {t === "all" ? "All types" : RECORD_TYPE_LABELS[t]}
          </button>
        ))}
      </div>
    </div>
  );
}
