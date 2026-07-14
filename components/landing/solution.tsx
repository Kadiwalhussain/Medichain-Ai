"use client";

import { motion, useInView } from "framer-motion";
import { Brain, Link2, Lock } from "lucide-react";
import { useRef } from "react";

import { SectionHeading } from "@/components/landing/section-heading";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { viewportOnce } from "@/lib/motion";
import { cn } from "@/lib/utils";

const steps = [
  {
    step: "01",
    icon: Link2,
    title: "Blockchain permissions",
    description:
      "Access grants live on-chain as transparent, auditable rules. You decide which wallet, clinic, or emergency role can open which record — and revoke it instantly.",
    detail: "Smart contracts · Granular scopes · Immutable audit log",
  },
  {
    step: "02",
    icon: Lock,
    title: "IPFS encrypted storage",
    description:
      "Files never sit in a single hospital silo. Encrypted payloads go to content-addressed storage; only authorized parties hold the keys to decrypt.",
    detail: "End-to-end encryption · Content addressing · No honeypot DB",
  },
  {
    step: "03",
    icon: Brain,
    title: "AI clinical insights",
    description:
      "With your consent, Mistral AI summarizes history, flags gaps, and prepares shareable briefings for clinicians — faster care without retyping your life story.",
    detail: "Report summaries · Context for visits · You stay in the loop",
  },
] as const;

export function Solution() {
  const lineRef = useRef<HTMLDivElement>(null);
  const lineInView = useInView(lineRef, { once: true, amount: 0.3 });

  return (
    <section
      id="how-it-works"
      className="relative border-y border-border/40 bg-muted/30 py-20 sm:py-24 lg:py-28"
    >
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <SectionHeading
          eyebrow="The solution"
          title="Permissions, storage, and intelligence — one stack"
          description="Blockchain sets the rules. IPFS holds encrypted content. AI turns your history into actionable insight — without giving up control."
        />

        <div ref={lineRef} className="relative mt-14 lg:mt-16">
          {/* Desktop connecting line */}
          <div
            aria-hidden
            className="pointer-events-none absolute left-0 right-0 top-[3.25rem] hidden h-0.5 lg:block"
          >
            <div className="mx-auto h-full w-[calc(100%-8rem)] max-w-4xl overflow-hidden rounded-full bg-border/80">
              <motion.div
                className="h-full origin-left bg-gradient-to-r from-primary via-accent to-primary"
                initial={{ scaleX: 0 }}
                animate={lineInView ? { scaleX: 1 } : { scaleX: 0 }}
                transition={{ duration: 1.2, ease: [0.22, 1, 0.36, 1], delay: 0.2 }}
              />
            </div>
          </div>

          <div className="grid gap-8 lg:grid-cols-3 lg:gap-6">
            {steps.map((item, index) => {
              const Icon = item.icon;
              return (
                <motion.div
                  key={item.step}
                  initial={{ opacity: 0, y: 28 }}
                  whileInView={{ opacity: 1, y: 0 }}
                  viewport={viewportOnce}
                  transition={{
                    duration: 0.55,
                    ease: [0.22, 1, 0.36, 1],
                    delay: index * 0.12,
                  }}
                  className="relative"
                >
                  {/* Mobile vertical connector */}
                  {index < steps.length - 1 && (
                    <div
                      aria-hidden
                      className="absolute left-8 top-16 h-[calc(100%+0.5rem)] w-0.5 bg-border lg:hidden"
                    />
                  )}

                  <Card
                    className={cn(
                      "relative h-full border-border/60 bg-card/90 shadow-soft backdrop-blur-sm",
                      "transition-transform duration-300 hover:-translate-y-1 hover:shadow-soft-lg"
                    )}
                  >
                    <CardHeader className="space-y-4 pb-3">
                      <div className="flex items-center gap-4">
                        <div className="relative z-10 flex h-16 w-16 shrink-0 items-center justify-center rounded-2xl border border-primary/20 bg-background shadow-soft">
                          <div className="flex h-12 w-12 items-center justify-center rounded-xl bg-gradient-medical text-white shadow-glow-primary">
                            <Icon className="h-6 w-6" />
                          </div>
                        </div>
                        <span className="font-mono text-sm font-semibold tracking-widest text-muted-foreground">
                          {item.step}
                        </span>
                      </div>
                      <CardTitle className="text-xl">{item.title}</CardTitle>
                    </CardHeader>
                    <CardContent className="space-y-3">
                      <p className="text-sm leading-relaxed text-muted-foreground">
                        {item.description}
                      </p>
                      <p className="text-xs font-medium text-primary/90">
                        {item.detail}
                      </p>
                    </CardContent>
                  </Card>
                </motion.div>
              );
            })}
          </div>
        </div>
      </div>
    </section>
  );
}
