import type { Metadata } from "next";

import { EmergencyViewPage } from "@/components/emergency/emergency-view-page";
import { ErrorBoundary } from "@/components/shared/error-boundary";

export const metadata: Metadata = {
  title: "Emergency critical card",
  description: "Time-boxed emergency critical information for care teams.",
  robots: { index: false, follow: false },
};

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
