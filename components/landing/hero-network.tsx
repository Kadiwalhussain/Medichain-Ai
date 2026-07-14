"use client";

import { motion } from "framer-motion";
import {
  Building2,
  FlaskConical,
  HeartPulse,
  Stethoscope,
  UserRound,
} from "lucide-react";

const nodes: {
  id: string;
  label: string;
  Icon: typeof UserRound;
  x: number;
  y: number;
  primary?: boolean;
}[] = [
  {
    id: "patient",
    label: "You",
    Icon: UserRound,
    x: 50,
    y: 50,
    primary: true,
  },
  {
    id: "hospital",
    label: "Hospital",
    Icon: Building2,
    x: 18,
    y: 22,
  },
  {
    id: "lab",
    label: "Lab",
    Icon: FlaskConical,
    x: 82,
    y: 22,
  },
  {
    id: "doctor",
    label: "Doctor",
    Icon: Stethoscope,
    x: 18,
    y: 78,
  },
  {
    id: "specialist",
    label: "Specialist",
    Icon: HeartPulse,
    x: 82,
    y: 78,
  },
];

const edges: [string, string][] = [
  ["patient", "hospital"],
  ["patient", "lab"],
  ["patient", "doctor"],
  ["patient", "specialist"],
  ["hospital", "lab"],
  ["doctor", "specialist"],
];

function getNode(id: string) {
  return nodes.find((n) => n.id === id)!;
}

export function HeroNetwork() {
  return (
    <div className="relative mx-auto aspect-square w-full max-w-[420px] sm:max-w-[480px]">
      {/* Soft glow behind network */}
      <div
        aria-hidden
        className="absolute inset-[12%] rounded-full bg-primary/15 blur-3xl dark:bg-primary/20"
      />
      <div
        aria-hidden
        className="absolute inset-[25%] rounded-full bg-accent/10 blur-2xl"
      />

      <svg
        viewBox="0 0 100 100"
        className="absolute inset-0 h-full w-full overflow-visible"
        aria-hidden
      >
        <defs>
          <linearGradient id="edgeGradient" x1="0%" y1="0%" x2="100%" y2="0%">
            <stop offset="0%" stopColor="hsl(217 100% 52%)" stopOpacity="0.15" />
            <stop offset="50%" stopColor="hsl(172 100% 38%)" stopOpacity="0.85" />
            <stop offset="100%" stopColor="hsl(217 100% 52%)" stopOpacity="0.15" />
          </linearGradient>
        </defs>

        {edges.map(([from, to], i) => {
          const a = getNode(from);
          const b = getNode(to);
          return (
            <g key={`${from}-${to}`}>
              <line
                x1={a.x}
                y1={a.y}
                x2={b.x}
                y2={b.y}
                stroke="hsl(var(--border))"
                strokeWidth="0.4"
                opacity="0.7"
              />
              <motion.line
                x1={a.x}
                y1={a.y}
                x2={b.x}
                y2={b.y}
                stroke="url(#edgeGradient)"
                strokeWidth="0.55"
                strokeLinecap="round"
                initial={{ pathLength: 0, opacity: 0 }}
                animate={{
                  pathLength: [0, 1, 1, 0],
                  opacity: [0, 0.9, 0.9, 0],
                }}
                transition={{
                  duration: 3.2,
                  delay: i * 0.45,
                  repeat: Infinity,
                  ease: "easeInOut",
                }}
              />
            </g>
          );
        })}
      </svg>

      {nodes.map((node, i) => {
        const Icon = node.Icon;
        return (
          <motion.div
            key={node.id}
            className="absolute -translate-x-1/2 -translate-y-1/2"
            style={{ left: `${node.x}%`, top: `${node.y}%` }}
            initial={{ opacity: 0, scale: 0.6 }}
            animate={{
              opacity: 1,
              scale: 1,
              y: [0, node.primary ? -6 : -4, 0],
            }}
            transition={{
              opacity: { duration: 0.5, delay: 0.15 + i * 0.08 },
              scale: { duration: 0.5, delay: 0.15 + i * 0.08 },
              y: {
                duration: 3.5 + i * 0.35,
                repeat: Infinity,
                ease: "easeInOut",
                delay: i * 0.2,
              },
            }}
          >
            <div
              className={
                node.primary
                  ? "relative flex h-16 w-16 flex-col items-center justify-center rounded-2xl border border-primary/30 bg-gradient-medical text-white shadow-glow-primary sm:h-[4.5rem] sm:w-[4.5rem]"
                  : "flex h-12 w-12 flex-col items-center justify-center rounded-xl border border-border/70 bg-card/90 text-primary shadow-soft backdrop-blur-md sm:h-14 sm:w-14 dark:bg-card/80"
              }
            >
              {node.primary && (
                <motion.span
                  aria-hidden
                  className="absolute inset-0 rounded-2xl bg-primary/40"
                  animate={{ scale: [1, 1.35, 1], opacity: [0.45, 0, 0.45] }}
                  transition={{ duration: 2.4, repeat: Infinity, ease: "easeOut" }}
                />
              )}
              <Icon
                className={
                  node.primary
                    ? "relative h-7 w-7 sm:h-8 sm:w-8"
                    : "h-5 w-5 sm:h-6 sm:w-6"
                }
              />
            </div>
            <p
              className={
                node.primary
                  ? "mt-2 text-center text-xs font-semibold text-foreground sm:text-sm"
                  : "mt-1.5 text-center text-[10px] font-medium text-muted-foreground sm:text-xs"
              }
            >
              {node.label}
            </p>
          </motion.div>
        );
      })}
    </div>
  );
}
