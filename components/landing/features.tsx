"use client";

import { motion } from "framer-motion";
import {
  BrainCircuit,
  Fingerprint,
  KeyRound,
  ScrollText,
  ShieldCheck,
  Siren,
} from "lucide-react";

import { SectionHeading } from "@/components/landing/section-heading";
import { fadeUp, staggerContainer, viewportOnce } from "@/lib/motion";

const features = [
  {
    icon: Fingerprint,
    title: "You own your records",
    description:
      "Your files live in your vault — not locked inside one hospital system. Take them with you when you change doctors.",
    tone: "from-blue-500/15 to-sky-500/10 text-blue-600 dark:text-sky-300",
  },
  {
    icon: KeyRound,
    title: "Share only what you want",
    description:
      "Give a specialist one lab result, or your full history to your family doctor. Change or stop access anytime.",
    tone: "from-violet-500/15 to-indigo-500/10 text-violet-600 dark:text-violet-300",
  },
  {
    icon: Siren,
    title: "Emergency ready",
    description:
      "Set critical info for ER teams (allergies, meds, contacts). Time-limited access when every minute matters.",
    tone: "from-rose-500/15 to-orange-500/10 text-rose-600 dark:text-rose-300",
  },
  {
    icon: BrainCircuit,
    title: "AI in plain English",
    description:
      "Understand labs and reports without medical jargon. Ask follow-up questions — always with a clear medical disclaimer.",
    tone: "from-teal-500/15 to-emerald-500/10 text-teal-700 dark:text-teal-300",
  },
  {
    icon: ScrollText,
    title: "Full activity history",
    description:
      "See who opened what, and when. Transparent logs help you and your care team stay aligned.",
    tone: "from-amber-500/15 to-yellow-500/10 text-amber-700 dark:text-amber-300",
  },
  {
    icon: ShieldCheck,
    title: "Protected by design",
    description:
      "Files are encrypted before they leave your device. The system is built so only people you allow can unlock them.",
    tone: "from-primary/15 to-medical-500/10 text-primary",
  },
] as const;

export function Features() {
  return (
    <section id="features" className="relative py-20 sm:py-24 lg:py-28">
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <SectionHeading
          eyebrow="Features"
          title="Everything you need — nothing you don’t"
          description="Simple for families. Powerful for clinics. One place for records, permissions, and insights."
        />

        <motion.div
          initial="hidden"
          whileInView="visible"
          viewport={viewportOnce}
          variants={staggerContainer}
          className="mt-12 grid gap-4 sm:grid-cols-2 lg:grid-cols-3"
        >
          {features.map((feature) => {
            const Icon = feature.icon;
            return (
              <motion.div
                key={feature.title}
                variants={fadeUp}
                whileHover={{ y: -3 }}
                className="group rounded-2xl border border-border/60 bg-card/80 p-6 shadow-soft backdrop-blur-sm transition-shadow hover:shadow-soft-lg dark:bg-card/50"
              >
                <span
                  className={`mb-4 inline-flex h-12 w-12 items-center justify-center rounded-2xl bg-gradient-to-br ${feature.tone}`}
                >
                  <Icon className="h-6 w-6" strokeWidth={1.75} />
                </span>
                <h3 className="text-lg font-semibold text-foreground">
                  {feature.title}
                </h3>
                <p className="mt-2 text-sm leading-relaxed text-muted-foreground">
                  {feature.description}
                </p>
              </motion.div>
            );
          })}
        </motion.div>
      </div>
    </section>
  );
}
