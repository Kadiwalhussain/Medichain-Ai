"use client";

import { motion } from "framer-motion";
import {
  Fingerprint,
  FileSearch,
  KeyRound,
  ScrollText,
  ShieldCheck,
  Siren,
} from "lucide-react";

import { SectionHeading } from "@/components/landing/section-heading";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { fadeUp, staggerContainer, viewportOnce } from "@/lib/motion";

const features = [
  {
    icon: Fingerprint,
    title: "Patient ownership",
    description:
      "Your identity and consent sit at the center. Records follow you — not the institution you visited last Tuesday.",
  },
  {
    icon: Siren,
    title: "Emergency access",
    description:
      "Pre-authorize critical care teams with time-boxed, scope-limited access so life-saving data is available when seconds count.",
  },
  {
    icon: FileSearch,
    title: "AI summaries",
    description:
      "Turn years of labs, imaging notes, and visit history into clear briefings clinicians can act on — generated only with your approval.",
  },
  {
    icon: ScrollText,
    title: "Audit trail",
    description:
      "Every grant, revoke, and read intent is logged. See who requested access, when, and under which permission — no black boxes.",
  },
  {
    icon: KeyRound,
    title: "Granular permissions",
    description:
      "Share a single lab result with a specialist, or a full history with your PCP. Fine-grained scopes beat all-or-nothing portals.",
  },
  {
    icon: ShieldCheck,
    title: "Tamper-proof records",
    description:
      "Content hashes and on-chain references make unauthorized edits detectable. Integrity you can verify, not just trust.",
  },
] as const;

export function Features() {
  return (
    <section id="features" className="relative py-20 sm:py-24 lg:py-28">
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <SectionHeading
          eyebrow="Features"
          title="Everything you need to own your health data"
          description="From day-to-day care to emergency moments — MediChain AI is built for real clinical workflows without sacrificing privacy."
        />

        <motion.div
          initial="hidden"
          whileInView="visible"
          viewport={viewportOnce}
          variants={staggerContainer}
          className="mt-12 grid gap-5 sm:grid-cols-2 lg:grid-cols-3"
        >
          {features.map((feature) => {
            const Icon = feature.icon;
            return (
              <motion.div key={feature.title} variants={fadeUp}>
                <Card className="group h-full border-border/50 bg-card/50 shadow-soft backdrop-blur-xl transition-all duration-300 hover:-translate-y-1.5 hover:border-primary/25 hover:shadow-soft-lg dark:bg-card/40">
                  <CardHeader>
                    <div className="mb-2 flex h-12 w-12 items-center justify-center rounded-soft border border-border/60 bg-background/80 text-primary shadow-soft transition-colors group-hover:border-primary/30 group-hover:bg-primary/10 group-hover:text-primary">
                      <Icon className="h-5 w-5" />
                    </div>
                    <CardTitle className="text-lg">{feature.title}</CardTitle>
                  </CardHeader>
                  <CardContent>
                    <CardDescription className="text-sm leading-relaxed">
                      {feature.description}
                    </CardDescription>
                  </CardContent>
                </Card>
              </motion.div>
            );
          })}
        </motion.div>
      </div>
    </section>
  );
}
