import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { getServerSession } from "next-auth";

import { OverviewPage } from "@/components/patient/overview/overview-page";
import { authOptions } from "@/lib/auth";
import { dashboardPathForRole } from "@/lib/routing";

export const metadata: Metadata = {
  title: "Dashboard",
};

export default async function DashboardPage() {
  const session = await getServerSession(authOptions);

  if (!session?.user) {
    redirect("/login?callbackUrl=/dashboard");
  }

  if (session.user.role !== "PATIENT") {
    redirect(dashboardPathForRole(session.user.role));
  }

  return <OverviewPage />;
}
