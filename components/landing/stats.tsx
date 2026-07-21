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
    sublabel: "You decide who gets access",
  },
  {
    id: "roles",
    target: 3,
    suffix: "",
    label: "Roles supported",
    sublabel: "Patients · Doctors · Hospitals",
  },
  {
    id: "audit",
    target: 100,
    suffix: "%",
    label: "Access is logged",
    sublabel: "See activity anytime",
  },
  {
    id: "sensitive",
    target: 0,
    suffix: "",
    label: "Guesswork required",
    sublabel: "Plain language + clear controls",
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
  const value = useCountUp(ref, target, { duration: 1.4 });

  return (
    <motion.div
      ref={ref}
      variants={fadeUp}
      className="flex flex-col items-center rounded-2xl border border-border/50 bg-card/70 px-4 py-8 text-center shadow-soft backdrop-blur-sm dark:bg-card/40"
    >
      <p className="bg-gradient-to-r from-primary to-teal-500 bg-clip-text text-4xl font-bold tracking-tight text-transparent sm:text-5xl">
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
    <section id="security" className="relative overflow-hidden py-16 sm:py-20">
      <motion.div
        initial="hidden"
        whileInView="visible"
        viewport={viewportOnce}
        variants={staggerContainer}
        className="relative mx-auto grid max-w-7xl grid-cols-2 gap-3 px-4 sm:px-6 lg:grid-cols-4 lg:gap-4 lg:px-8"
      >
        {stats.map((stat) => (
          <StatItem key={stat.id} {...stat} />
        ))}
      </motion.div>
    </section>
  );
}
