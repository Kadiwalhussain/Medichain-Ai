"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { signOut, useSession } from "next-auth/react";
import {
  Building2,
  LayoutDashboard,
  LogOut,
  Stethoscope,
  UserRound,
  type LucideIcon,
} from "lucide-react";
import type { Role } from "@prisma/client";

import { AddressMono } from "@/components/shared/address-mono";
import { BrandLogo, BrandMark } from "@/components/shared/brand-mark";
import { ThemeToggle } from "@/components/shared/theme-toggle";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { roleLabel } from "@/lib/roles";
import { dashboardPathForRole } from "@/lib/routing";
import { cn } from "@/lib/utils";

function RoleIcon({ role }: { role: Role }) {
  if (role === "DOCTOR") return <Icon icon={Stethoscope} size="sm" />;
  if (role === "HOSPITAL_ADMIN") return <Icon icon={Building2} size="sm" />;
  return <Icon icon={UserRound} size="sm" />;
}

export function DashboardShell({
  children,
  title,
  description,
  nav,
  badge,
}: {
  children: React.ReactNode;
  title: string;
  description?: string;
  /** Optional secondary nav chips under the title */
  nav?: { id: string; label: string; icon?: LucideIcon; active?: boolean; onClick?: () => void }[];
  badge?: React.ReactNode;
}) {
  const { data: session } = useSession();
  const pathname = usePathname();
  const role = session?.user?.role as Role | undefined;
  const home = role ? dashboardPathForRole(role) : "/dashboard";

  return (
    <div className="flex min-h-screen flex-col bg-[radial-gradient(ellipse_at_top,_var(--tw-gradient-stops))] from-primary/[0.06] via-background to-muted/30">
      <header className="sticky top-0 z-40 border-b border-border/60 bg-background/85 backdrop-blur-xl">
        <div className="mx-auto flex h-14 max-w-7xl items-center justify-between gap-4 px-4 sm:px-6 lg:px-8">
          <div className="flex min-w-0 items-center gap-4">
            <Link href={home} aria-label="MediChain AI home" className="shrink-0">
              <span className="hidden sm:inline-flex">
                <BrandLogo markSize={32} />
              </span>
              <span className="sm:hidden">
                <BrandMark size={32} />
              </span>
            </Link>
            <span className="hidden h-5 w-px bg-border sm:block" />
            <nav className="flex items-center gap-1">
              <Link
                href={home}
                className={cn(
                  "inline-flex items-center gap-2 rounded-soft px-2.5 py-1.5 text-sm font-medium transition-colors",
                  pathname.startsWith("/dashboard")
                    ? "bg-primary/10 text-primary"
                    : "text-muted-foreground hover:text-foreground"
                )}
              >
                <Icon icon={LayoutDashboard} size="sm" />
                <span className="hidden sm:inline">Workspace</span>
              </Link>
            </nav>
          </div>

          <div className="flex items-center gap-2">
            {role && (
              <span className="hidden items-center gap-2 rounded-pill border border-border/70 bg-card/80 px-2.5 py-1 text-xs font-medium text-muted-foreground sm:inline-flex">
                <RoleIcon role={role} />
                {roleLabel(role)}
              </span>
            )}
            {session?.user?.walletAddress && (
              <div className="hidden md:block">
                <AddressMono
                  value={session.user.walletAddress}
                  kind="wallet"
                />
              </div>
            )}
            <ThemeToggle />
            <Button
              variant="ghost"
              size="sm"
              className="gap-2"
              onClick={() => signOut({ callbackUrl: "/login" })}
              aria-label="Sign out"
            >
              <Icon icon={LogOut} size="sm" />
              <span className="hidden sm:inline">Sign out</span>
            </Button>
          </div>
        </div>
      </header>

      <main className="mx-auto w-full max-w-7xl flex-1 overflow-x-hidden px-4 py-6 sm:px-6 sm:py-8 lg:px-8">
        <div className="mb-6 flex flex-col gap-4 sm:mb-8 sm:flex-row sm:items-end sm:justify-between">
          <div className="min-w-0">
            <div className="mb-1 flex flex-wrap items-center gap-2">
              {badge}
            </div>
            <h1 className="font-display text-2xl font-bold tracking-tight text-foreground sm:text-3xl">
              {title}
            </h1>
            {description && (
              <p className="mt-2 max-w-2xl text-sm text-muted-foreground sm:text-base">
                {description}
              </p>
            )}
          </div>
        </div>

        {nav && nav.length > 0 && (
          <div className="mb-6 flex flex-wrap gap-2">
            {nav.map((item) => {
              const NavIcon = item.icon;
              return (
                <button
                  key={item.id}
                  type="button"
                  onClick={item.onClick}
                  className={cn(
                    "inline-flex items-center gap-2 rounded-full border px-3.5 py-2 text-sm font-medium transition-all",
                    item.active
                      ? "border-primary/40 bg-primary text-primary-foreground shadow-soft"
                      : "border-border/70 bg-card/70 text-muted-foreground hover:border-primary/30 hover:bg-muted hover:text-foreground"
                  )}
                >
                  {NavIcon && <Icon icon={NavIcon} size="sm" />}
                  {item.label}
                </button>
              );
            })}
          </div>
        )}

        {children}
      </main>
    </div>
  );
}
