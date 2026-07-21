"use client";

import { motion } from "framer-motion";

import { fadeUp, viewportOnce } from "@/lib/motion";

export function Philosophy() {
  return (
    <section
      id="philosophy"
      className="relative overflow-hidden py-24 sm:py-28 lg:py-32"
    >
      <div aria-hidden className="pointer-events-none absolute inset-0 -z-10">
        <motion.div
          className="absolute left-1/2 top-1/2 h-[min(70vw,420px)] w-[min(70vw,420px)] -translate-x-1/2 -translate-y-1/2 rounded-full bg-primary/10 blur-[100px]"
          animate={{ scale: [1, 1.12, 1], opacity: [0.4, 0.65, 0.4] }}
          transition={{ duration: 8, repeat: Infinity, ease: "easeInOut" }}
        />
      </div>

      <div className="mx-auto max-w-4xl px-4 text-center sm:px-6 lg:px-8">
        <motion.p
          initial="hidden"
          whileInView="visible"
          viewport={viewportOnce}
          variants={fadeUp}
          className="mb-5 text-xs font-semibold uppercase tracking-[0.18em] text-primary"
        >
          Our promise
        </motion.p>
        <motion.h2
          initial="hidden"
          whileInView="visible"
          viewport={viewportOnce}
          variants={fadeUp}
          className="text-balance font-display text-3xl font-bold text-foreground sm:text-4xl md:text-5xl"
        >
          Healthcare tech should feel{" "}
          <span className="bg-gradient-to-r from-primary to-teal-500 bg-clip-text text-transparent">
            human
          </span>
          .
        </motion.h2>
        <motion.p
          initial="hidden"
          whileInView="visible"
          viewport={viewportOnce}
          variants={fadeUp}
          className="mx-auto mt-6 max-w-prose text-balance text-base text-muted-foreground sm:text-lg"
        >
          Whether you’re managing a parent’s reports, preparing for a visit, or
          running a clinic — MediChain keeps the hard security work in the
          background so care stays front and center.
        </motion.p>
      </div>
    </section>
  );
}
