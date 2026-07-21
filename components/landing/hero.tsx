"use client";

import Link from "next/link";
import { motion } from "framer-motion";
import {
  ArrowRight,
  HeartPulse,
  Lock,
  PlayCircle,
  ShieldCheck,
  Sparkles,
} from "lucide-react";

import { HeroNetworkArt } from "@/components/illustrations/hero-network-art";
import { Button } from "@/components/ui/button";
import { Icon } from "@/components/ui/icon";
import { fadeUp, staggerContainer, viewportOnce } from "@/lib/motion";

const trustPills = [
  { icon: Lock, label: "Private & encrypted" },
  { icon: ShieldCheck, label: "You approve every share" },
  { icon: Sparkles, label: "Clear AI summaries" },
] as const;

export function Hero() {
  return (
    <section id="hero" className="relative overflow-hidden">
      <div className="mx-auto grid max-w-7xl items-center gap-12 px-4 py-14 sm:px-6 sm:py-20 lg:grid-cols-2 lg:gap-16 lg:px-8 lg:py-24">
        <motion.div
          initial="hidden"
          whileInView="visible"
          viewport={viewportOnce}
          variants={staggerContainer}
          className="flex flex-col items-start text-left"
        >
          <motion.div
            variants={fadeUp}
            className="mb-5 inline-flex items-center gap-2 rounded-full border border-primary/20 bg-primary/5 px-3.5 py-1.5 text-xs font-semibold text-primary backdrop-blur-sm dark:bg-primary/10"
          >
            <HeartPulse className="h-3.5 w-3.5" />
            Built for patients, doctors & hospitals
          </motion.div>

          <motion.h1
            variants={fadeUp}
            className="max-w-xl text-balance font-display text-4xl font-bold leading-[1.1] tracking-tight text-foreground sm:text-5xl lg:text-[3.15rem]"
          >
            Your health records.{" "}
            <span className="bg-gradient-to-r from-primary via-medical-500 to-teal-500 bg-clip-text text-transparent">
              Safe, shared, simple.
            </span>
          </motion.h1>

          <motion.p
            variants={fadeUp}
            className="mt-5 max-w-lg text-balance text-base leading-relaxed text-muted-foreground sm:text-lg"
          >
            MediChain keeps your medical files in one private vault. You choose
            who can see them. Doctors get the history they need — with your
            permission — and AI helps explain results in plain language.
          </motion.p>

          <motion.div
            variants={fadeUp}
            className="mt-8 flex w-full flex-col gap-3 sm:w-auto sm:flex-row sm:items-center"
          >
            <Button size="lg" className="w-full sm:w-auto" asChild>
              <Link href="/register" className="inline-flex items-center gap-2">
                Create free account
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
                See how it works
              </Link>
            </Button>
          </motion.div>

          <motion.ul
            variants={fadeUp}
            className="mt-8 flex flex-wrap gap-2 sm:gap-3"
          >
            {trustPills.map((p) => (
              <li
                key={p.label}
                className="inline-flex items-center gap-1.5 rounded-full border border-border/70 bg-card/80 px-3 py-1.5 text-xs font-medium text-muted-foreground shadow-soft backdrop-blur-sm dark:bg-card/50"
              >
                <p.icon className="h-3.5 w-3.5 text-primary" strokeWidth={2} />
                {p.label}
              </li>
            ))}
          </motion.ul>

          <motion.p
            variants={fadeUp}
            className="mt-5 text-xs text-muted-foreground sm:text-sm"
          >
            Demo ready — try as patient, doctor, or hospital admin in minutes.
          </motion.p>
        </motion.div>

        <motion.div
          initial={{ opacity: 0, scale: 0.96, y: 12 }}
          whileInView={{ opacity: 1, scale: 1, y: 0 }}
          viewport={viewportOnce}
          transition={{ duration: 0.65, ease: [0.22, 1, 0.36, 1], delay: 0.08 }}
          className="relative mx-auto w-full max-w-lg lg:max-w-none"
        >
          <div
            aria-hidden
            className="pointer-events-none absolute -inset-6 -z-10 rounded-[2rem] bg-gradient-to-br from-primary/15 via-transparent to-teal-500/10 blur-2xl"
          />
          <div className="relative overflow-hidden rounded-3xl border border-border/60 bg-card/70 p-4 shadow-soft-lg backdrop-blur-xl sm:p-6 dark:bg-card/40">
            <div className="mb-3 flex items-center justify-between gap-3">
              <p className="text-left text-xs font-semibold leading-none text-muted-foreground sm:text-sm">
                Your care network
              </p>
              <span className="inline-flex shrink-0 items-center gap-1.5 rounded-full bg-teal-500/10 px-2.5 py-1 text-[10px] font-semibold uppercase leading-none tracking-wide text-teal-700 dark:text-teal-300">
                <span className="h-1.5 w-1.5 animate-pulse rounded-full bg-teal-500" />
                Active
              </span>
            </div>
            <div className="rounded-2xl bg-gradient-to-b from-slate-50 to-slate-100/80 p-3 dark:from-slate-950 dark:to-slate-900 sm:p-4">
              <HeroNetworkArt className="mx-auto w-full" />
            </div>
          </div>
          <p className="mx-auto mt-4 max-w-xs text-center text-xs leading-relaxed text-muted-foreground sm:max-w-sm sm:text-sm">
            Hospitals, labs, and doctors connect only when you say yes
          </p>
        </motion.div>
      </div>
    </section>
  );
}
