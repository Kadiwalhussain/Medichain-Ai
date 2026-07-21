"use client";

import Link from "next/link";
import {
  Bell,
  Brain,
  CheckCheck,
  Info,
  KeyRound,
  Sparkles,
} from "lucide-react";

import { Button } from "@/components/ui/button";
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuLabel,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu";
import { Icon } from "@/components/ui/icon";
import {
  useNotificationsStore,
  type AppNotification,
} from "@/store/notifications";
import { cn } from "@/lib/utils";

function kindIcon(kind: AppNotification["kind"]) {
  switch (kind) {
    case "ai":
      return Brain;
    case "access":
      return KeyRound;
    case "success":
      return Sparkles;
    case "warning":
      return Info;
    default:
      return Info;
  }
}

function relTime(iso: string) {
  const diff = Date.now() - new Date(iso).getTime();
  const m = Math.floor(diff / 60000);
  if (m < 1) return "Just now";
  if (m < 60) return `${m}m ago`;
  const h = Math.floor(m / 60);
  if (h < 48) return `${h}h ago`;
  return `${Math.floor(h / 24)}d ago`;
}

export function NotificationsMenu() {
  const items = useNotificationsStore((s) => s.items);
  const markRead = useNotificationsStore((s) => s.markRead);
  const markAllRead = useNotificationsStore((s) => s.markAllRead);
  const unread = items.filter((i) => !i.read).length;

  return (
    <DropdownMenu>
      <DropdownMenuTrigger asChild>
        <Button
          variant="ghost"
          size="icon"
          className="relative"
          aria-label={
            unread > 0
              ? `Notifications, ${unread} unread`
              : "Notifications"
          }
        >
          <Icon icon={Bell} size="md" />
          {unread > 0 && (
            <span className="absolute right-1 top-1 flex h-4 min-w-4 items-center justify-center rounded-full bg-accent px-1 text-[10px] font-bold text-white ring-2 ring-background">
              {unread > 9 ? "9+" : unread}
            </span>
          )}
        </Button>
      </DropdownMenuTrigger>
      <DropdownMenuContent align="end" className="w-[min(100vw-2rem,22rem)] p-0">
        <div className="flex items-center justify-between px-3 py-2.5">
          <DropdownMenuLabel className="p-0 text-sm font-semibold">
            Notifications
          </DropdownMenuLabel>
          {unread > 0 && (
            <Button
              type="button"
              variant="ghost"
              size="sm"
              className="h-8 gap-1 px-2 text-xs"
              onClick={() => markAllRead()}
            >
              <CheckCheck className="h-3.5 w-3.5" />
              Mark all read
            </Button>
          )}
        </div>
        <DropdownMenuSeparator className="m-0" />
        <div className="max-h-80 overflow-y-auto">
          {items.length === 0 ? (
            <p className="px-4 py-10 text-center text-sm text-muted-foreground">
              You’re all caught up.
            </p>
          ) : (
            items.map((n) => {
              const KIcon = kindIcon(n.kind);
              const inner = (
                <div
                  className={cn(
                    "flex gap-3 px-3 py-3 text-left transition-colors hover:bg-muted/50",
                    !n.read && "bg-primary/[0.04]"
                  )}
                >
                  <span
                    className={cn(
                      "mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-xl",
                      n.kind === "ai" && "bg-violet-500/10 text-violet-600",
                      n.kind === "access" && "bg-amber-500/10 text-amber-700",
                      n.kind === "info" && "bg-primary/10 text-primary",
                      n.kind === "success" && "bg-teal-500/10 text-teal-700",
                      n.kind === "warning" && "bg-rose-500/10 text-rose-600"
                    )}
                  >
                    <KIcon className="h-4 w-4" />
                  </span>
                  <div className="min-w-0 flex-1">
                    <div className="flex items-start justify-between gap-2">
                      <p className="text-sm font-semibold leading-snug">
                        {n.title}
                      </p>
                      {!n.read && (
                        <span className="mt-1 h-2 w-2 shrink-0 rounded-full bg-primary" />
                      )}
                    </div>
                    <p className="mt-0.5 text-xs leading-relaxed text-muted-foreground">
                      {n.body}
                    </p>
                    <p className="mt-1 text-[10px] text-muted-foreground">
                      {relTime(n.createdAt)}
                    </p>
                  </div>
                </div>
              );

              if (n.href) {
                return (
                  <Link
                    key={n.id}
                    href={n.href}
                    onClick={() => markRead(n.id)}
                    className="block border-b border-border/40 last:border-0"
                  >
                    {inner}
                  </Link>
                );
              }

              return (
                <button
                  key={n.id}
                  type="button"
                  className="block w-full border-b border-border/40 last:border-0"
                  onClick={() => markRead(n.id)}
                >
                  {inner}
                </button>
              );
            })
          )}
        </div>
      </DropdownMenuContent>
    </DropdownMenu>
  );
}
