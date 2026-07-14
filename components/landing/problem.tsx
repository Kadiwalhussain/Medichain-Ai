"use client";

import { motion } from "framer-motion";
import {
  AlertTriangle,
  FolderOpen,
  LockKeyhole,
  Unlink,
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

const problems = [
  {
    icon: Unlink,
    title: "Fragmented records",
    description:
      "Labs, clinics, and hospitals each keep their own copy. When you switch providers, critical history stays behind — or arrives late as a fax stack.",
    accent: "text-primary bg-primary/10",
  },
  {
    icon: LockKeyhole,
    title: "Security risk",
    description:
      "Centralized databases are honeypots. One breach can expose millions of charts. You rarely know who held your data — or when it leaked.",
    accent: "text-destructive bg-destructive/10",
  },
  {
    icon: FolderOpen,
    title: "No true ownership",
    description:
      "Your health story lives in someone else’s system. Revoking access, exporting a full history, or proving consent is still friction, not a right.",
    accent: "text-medical-600 bg-medical-500/10 dark:text-medical-400",
  },
  {
    icon: AlertTriangle,
    title: "Healthcare fraud",
    description:
      "Altered claims, phantom procedures, and unverifiable histories cost the system billions — and put patients at risk when records can’t be trusted.",
    accent: "text-accent bg-accent/10",
  },
] as const;

export function Problem() {
  return (
    <section id="problem" className="relative py-20 sm:py-24 lg:py-28">
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <SectionHeading
          eyebrow="The problem"
          title="Healthcare data is broken — and patients pay for it"
          description="Today’s systems were built for institutions, not individuals. MediChain AI exists to reverse that model."
        />

        <motion.div
          initial="hidden"
          whileInView="visible"
          viewport={viewportOnce}
          variants={staggerContainer}
          className="mt-12 grid gap-5 sm:grid-cols-2 lg:grid-cols-4"
        >
          {problems.map((item) => {
            const Icon = item.icon;
            return (
              <motion.div key={item.title} variants={fadeUp}>
                <Card className="h-full border-border/60 bg-card/80 transition-shadow duration-300 hover:shadow-soft-lg">
                  <CardHeader className="pb-3">
                    <div
                      className={`mb-3 flex h-11 w-11 items-center justify-center rounded-soft ${item.accent}`}
                    >
                      <Icon className="h-5 w-5" />
                    </div>
                    <CardTitle>{item.title}</CardTitle>
                  </CardHeader>
                  <CardContent>
                    <CardDescription className="text-sm leading-relaxed">
                      {item.description}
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
