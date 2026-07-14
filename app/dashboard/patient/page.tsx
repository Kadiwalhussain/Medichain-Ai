import { redirect } from "next/navigation";

/** Back-compat: patient shell now lives at /dashboard */
export default function PatientRedirectPage() {
  redirect("/dashboard");
}
