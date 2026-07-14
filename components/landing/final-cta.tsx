"use client";

import Link from "next/link";
import { motion } from "framer-motion";
import { ArrowRight, ShieldPlus } from "lucide-react";

import { Button } from "@/components/ui/button";
import { fadeUp, staggerContainer, viewportOnce } from "@/lib/motion";

export function FinalCta() {
  return (
    <section
      id="get-started"
      className="relative overflow-hidden px-4 pb-20 sm:px-6 sm:pb-24 lg:px-8 lg:pb-28"
    >
      <div className="mx-auto max-w-5xl">
        <motion.div
          initial="hidden"
          whileInView="visible"
          viewport={viewportOnce}
          variants={staggerContainer}
          className="relative overflow-hidden rounded-3xl border border-primary/20 bg-gradient-to-br from-primary via-medical-600 to-accent p-8 text-white shadow-soft-lg sm:p-12 lg:p-16"
        >
          {/* Decorative mesh */}
          <div
            aria-hidden
            className="pointer-events-none absolute inset-0 opacity-30"
            style={{
              backgroundImage:
                "radial-gradient(circle at 10% 20%, white 0%, transparent 40%), radial-gradient(circle at 90% 80%, white 0%, transparent 35%)",
            }}
          />
          <div
            aria-hidden
            className="pointer-events-none absolute -right-16 -top-16 h-64 w-64 rounded-full bg-white/10 blur-2xl"
          />

          <div className="relative mx-auto max-w-2xl text-center">
            <motion.div
              variants={fadeUp}
              className="mx-auto mb-5 flex h-12 w-12 items-center justify-center rounded-soft bg-white/15 backdrop-blur-sm"
            >
              <ShieldPlus className="h-6 w-6" />
            </motion.div>
            <motion.h2
              variants={fadeUp}
              className="text-balance text-3xl font-bold tracking-tight sm:text-4xl"
            >
              Ready to take control of your health data?
            </motion.h2>
            <motion.p
              variants={fadeUp}
              className="mt-4 text-balance text-base text-white/85 sm:text-lg"
            >
              Join MediChain AI and move from fragmented portals to one
              patient-owned record — secured by blockchain, stored with
              encryption, enhanced by AI.
            </motion.p>
            <motion.div
              variants={fadeUp}
              className="mt-8 flex flex-col items-stretch justify-center gap-3 sm:flex-row sm:items-center"
            >
              <Button
                size="lg"
                className="border-0 bg-white text-primary shadow-soft hover:bg-white/95"
                asChild
              >
                <Link href="/register">
                  Create your vault
                  <ArrowRight className="h-4 w-4" />
                </Link>
              </Button>
              <Button
                size="lg"
                variant="outline"
                className="border-white/40 bg-transparent text-white hover:bg-white/10 hover:text-white"
                asChild
              >
                <Link href="#how-it-works">See how it works</Link>
              </Button>
            </motion.div>
            <motion.p
              variants={fadeUp}
              className="mt-6 text-xs text-white/70 sm:text-sm"
            >
              Wallet connect and account flows ship in the next build phases.
              This CTA is ready for product onboarding.
            </motion.p>
          </div>
        </motion.div>
      </div>
    </section>
  );
}
