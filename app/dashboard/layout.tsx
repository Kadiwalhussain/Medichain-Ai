import { redirect } from "next/navigation";
import { getServerSession } from "next-auth";

import { PatientShell } from "@/components/patient/patient-shell";
import { authOptions } from "@/lib/auth";
import { postAuthRedirect } from "@/lib/routing";

/**
 * Patient routes use PatientShell (sidebar + topbar).
 * Auth is already enforced by middleware (JWT); this is a fast
 * secondary check. Prefer JWT session over DB hits.
 */
export default async function DashboardLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const session = await getServerSession(authOptions);

  if (!session?.user) {
    redirect("/login?callbackUrl=/dashboard");
  }

  if (!session.user.walletAddress) {
    redirect(postAuthRedirect(session.user.role, null));
  }

  // Patient experience shell
  if (session.user.role === "PATIENT") {
    return <PatientShell>{children}</PatientShell>;
  }

  // Doctor / hospital keep page-level shells
  return children;
}
