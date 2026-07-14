import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { getServerSession } from "next-auth";

import { EmergencySetupPage } from "@/components/emergency/emergency-setup-page";
import { ErrorBoundary } from "@/components/shared/error-boundary";
import { authOptions } from "@/lib/auth";
import { dashboardPathForRole } from "@/lib/routing";

export const metadata: Metadata = {
  title: "Emergency access",
};

export default async function EmergencyPage() {
  const session = await getServerSession(authOptions);
  if (!session?.user) redirect("/login?callbackUrl=/dashboard/emergency");
  if (session.user.role !== "PATIENT") {
    redirect(dashboardPathForRole(session.user.role));
  }

  return (
    <ErrorBoundary fallbackTitle="Emergency setup failed">
      <EmergencySetupPage />
    </ErrorBoundary>
  );
}
