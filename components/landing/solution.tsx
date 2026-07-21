"use client";

import { motion, useInView } from "framer-motion";
import { Brain, LockKeyhole, UserCheck } from "lucide-react";
import { useRef } from "react";

import { SectionHeading } from "@/components/landing/section-heading";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { viewportOnce } from "@/lib/motion";
import { cn } from "@/lib/utils";

const steps = [
  {
    step: "1",
    icon: LockKeyhole,
    title: "Store safely",
    description:
      "Upload records from your phone or computer. They’re encrypted so only people you allow can open them.",
    detail: "Private vault · Encrypted files · Cloud backup option",
  },
  {
    step: "2",
    icon: UserCheck,
    title: "Share with permission",
    description:
      "Invite a doctor or hospital for a visit. Set what they can see and for how long. Revoke access when you’re done.",
    detail: "Clear permissions · Activity log · Emergency card",
  },
  {
    step: "3",
    icon: Brain,
    title: "Understand with AI",
    description:
      "Get plain-language summaries of labs and reports. Prepare questions for your next appointment — with guidance, not diagnoses.",
    detail: "On-demand AI · Easy language · Medical disclaimer always shown",
  },
] as const;

export function Solution() {
  const lineRef = useRef<HTMLDivElement>(null);
  const lineInView = useInView(lineRef, { once: true, amount: 0.3 });

  return (
    <section
      id="how-it-works"
      className="relative border-y border-border/50 bg-muted/30 py-20 sm:py-24 lg:py-28 dark:bg-muted/15"
    >
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <SectionHeading
          eyebrow="How it works"
          title="Three simple steps"
          description="Whether you’re a patient organizing family records or a clinic coordinating care — the flow stays clear."
        />

        <div ref={lineRef} className="relative mt-14 lg:mt-16">
          <div
            aria-hidden
            className="pointer-events-none absolute left-0 right-0 top-[3.25rem] hidden h-0.5 lg:block"
          >
            <div className="mx-auto h-full w-[calc(100%-8rem)] max-w-4xl overflow-hidden rounded-full bg-border">
              <motion.div
                className="h-full origin-left bg-gradient-to-r from-primary via-teal-500 to-primary"
                initial={{ scaleX: 0 }}
                animate={lineInView ? { scaleX: 1 } : { scaleX: 0 }}
                transition={{
                  duration: 1.1,
                  ease: [0.22, 1, 0.36, 1],
                  delay: 0.15,
                }}
              />
            </div>
          </div>

          <div className="grid gap-8 lg:grid-cols-3 lg:gap-6">
            {steps.map((item, index) => {
              const Icon = item.icon;
              return (
                <motion.div
                  key={item.step}
                  initial={{ opacity: 0, y: 24 }}
                  whileInView={{ opacity: 1, y: 0 }}
                  viewport={viewportOnce}
                  transition={{
                    duration: 0.5,
                    ease: [0.22, 1, 0.36, 1],
                    delay: index * 0.1,
                  }}
                  className="relative"
                >
                  {index < steps.length - 1 && (
                    <div
                      aria-hidden
                      className="absolute left-8 top-16 h-[calc(100%+0.5rem)] w-0.5 bg-border lg:hidden"
                    />
                  )}

                  <Card
                    className={cn(
                      "relative h-full border-border/60 bg-card/90 shadow-soft backdrop-blur-sm dark:bg-card/60",
                      "transition-transform duration-300 hover:-translate-y-1 hover:shadow-soft-lg"
                    )}
                  >
                    <CardHeader className="space-y-4 pb-3">
                      <div className="flex items-center gap-4">
                        <div className="relative z-10 flex h-16 w-16 shrink-0 items-center justify-center rounded-2xl border border-primary/15 bg-background shadow-soft">
                          <div className="flex h-12 w-12 items-center justify-center rounded-xl bg-gradient-to-br from-primary to-teal-500 text-white shadow-soft">
                            <Icon className="h-6 w-6" strokeWidth={1.75} />
                          </div>
                        </div>
                        <span className="flex h-8 w-8 items-center justify-center rounded-full bg-muted text-sm font-bold text-muted-foreground">
                          {item.step}
                        </span>
                      </div>
                      <CardTitle className="text-xl">{item.title}</CardTitle>
                    </CardHeader>
                    <CardContent className="space-y-3">
                      <p className="text-sm leading-relaxed text-muted-foreground">
                        {item.description}
                      </p>
                      <p className="text-xs font-medium text-primary">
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
