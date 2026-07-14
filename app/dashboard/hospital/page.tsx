import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { getServerSession } from "next-auth";

import { HospitalDashboard } from "@/components/dashboard/hospital-dashboard";
import { authOptions } from "@/lib/auth";

export const metadata: Metadata = {
  title: "Hospital dashboard",
};

export default async function HospitalDashboardPage() {
  const session = await getServerSession(authOptions);

  if (!session?.user) {
    redirect("/login?callbackUrl=/dashboard/hospital");
  }
  if (session.user.role !== "HOSPITAL_ADMIN") {
    redirect("/dashboard");
  }

  return <HospitalDashboard />;
}
