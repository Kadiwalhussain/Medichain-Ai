"use client";

import { motion } from "framer-motion";

import { fadeUp, viewportOnce } from "@/lib/motion";

export function Philosophy() {
  return (
    <section
      id="philosophy"
      className="relative overflow-hidden py-24 sm:py-32 lg:py-40"
    >
      {/* Subtle animated background */}
      <div aria-hidden className="pointer-events-none absolute inset-0 -z-10">
        <div className="absolute inset-0 bg-muted/20" />
        <motion.div
          className="absolute left-1/2 top-1/2 h-[min(80vw,520px)] w-[min(80vw,520px)] -translate-x-1/2 -translate-y-1/2 rounded-full bg-primary/10 blur-[100px]"
          animate={{
            scale: [1, 1.15, 1],
            opacity: [0.4, 0.7, 0.4],
          }}
          transition={{ duration: 8, repeat: Infinity, ease: "easeInOut" }}
        />
        <motion.div
          className="absolute left-[30%] top-[40%] h-[min(50vw,320px)] w-[min(50vw,320px)] -translate-x-1/2 -translate-y-1/2 rounded-full bg-accent/10 blur-[80px]"
          animate={{
            scale: [1.1, 0.95, 1.1],
            x: [0, 30, 0],
            opacity: [0.3, 0.55, 0.3],
          }}
          transition={{ duration: 10, repeat: Infinity, ease: "easeInOut" }}
        />
        {/* Soft orbiting dots */}
        {[0, 1, 2, 3].map((i) => (
          <motion.span
            key={i}
            className="absolute left-1/2 top-1/2 h-1.5 w-1.5 rounded-full bg-primary/40"
            animate={{
              x: [
                Math.cos((i * Math.PI) / 2) * 120,
                Math.cos((i * Math.PI) / 2 + Math.PI) * 120,
                Math.cos((i * Math.PI) / 2 + Math.PI * 2) * 120,
              ],
              y: [
                Math.sin((i * Math.PI) / 2) * 60,
                Math.sin((i * Math.PI) / 2 + Math.PI) * 60,
                Math.sin((i * Math.PI) / 2 + Math.PI * 2) * 60,
              ],
              opacity: [0.2, 0.7, 0.2],
            }}
            transition={{
              duration: 12 + i * 2,
              repeat: Infinity,
              ease: "linear",
            }}
          />
        ))}
      </div>

      <div className="mx-auto max-w-5xl px-4 text-center sm:px-6 lg:px-8">
        <motion.p
          initial="hidden"
          whileInView="visible"
          viewport={viewportOnce}
          variants={fadeUp}
          className="mb-6 text-xs font-semibold uppercase tracking-[0.22em] text-primary"
        >
          Core philosophy
        </motion.p>
        <motion.h2
          initial="hidden"
          whileInView="visible"
          viewport={viewportOnce}
          variants={fadeUp}
          className="text-balance font-display text-4xl font-bold text-foreground sm:text-5xl"
        >
          Your Health.{" "}
          <span className="bg-gradient-medical bg-clip-text text-transparent">
            Your Data.
          </span>{" "}
          Your Control.
        </motion.h2>
        <motion.p
          initial="hidden"
          whileInView="visible"
          viewport={viewportOnce}
          variants={fadeUp}
          className="mx-auto mt-8 max-w-prose text-balance text-base text-muted-foreground sm:text-lg"
        >
          We believe medical records should move with the patient, not the
          portal. Technology should make consent effortless, integrity
          verifiable, and care continuous — without asking you to trust a black
          box.
        </motion.p>
      </div>
    </section>
  );
}
