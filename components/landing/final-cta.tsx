"use client";

import Link from "next/link";
import { motion } from "framer-motion";
import { ArrowRight, HeartHandshake } from "lucide-react";

import { Button } from "@/components/ui/button";
import { fadeUp, staggerContainer, viewportOnce } from "@/lib/motion";

export function FinalCta() {
  return (
    <section
      id="get-started"
      className="relative flex min-h-[60vh] items-center justify-center overflow-hidden px-4 py-16 sm:min-h-[65vh] sm:px-6 sm:py-20 lg:px-8"
    >
      <div aria-hidden className="pointer-events-none absolute inset-0 -z-10">
        <div className="absolute left-1/2 top-1/2 h-[min(65vmin,480px)] w-[min(65vmin,480px)] -translate-x-1/2 -translate-y-1/2 rounded-full bg-primary/15 blur-[100px]" />
        <div className="absolute bottom-0 right-0 h-[30vmin] w-[30vmin] rounded-full bg-teal-500/10 blur-[80px]" />
      </div>

      <div className="relative mx-auto w-full max-w-4xl">
        <motion.div
          initial="hidden"
          whileInView="visible"
          viewport={viewportOnce}
          variants={staggerContainer}
          className="relative mx-auto overflow-hidden rounded-3xl border border-primary/20 bg-gradient-to-br from-primary via-medical-600 to-teal-600 p-8 text-white shadow-soft-lg sm:p-12 lg:p-14"
        >
          <div
            aria-hidden
            className="pointer-events-none absolute -right-16 -top-16 h-56 w-56 rounded-full bg-white/15 blur-2xl"
          />
          <div
            aria-hidden
            className="pointer-events-none absolute -bottom-20 -left-10 h-48 w-48 rounded-full bg-teal-300/20 blur-2xl"
          />

          <div className="relative mx-auto flex max-w-2xl flex-col items-center text-center">
            <motion.div
              variants={fadeUp}
              className="mb-5 flex h-12 w-12 items-center justify-center rounded-2xl bg-white/15 backdrop-blur-sm"
            >
              <HeartHandshake className="h-6 w-6" />
            </motion.div>

            <motion.h2
              variants={fadeUp}
              className="text-balance text-3xl font-bold tracking-tight sm:text-4xl"
            >
              Ready to take control of your health data?
            </motion.h2>

            <motion.p
              variants={fadeUp}
              className="mt-4 text-balance text-base text-white/90 sm:text-lg"
            >
              Join as a patient, doctor, or hospital admin. No jargon required —
              start with a free demo account in under a minute.
            </motion.p>

            <motion.div
              variants={fadeUp}
              className="mt-8 flex w-full flex-col items-center justify-center gap-3 sm:w-auto sm:flex-row"
            >
              <Button
                size="lg"
                className="border-0 bg-white text-primary shadow-soft hover:bg-white/95"
                asChild
              >
                <Link
                  href="/register"
                  className="inline-flex items-center gap-2"
                >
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
                <Link href="/login">Sign in to demo</Link>
              </Button>
            </motion.div>

            <motion.p
              variants={fadeUp}
              className="mt-6 max-w-md text-xs text-white/75 sm:text-sm"
            >
              Password for all demos: Demo1234 · Patient, doctor & hospital
              roles included
            </motion.p>
          </div>
        </motion.div>
      </div>
    </section>
  );
}
