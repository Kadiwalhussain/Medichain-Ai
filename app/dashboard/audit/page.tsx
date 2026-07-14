import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { getServerSession } from "next-auth";

import { AuditLogPage } from "@/components/audit/audit-log-page";
import { ErrorBoundary } from "@/components/shared/error-boundary";
import { authOptions } from "@/lib/auth";
import { dashboardPathForRole } from "@/lib/routing";

export const metadata: Metadata = {
  title: "Audit log",
};

export default async function AuditPage() {
  const session = await getServerSession(authOptions);
  if (!session?.user) redirect("/login?callbackUrl=/dashboard/audit");
  if (session.user.role !== "PATIENT") {
    redirect(dashboardPathForRole(session.user.role));
  }

  return (
    <ErrorBoundary fallbackTitle="Audit log failed">
      <AuditLogPage />
    </ErrorBoundary>
  );
}
