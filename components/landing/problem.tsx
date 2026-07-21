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
    title: "Records are scattered",
    description:
      "Labs, clinics, and hospitals each keep their own copy. Switching doctors often means retelling your story from scratch.",
    accent: "bg-primary/10 text-primary",
  },
  {
    icon: LockKeyhole,
    title: "Hard to keep private",
    description:
      "Big databases can be targets. You rarely know who held your data — or when something went wrong.",
    accent: "bg-destructive/10 text-destructive",
  },
  {
    icon: FolderOpen,
    title: "You don’t really own them",
    description:
      "Your health story lives in someone else’s system. Exporting a full history or stopping access is still too hard.",
    accent: "bg-medical-500/10 text-medical-700 dark:text-medical-300",
  },
  {
    icon: AlertTriangle,
    title: "Trust is hard to verify",
    description:
      "When records can be altered or incomplete, patients and clinicians lose time — and sometimes safety.",
    accent: "bg-accent/10 text-accent",
  },
] as const;

export function Problem() {
  return (
    <section id="problem" className="relative py-20 sm:py-24 lg:py-28">
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <SectionHeading
          eyebrow="Why it matters"
          title="Healthcare data is hard for everyone"
          description="Patients feel lost. Doctors lack history. Hospitals juggle systems. MediChain is designed to fix that — together."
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
                <Card className="h-full border-border/60 bg-card/80 shadow-soft backdrop-blur-sm transition-shadow hover:shadow-soft-lg dark:bg-card/50">
                  <CardHeader className="pb-3">
                    <div
                      className={`mb-3 flex h-11 w-11 items-center justify-center rounded-2xl ${item.accent}`}
                    >
                      <Icon className="h-5 w-5" strokeWidth={1.75} />
                    </div>
                    <CardTitle className="text-base sm:text-lg">
                      {item.title}
                    </CardTitle>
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
