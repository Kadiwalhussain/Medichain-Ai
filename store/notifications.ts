"use client";

import { create } from "zustand";
import { persist } from "zustand/middleware";

export type AppNotification = {
  id: string;
  title: string;
  body: string;
  href?: string;
  kind: "info" | "success" | "warning" | "ai" | "access";
  createdAt: string;
  read: boolean;
};

interface NotificationsState {
  items: AppNotification[];
  add: (n: Omit<AppNotification, "id" | "createdAt" | "read">) => void;
  markRead: (id: string) => void;
  markAllRead: () => void;
  clear: () => void;
  unreadCount: () => number;
}

const seed: AppNotification[] = [
  {
    id: "n1",
    title: "Welcome to MediChain",
    body: "Your vault is ready. Upload a record or explore AI insights.",
    href: "/dashboard/records",
    kind: "info",
    createdAt: new Date(Date.now() - 1000 * 60 * 12).toISOString(),
    read: false,
  },
  {
    id: "n2",
    title: "Access granted story",
    body: "Dr. Hassan has vault-wide access in the demo seed data.",
    href: "/dashboard/permissions",
    kind: "access",
    createdAt: new Date(Date.now() - 1000 * 60 * 60 * 5).toISOString(),
    read: false,
  },
  {
    id: "n3",
    title: "AI tip",
    body: "Open a lab record and run AI Insight for a plain-language summary.",
    href: "/dashboard/insights",
    kind: "ai",
    createdAt: new Date(Date.now() - 1000 * 60 * 60 * 26).toISOString(),
    read: true,
  },
];

export const useNotificationsStore = create<NotificationsState>()(
  persist(
    (set, get) => ({
      items: seed,
      add: (n) =>
        set((s) => ({
          items: [
            {
              ...n,
              id: `n_${Date.now()}_${Math.random().toString(36).slice(2, 7)}`,
              createdAt: new Date().toISOString(),
              read: false,
            },
            ...s.items,
          ].slice(0, 40),
        })),
      markRead: (id) =>
        set((s) => ({
          items: s.items.map((i) =>
            i.id === id ? { ...i, read: true } : i
          ),
        })),
      markAllRead: () =>
        set((s) => ({
          items: s.items.map((i) => ({ ...i, read: true })),
        })),
      clear: () => set({ items: [] }),
      unreadCount: () => get().items.filter((i) => !i.read).length,
    }),
    { name: "medichain-notifications" }
  )
);
