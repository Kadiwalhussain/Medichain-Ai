"use client";

import Link from "next/link";
import { motion } from "framer-motion";

import { BrandLogo } from "@/components/shared/brand-mark";
import { ThemeToggle } from "@/components/shared/theme-toggle";

export function AuthShell({
  children,
  title,
  subtitle,
}: {
  children: React.ReactNode;
  title: string;
  subtitle?: string;
}) {
  return (
    <div className="relative flex min-h-screen flex-col overflow-hidden">
      <div aria-hidden className="pointer-events-none absolute inset-0 -z-10">
        <div className="absolute inset-0 bg-gradient-soft" />
        <div className="absolute -left-[15%] top-[-10%] h-[50vh] w-[50vw] rounded-full bg-primary/15 blur-[100px]" />
        <div className="absolute -right-[10%] bottom-[-10%] h-[40vh] w-[40vw] rounded-full bg-accent/10 blur-[90px]" />
      </div>

      <header className="flex items-center justify-between px-4 py-4 sm:px-6">
        <Link href="/" aria-label="MediChain AI home">
          <BrandLogo markSize={36} />
        </Link>
        <ThemeToggle />
      </header>

      <div className="flex flex-1 items-center justify-center px-4 py-8 sm:px-6">
        <motion.div
          initial={{ opacity: 0, y: 16 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.4, ease: [0.22, 1, 0.36, 1] }}
          className="w-full max-w-md"
        >
          <div className="mb-6 text-center">
            <h1 className="font-display text-2xl font-bold text-foreground sm:text-3xl">
              {title}
            </h1>
            {subtitle && (
              <p className="mx-auto mt-2 max-w-prose-sm text-sm text-muted-foreground sm:text-base">
                {subtitle}
              </p>
            )}
          </div>
          <div className="rounded-3xl border border-border/60 bg-card/80 p-6 shadow-soft-lg backdrop-blur-xl sm:p-8">
            {children}
          </div>
        </motion.div>
      </div>
    </div>
  );
}
