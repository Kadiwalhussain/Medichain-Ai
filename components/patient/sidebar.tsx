"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { AnimatePresence, motion } from "framer-motion";
import {
  ChevronLeft,
  ChevronRight,
  PanelLeftClose,
  X,
} from "lucide-react";

import { BrandLogo, BrandMark } from "@/components/shared/brand-mark";
import {
  isPatientNavActive,
  PATIENT_NAV,
} from "@/components/patient/nav-config";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { useAppUiStore } from "@/store";
import { cn } from "@/lib/utils";

function NavLinks({
  collapsed,
  onNavigate,
}: {
  collapsed?: boolean;
  onNavigate?: () => void;
}) {
  const pathname = usePathname();

  return (
    <nav className="flex flex-1 flex-col gap-1 px-2 py-3" aria-label="Patient">
      {PATIENT_NAV.map((item) => {
        const active = isPatientNavActive(pathname, item.href);
        return (
          <Link
            key={item.href}
            href={item.href}
            prefetch
            onClick={onNavigate}
            title={collapsed ? item.label : undefined}
            className={cn(
              "group flex items-center gap-2 rounded-soft px-3 py-2.5 text-sm font-medium transition-colors",
              active
                ? "bg-primary/10 text-primary shadow-soft"
                : "text-muted-foreground hover:bg-muted hover:text-foreground",
              collapsed && "justify-center px-2"
            )}
          >
            <Icon
              icon={item.icon}
              size="md"
              className={cn(
                active
                  ? "text-primary"
                  : "text-muted-foreground group-hover:text-foreground"
              )}
            />
            {!collapsed && (
              <span className="flex flex-1 items-center justify-between gap-2 truncate">
                {item.label}
                {item.placeholder && (
                  <span className="rounded-pill bg-muted px-1.5 py-0.5 text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                    Soon
                  </span>
                )}
              </span>
            )}
          </Link>
        );
      })}
    </nav>
  );
}

export function PatientSidebar() {
  const pathname = usePathname();
  const {
    sidebarOpen,
    setSidebarOpen,
    sidebarCollapsed,
    toggleSidebarCollapsed,
  } = useAppUiStore();

  return (
    <>
      <aside
        className={cn(
          "sticky top-0 hidden h-screen shrink-0 flex-col border-r border-border/60 bg-card/70 backdrop-blur-xl transition-[width] duration-300 md:flex",
          sidebarCollapsed ? "w-[4.5rem]" : "w-64"
        )}
      >
        <div
          className={cn(
            "flex h-16 items-center border-b border-border/60 px-3",
            sidebarCollapsed ? "justify-center" : "justify-between gap-2"
          )}
        >
          <Link
            href="/dashboard"
            className={cn(
              "flex min-w-0 items-center gap-2",
              sidebarCollapsed && "justify-center"
            )}
            aria-label="MediChain AI dashboard"
          >
            {sidebarCollapsed ? (
              <BrandMark size={36} />
            ) : (
              <BrandLogo markSize={36} />
            )}
          </Link>
          {!sidebarCollapsed && (
            <Button
              variant="ghost"
              size="icon"
              className="h-9 w-9 shrink-0"
              onClick={toggleSidebarCollapsed}
              aria-label="Collapse sidebar"
            >
              <Icon icon={PanelLeftClose} size="sm" />
            </Button>
          )}
        </div>

        <NavLinks collapsed={sidebarCollapsed} />

        <div className="border-t border-border/60 p-2">
          {sidebarCollapsed ? (
            <Button
              variant="ghost"
              size="icon"
              className="w-full"
              onClick={toggleSidebarCollapsed}
              aria-label="Expand sidebar"
            >
              <Icon icon={ChevronRight} size="sm" />
            </Button>
          ) : (
            <p className="px-2 py-2 text-xs leading-relaxed text-muted-foreground">
              Patient vault · metadata only on-chain
            </p>
          )}
        </div>
      </aside>

      <AnimatePresence>
        {sidebarOpen && (
          <>
            <motion.button
              type="button"
              aria-label="Close menu"
              className="fixed inset-0 z-40 bg-background/70 backdrop-blur-sm md:hidden"
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              exit={{ opacity: 0 }}
              onClick={() => setSidebarOpen(false)}
            />
            <motion.aside
              className="fixed inset-y-0 left-0 z-50 flex w-[min(18rem,88vw)] flex-col border-r border-border/60 bg-card shadow-soft-lg md:hidden"
              initial={{ x: "-100%" }}
              animate={{ x: 0 }}
              exit={{ x: "-100%" }}
              transition={{ type: "spring", stiffness: 320, damping: 32 }}
            >
              <div className="flex h-16 items-center justify-between border-b border-border/60 px-3">
                <Link
                  href="/dashboard"
                  onClick={() => setSidebarOpen(false)}
                  aria-label="MediChain AI dashboard"
                >
                  <BrandLogo markSize={36} />
                </Link>
                <Button
                  variant="ghost"
                  size="icon"
                  onClick={() => setSidebarOpen(false)}
                  aria-label="Close sidebar"
                >
                  <Icon icon={X} size="md" />
                </Button>
              </div>
              <NavLinks onNavigate={() => setSidebarOpen(false)} />
              <p className="border-t border-border/60 px-4 py-3 font-mono text-xs text-muted-foreground">
                {pathname}
              </p>
            </motion.aside>
          </>
        )}
      </AnimatePresence>

      {sidebarCollapsed && (
        <button
          type="button"
          onClick={toggleSidebarCollapsed}
          className="fixed bottom-6 left-[3.35rem] z-30 hidden h-9 w-9 items-center justify-center rounded-full border border-border/60 bg-card shadow-soft md:flex"
          aria-label="Expand sidebar"
        >
          <Icon icon={ChevronLeft} size="sm" className="rotate-180" />
        </button>
      )}
    </>
  );
}
