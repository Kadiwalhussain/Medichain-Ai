import type { Metadata } from "next";
import dynamic from "next/dynamic";

import { ErrorBoundary } from "@/components/shared/error-boundary";
import { Skeleton } from "@/components/ui/skeleton";

export const metadata: Metadata = {
  title: "Emergency critical card",
  description: "Time-boxed emergency critical information for care teams.",
  robots: { index: false, follow: false },
};

/** Client-only — uses wagmi / RainbowKit (must not SSR without WagmiProvider). */
const EmergencyViewPage = dynamic(
  () =>
    import("@/components/emergency/emergency-view-page").then(
      (m) => m.EmergencyViewPage
    ),
  {
    ssr: false,
    loading: () => (
      <div className="mx-auto max-w-lg space-y-4 px-4 py-16">
        <Skeleton className="mx-auto h-12 w-12 rounded-full" />
        <Skeleton className="mx-auto h-8 w-64" />
        <Skeleton className="h-40 w-full rounded-2xl" />
      </div>
    ),
  }
);

export default function EmergencyTokenPage({
  params,
}: {
  params: { token: string };
}) {
  return (
    <ErrorBoundary fallbackTitle="Emergency view error">
      <EmergencyViewPage token={params.token} />
    </ErrorBoundary>
  );
}
