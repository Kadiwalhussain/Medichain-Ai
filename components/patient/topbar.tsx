"use client";

import { signOut, useSession } from "next-auth/react";
import { Bell, LogOut, Menu, UserRound, Wallet } from "lucide-react";

import { AddressMono } from "@/components/shared/address-mono";
import { ThemeToggle } from "@/components/shared/theme-toggle";
import { Button } from "@/components/ui/button";
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuLabel,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu";
import { Icon } from "@/components/ui/icon";
import { useAppUiStore } from "@/store";
import { roleLabel } from "@/lib/roles";
import type { Role } from "@prisma/client";

export function PatientTopbar({ title }: { title?: string }) {
  const { data: session } = useSession();
  const setSidebarOpen = useAppUiStore((s) => s.setSidebarOpen);
  const name = session?.user?.name ?? "Patient";
  const initials = name
    .split(" ")
    .map((p) => p[0])
    .join("")
    .slice(0, 2)
    .toUpperCase();

  return (
    <header className="sticky top-0 z-30 flex h-16 items-center justify-between gap-3 border-b border-border/60 bg-background/80 px-4 backdrop-blur-xl sm:px-6">
      <div className="flex min-w-0 items-center gap-2">
        <Button
          variant="ghost"
          size="icon"
          className="md:hidden"
          onClick={() => setSidebarOpen(true)}
          aria-label="Open menu"
        >
          <Icon icon={Menu} size="md" />
        </Button>
        <div className="min-w-0">
          {title ? (
            <h1 className="truncate font-display text-lg font-semibold tracking-tight sm:text-xl">
              {title}
            </h1>
          ) : (
            <p className="truncate text-sm text-muted-foreground">
              Patient vault
            </p>
          )}
        </div>
      </div>

      <div className="flex items-center gap-1 sm:gap-2">
        <Button
          variant="ghost"
          size="icon"
          className="relative"
          aria-label="Notifications"
        >
          <Icon icon={Bell} size="md" />
          <span className="absolute right-1.5 top-1.5 h-2 w-2 rounded-full bg-accent ring-2 ring-background" />
        </Button>

        <ThemeToggle />

        <DropdownMenu>
          <DropdownMenuTrigger asChild>
            <Button
              variant="ghost"
              className="h-10 gap-2 rounded-soft px-2 sm:px-3"
              aria-label="Account menu"
            >
              <span className="inline-flex h-8 w-8 items-center justify-center rounded-full bg-gradient-medical text-xs font-bold text-white shadow-soft">
                {initials || <Icon icon={UserRound} size="sm" />}
              </span>
              <span className="hidden max-w-[8rem] truncate text-left text-sm font-medium sm:block">
                {name}
              </span>
            </Button>
          </DropdownMenuTrigger>
          <DropdownMenuContent align="end" className="w-64">
            <DropdownMenuLabel className="font-normal">
              <div className="flex flex-col space-y-1">
                <p className="text-sm font-medium leading-none">{name}</p>
                <p className="text-xs leading-none text-muted-foreground">
                  {session?.user?.email}
                </p>
                {session?.user?.role && (
                  <p className="text-xs text-primary">
                    {roleLabel(session.user.role as Role)}
                  </p>
                )}
              </div>
            </DropdownMenuLabel>
            <DropdownMenuSeparator />
            {session?.user?.walletAddress && (
              <div className="px-2 py-1.5">
                <p className="mb-1 inline-flex items-center gap-2 text-xs text-muted-foreground">
                  <Icon icon={Wallet} size="sm" />
                  Wallet
                </p>
                <AddressMono
                  value={session.user.walletAddress}
                  kind="wallet"
                  className="w-full"
                />
              </div>
            )}
            <DropdownMenuSeparator />
            <DropdownMenuItem
              className="gap-2 text-destructive focus:text-destructive"
              onClick={() => signOut({ callbackUrl: "/login" })}
            >
              <Icon icon={LogOut} size="sm" />
              Sign out
            </DropdownMenuItem>
          </DropdownMenuContent>
        </DropdownMenu>
      </div>
    </header>
  );
}
