import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { getServerSession } from "next-auth";

import { DoctorDashboard } from "@/components/dashboard/doctor-dashboard";
import { authOptions } from "@/lib/auth";

export const metadata: Metadata = {
  title: "Doctor dashboard",
};

export default async function DoctorDashboardPage() {
  const session = await getServerSession(authOptions);

  if (!session?.user) {
    redirect("/login?callbackUrl=/dashboard/doctor");
  }
  if (session.user.role !== "DOCTOR") {
    redirect("/dashboard");
  }

  // "Dr. Hassan Raza" → "Hassan" (avoid "Dr. Dr.")
  const firstName =
    session.user.name
      ?.replace(/^Dr\.?\s*/i, "")
      .split(/\s+/)
      .filter(Boolean)[0] ?? "Clinician";

  return <DoctorDashboard firstName={firstName} />;
}
