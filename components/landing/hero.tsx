"use client";

import Link from "next/link";
import { motion } from "framer-motion";
import { ArrowRight, PlayCircle } from "lucide-react";

import { HeroNetworkArt } from "@/components/illustrations/hero-network-art";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { fadeUp, staggerContainer, viewportOnce } from "@/lib/motion";

export function Hero() {
  return (
    <section
      id="hero"
      className="relative overflow-hidden border-b border-border/40"
    >
      {/* Soft gradient mesh background */}
      <div aria-hidden className="pointer-events-none absolute inset-0 -z-10">
        <div className="absolute inset-0 bg-gradient-soft" />
        <div className="absolute -left-[20%] top-[-10%] h-[55vh] w-[55vw] rounded-full bg-primary/20 blur-[100px] dark:bg-primary/15" />
        <div className="absolute -right-[15%] top-[10%] h-[45vh] w-[45vw] rounded-full bg-accent/15 blur-[90px] dark:bg-accent/10" />
        <div className="absolute bottom-[-20%] left-[30%] h-[40vh] w-[40vw] rounded-full bg-medical-400/10 blur-[80px] dark:bg-medical-500/10" />
        <div
          className="absolute inset-0 opacity-[0.35] dark:opacity-[0.2]"
          style={{
            backgroundImage:
              "radial-gradient(circle at 1px 1px, hsl(var(--border)) 1px, transparent 0)",
            backgroundSize: "28px 28px",
          }}
        />
      </div>

      <div className="mx-auto grid max-w-7xl items-center gap-12 px-4 py-16 sm:px-6 sm:py-20 lg:grid-cols-2 lg:gap-16 lg:px-8 lg:py-28">
        <motion.div
          initial="hidden"
          whileInView="visible"
          viewport={viewportOnce}
          variants={staggerContainer}
          className="flex flex-col items-start text-left"
        >
          <motion.div
            variants={fadeUp}
            className="mb-5 inline-flex items-center gap-2 rounded-pill border border-primary/20 bg-primary/5 px-3 py-1.5 text-xs font-medium text-primary backdrop-blur-sm"
          >
            <span className="relative flex h-2 w-2">
              <span className="absolute inline-flex h-full w-full animate-ping rounded-full bg-accent opacity-60" />
              <span className="relative inline-flex h-2 w-2 rounded-full bg-accent" />
            </span>
            Patient-owned · Blockchain-secured · AI-ready
          </motion.div>

          <motion.h1
            variants={fadeUp}
            className="max-w-prose text-balance font-display text-4xl font-bold text-foreground sm:text-5xl"
          >
            Your Health,{" "}
            <span className="bg-gradient-medical bg-clip-text text-transparent">
              Your Data
            </span>
          </motion.h1>

          <motion.p
            variants={fadeUp}
            className="mt-5 max-w-prose text-balance text-base leading-relaxed text-muted-foreground sm:text-lg"
          >
            MediChain AI puts you in control of your medical records. Encrypted
            on IPFS, permissioned on-chain, and summarized by AI — so every
            hospital, lab, and doctor works from{" "}
            <strong className="font-semibold text-foreground">
              your single source of truth
            </strong>
            , not theirs.
          </motion.p>

          <motion.div
            variants={fadeUp}
            className="mt-8 flex w-full flex-col gap-3 sm:w-auto sm:flex-row sm:items-center"
          >
            <Button size="lg" className="w-full sm:w-auto" asChild>
              <Link href="/register" className="inline-flex items-center gap-2">
                Get Started
                <Icon icon={ArrowRight} size="sm" />
              </Link>
            </Button>
            <Button
              size="lg"
              variant="outline"
              className="w-full sm:w-auto"
              asChild
            >
              <Link
                href="#how-it-works"
                className="inline-flex items-center gap-2"
              >
                <Icon icon={PlayCircle} size="sm" />
                How It Works
              </Link>
            </Button>
          </motion.div>

          <motion.p
            variants={fadeUp}
            className="mt-6 text-xs text-muted-foreground sm:text-sm"
          >
            No sensitive medical content on-chain · Off-chain metadata only ·
            You approve every access
          </motion.p>
        </motion.div>

        <motion.div
          initial={{ opacity: 0, scale: 0.94 }}
          whileInView={{ opacity: 1, scale: 1 }}
          viewport={viewportOnce}
          transition={{ duration: 0.65, ease: [0.22, 1, 0.36, 1], delay: 0.1 }}
          className="relative mx-auto w-full max-w-lg lg:max-w-none"
        >
          <div
            aria-hidden
            className="pointer-events-none absolute -inset-4 -z-10 rounded-[2rem] bg-gradient-to-br from-primary/15 via-transparent to-teal-500/10 blur-xl"
          />
          <div className="relative overflow-hidden rounded-3xl border border-border/50 bg-gradient-to-b from-slate-950 via-slate-900 to-slate-950 p-4 shadow-soft-lg sm:p-6 dark:from-slate-950 dark:via-slate-900 dark:to-black">
            <div
              aria-hidden
              className="pointer-events-none absolute inset-0 opacity-25"
              style={{
                backgroundImage:
                  "linear-gradient(rgba(148,163,184,0.1) 1px, transparent 1px), linear-gradient(90deg, rgba(148,163,184,0.1) 1px, transparent 1px)",
                backgroundSize: "28px 28px",
              }}
            />
            <div
              aria-hidden
              className="pointer-events-none absolute inset-0 bg-[radial-gradient(ellipse_at_center,transparent_40%,rgba(2,6,23,0.55)_100%)]"
            />
            <HeroNetworkArt className="relative z-[1] mx-auto w-full" />
          </div>
          <p className="mx-auto mt-3 max-w-prose-sm text-center text-xs text-muted-foreground">
            Your record is the hub — providers connect only with your permission
          </p>
        </motion.div>
      </div>
    </section>
  );
}
