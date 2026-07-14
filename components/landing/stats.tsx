"use client";

import { useRef } from "react";
import { motion } from "framer-motion";

import { useCountUp } from "@/hooks/use-count-up";
import { fadeUp, staggerContainer, viewportOnce } from "@/lib/motion";

const stats = [
  {
    id: "owned",
    target: 100,
    suffix: "%",
    label: "Patient-owned records",
    sublabel: "You hold the keys — always",
  },
  {
    id: "spof",
    target: 0,
    suffix: "",
    label: "Single points of failure",
    sublabel: "Distributed storage + chain permissions",
  },
  {
    id: "audit",
    target: 100,
    suffix: "%",
    label: "Access events auditable",
    sublabel: "Grants and revokes, on the record",
  },
  {
    id: "sensitive",
    target: 0,
    suffix: "",
    label: "Sensitive content on-chain",
    sublabel: "Metadata only — clinical data stays encrypted",
  },
] as const;

function StatItem({
  target,
  suffix,
  label,
  sublabel,
}: {
  target: number;
  suffix: string;
  label: string;
  sublabel: string;
}) {
  const ref = useRef<HTMLDivElement>(null);
  const value = useCountUp(ref, target, { duration: 1.5 });

  return (
    <motion.div
      ref={ref}
      variants={fadeUp}
      className="flex flex-col items-center px-4 py-6 text-center sm:py-2"
    >
      <p className="bg-gradient-medical bg-clip-text text-4xl font-bold tracking-tight text-transparent sm:text-5xl">
        {value}
        {suffix}
      </p>
      <p className="mt-2 text-sm font-semibold text-foreground sm:text-base">
        {label}
      </p>
      <p className="mt-1 max-w-[14rem] text-xs text-muted-foreground sm:text-sm">
        {sublabel}
      </p>
    </motion.div>
  );
}

export function Stats() {
  return (
    <section
      id="security"
      className="relative overflow-hidden border-y border-border/40 bg-gradient-to-br from-primary/5 via-background to-accent/5 py-14 sm:py-16"
    >
      <div
        aria-hidden
        className="pointer-events-none absolute inset-0 opacity-40"
        style={{
          backgroundImage:
            "radial-gradient(circle at 20% 50%, hsl(217 100% 52% / 0.08), transparent 40%), radial-gradient(circle at 80% 50%, hsl(172 100% 38% / 0.08), transparent 40%)",
        }}
      />

      <motion.div
        initial="hidden"
        whileInView="visible"
        viewport={viewportOnce}
        variants={staggerContainer}
        className="relative mx-auto grid max-w-7xl grid-cols-2 gap-2 px-4 sm:px-6 lg:grid-cols-4 lg:gap-4 lg:px-8"
      >
        {stats.map((stat) => (
          <StatItem key={stat.id} {...stat} />
        ))}
      </motion.div>
    </section>
  );
}
