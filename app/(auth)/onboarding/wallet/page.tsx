import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { getServerSession } from "next-auth";

import { AuthShell } from "@/components/auth/auth-shell";
import { WalletLinkFlow } from "@/components/auth/wallet-link-flow";
import { authOptions } from "@/lib/auth";
import { dashboardPathForRole } from "@/lib/routing";

export const metadata: Metadata = {
  title: "Connect wallet",
  description: "Link a wallet to sign MediChain permission transactions.",
};

export default async function WalletOnboardingPage() {
  const session = await getServerSession(authOptions);

  if (!session?.user) {
    redirect("/login?callbackUrl=/onboarding/wallet");
  }

  if (session.user.walletAddress) {
    redirect(dashboardPathForRole(session.user.role));
  }

  return (
    <AuthShell
      title="Almost there"
      subtitle="Confirm your role and connect the wallet that will authorize access grants."
    >
      <WalletLinkFlow />
    </AuthShell>
  );
}
