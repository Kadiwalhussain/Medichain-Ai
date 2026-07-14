import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { getServerSession } from "next-auth";

import { PlaceholderPage } from "@/components/patient/placeholder-page";
import { authOptions } from "@/lib/auth";
import { dashboardPathForRole } from "@/lib/routing";

export const metadata: Metadata = {
  title: "Permissions",
};

export default async function PermissionsPage() {
  const session = await getServerSession(authOptions);
  if (!session?.user) redirect("/login?callbackUrl=/dashboard/permissions");
  if (session.user.role !== "PATIENT") {
    redirect(dashboardPathForRole(session.user.role));
  }

  return (
    <PlaceholderPage
      title="Permissions"
      description="Grant and revoke scoped access for doctors and facilities. Full flow ships with on-chain grants."
      iconName="key"
    />
  );
}
