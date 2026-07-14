import type { Metadata } from "next";

import { AuthShell } from "@/components/auth/auth-shell";
import { RegisterForm } from "@/components/auth/register-form";

export const metadata: Metadata = {
  title: "Create account",
  description:
    "Register for MediChain AI as a patient, doctor, or hospital admin.",
};

export default function RegisterPage() {
  return (
    <AuthShell
      title="Create your account"
      subtitle="Set up credentials, choose your role, then link a wallet."
    >
      <RegisterForm />
    </AuthShell>
  );
}
