import { Skeleton } from "@/components/ui/skeleton";

/**
 * Instant route feedback while Next streams the next page chunk.
 * Critical for App Router navigations so clicks never feel “dead”.
 */
export default function DashboardLoading() {
  return (
    <div className="space-y-6 animate-in fade-in duration-150">
      <div className="space-y-2">
        <Skeleton className="h-8 w-48 max-w-full" />
        <Skeleton className="h-4 w-80 max-w-full" />
      </div>
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {Array.from({ length: 4 }).map((_, i) => (
          <Skeleton key={i} className="h-28 w-full rounded-2xl" />
        ))}
      </div>
      <div className="grid gap-6 lg:grid-cols-5">
        <Skeleton className="h-72 w-full rounded-2xl lg:col-span-3" />
        <Skeleton className="h-72 w-full rounded-2xl lg:col-span-2" />
      </div>
    </div>
  );
}
