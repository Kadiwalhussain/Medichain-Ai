"use client";

import { motion, useReducedMotion } from "framer-motion";
import {
  Building2,
  FlaskConical,
  Lock,
  ShieldCheck,
  Stethoscope,
  UserRound,
  type LucideIcon,
} from "lucide-react";

import { cn } from "@/lib/utils";

/**
 * Care network diagram — 3×3 grid, all text center-aligned.
 *
 *   Hospital ····· Lab
 *        ╲   │   ╱
 *         Vault
 *        ╱   │   ╲
 *   Doctor ··· Specialist
 */
export function HeroNetworkArt({ className }: { className?: string }) {
  const reduce = useReducedMotion();

  return (
    <div
      className={cn(
        "relative mx-auto w-full max-w-[400px] select-none",
        className
      )}
      role="img"
      aria-label="Your encrypted vault at the center, connected to hospital, lab, doctor, and specialist with permission"
    >
      <div
        aria-hidden
        className="pointer-events-none absolute inset-0 rounded-2xl bg-[radial-gradient(ellipse_at_center,_rgba(11,95,255,0.14)_0%,_transparent_65%)] dark:bg-[radial-gradient(ellipse_at_center,_rgba(11,95,255,0.22)_0%,_transparent_65%)]"
      />

      <div className="relative aspect-square w-full">
        {/* Connection lines */}
        <svg
          className="pointer-events-none absolute inset-0 h-full w-full"
          viewBox="0 0 100 100"
          fill="none"
          aria-hidden
        >
          <defs>
            <linearGradient id="hnLink" x1="0" y1="0" x2="1" y2="1">
              <stop offset="0%" stopColor="#3b82f6" />
              <stop offset="100%" stopColor="#2dd4bf" />
            </linearGradient>
            <filter id="hnGlow" x="-50%" y="-50%" width="200%" height="200%">
              <feGaussianBlur stdDeviation="1.2" result="b" />
              <feMerge>
                <feMergeNode in="b" />
                <feMergeNode in="SourceGraphic" />
              </feMerge>
            </filter>
          </defs>

          <circle
            cx="50"
            cy="50"
            r="22"
            stroke="rgba(59,130,246,0.16)"
            strokeWidth="0.35"
            strokeDasharray="1.5 2"
          />
          <circle
            cx="50"
            cy="50"
            r="30"
            stroke="rgba(45,212,191,0.12)"
            strokeWidth="0.3"
            strokeDasharray="1 2.5"
          />

          {(
            [
              { id: "h", x: 18, y: 18, delay: 0.1 },
              { id: "l", x: 82, y: 18, delay: 0.2 },
              { id: "d", x: 18, y: 82, delay: 0.3 },
              { id: "s", x: 82, y: 82, delay: 0.4 },
            ] as const
          ).map((n) => {
            const d = `M 50 50 L ${n.x} ${n.y}`;
            return (
              <g key={n.id}>
                <path
                  d={d}
                  stroke="url(#hnLink)"
                  strokeWidth="2"
                  strokeLinecap="round"
                  opacity={0.12}
                />
                <motion.path
                  d={d}
                  stroke="url(#hnLink)"
                  strokeWidth="1.1"
                  strokeLinecap="round"
                  strokeDasharray="3 3"
                  filter="url(#hnGlow)"
                  initial={reduce ? false : { pathLength: 0, opacity: 0 }}
                  animate={{
                    pathLength: 1,
                    opacity: 0.85,
                    ...(reduce ? {} : { strokeDashoffset: [0, -18] }),
                  }}
                  transition={{
                    pathLength: {
                      duration: 0.9,
                      delay: n.delay,
                      ease: "easeOut",
                    },
                    opacity: { duration: 0.5, delay: n.delay },
                    strokeDashoffset: {
                      duration: 2.5,
                      repeat: Infinity,
                      ease: "linear",
                      delay: n.delay,
                    },
                  }}
                />
                {!reduce && (
                  <motion.circle
                    r="1.5"
                    fill="#5eead4"
                    filter="url(#hnGlow)"
                    initial={{ opacity: 0 }}
                    animate={{
                      opacity: [0, 1, 1, 0],
                      cx: [50, n.x],
                      cy: [50, n.y],
                    }}
                    transition={{
                      duration: 2,
                      delay: n.delay + 0.4,
                      repeat: Infinity,
                      repeatDelay: 1.6,
                      ease: "easeInOut",
                    }}
                  />
                )}
              </g>
            );
          })}
        </svg>

        {/* Equal 3×3 cells — every card fills cell and centers content */}
        <div className="relative z-[1] grid h-full w-full grid-cols-3 grid-rows-3 gap-1 p-1.5 sm:gap-2 sm:p-2">
          <NodeCard
            Icon={Building2}
            label="Hospital"
            accent="from-blue-500 to-blue-600"
            delay={0.1}
            reduce={!!reduce}
            className="col-start-1 row-start-1"
          />
          <NodeCard
            Icon={FlaskConical}
            label="Lab"
            accent="from-teal-400 to-cyan-600"
            delay={0.2}
            reduce={!!reduce}
            className="col-start-3 row-start-1"
          />

          <div className="col-start-2 row-start-2 flex h-full w-full items-center justify-center">
            <VaultHub reduce={!!reduce} />
          </div>

          <NodeCard
            Icon={Stethoscope}
            label="Doctor"
            accent="from-violet-500 to-purple-600"
            delay={0.3}
            reduce={!!reduce}
            className="col-start-1 row-start-3"
          />
          <NodeCard
            Icon={UserRound}
            label="Specialist"
            accent="from-emerald-400 to-teal-600"
            delay={0.4}
            reduce={!!reduce}
            className="col-start-3 row-start-3"
          />
        </div>
      </div>
    </div>
  );
}

function NodeCard({
  Icon,
  label,
  accent,
  delay,
  reduce,
  className,
}: {
  Icon: LucideIcon;
  label: string;
  accent: string;
  delay: number;
  reduce: boolean;
  className?: string;
}) {
  return (
    <motion.div
      className={cn(
        "flex h-full w-full min-w-0 items-center justify-center",
        className
      )}
      initial={reduce ? false : { opacity: 0, scale: 0.85 }}
      animate={{ opacity: 1, scale: 1 }}
      transition={{ duration: 0.45, delay, ease: [0.22, 1, 0.36, 1] }}
      whileHover={reduce ? undefined : { scale: 1.04 }}
    >
      {/* Fixed equal card size so all four align */}
      <div className="flex h-[5.75rem] w-[5.5rem] flex-col items-center justify-center rounded-2xl border border-border/60 bg-card px-1.5 py-2 text-center shadow-soft sm:h-[6.25rem] sm:w-[6rem] sm:px-2 dark:border-border/50">
        <div
          className={cn(
            "flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-gradient-to-br text-white shadow-md sm:h-10 sm:w-10",
            accent
          )}
        >
          <Icon className="h-4 w-4 sm:h-[1.15rem] sm:w-[1.15rem]" strokeWidth={2} />
        </div>
        <p className="mt-1.5 w-full truncate text-center text-[11px] font-semibold leading-none tracking-tight text-foreground sm:text-xs">
          {label}
        </p>
        <p className="mt-1 w-full text-center text-[9px] font-medium leading-none tracking-wide text-muted-foreground sm:text-[10px]">
          With you
        </p>
      </div>
    </motion.div>
  );
}

function VaultHub({ reduce }: { reduce: boolean }) {
  return (
    <motion.div
      className="relative flex w-full max-w-[7.25rem] items-center justify-center sm:max-w-[8rem]"
      initial={reduce ? false : { opacity: 0, scale: 0.75 }}
      animate={{ opacity: 1, scale: 1 }}
      transition={{ duration: 0.6, ease: [0.22, 1, 0.36, 1] }}
    >
      {!reduce && (
        <>
          <motion.span
            aria-hidden
            className="absolute inset-[-12%] rounded-[1.75rem] border border-blue-400/30"
            animate={{ scale: [1, 1.12], opacity: [0.4, 0] }}
            transition={{ duration: 2.2, repeat: Infinity, ease: "easeOut" }}
          />
          <motion.span
            aria-hidden
            className="absolute inset-[-5%] rounded-[1.55rem] border border-teal-400/25"
            animate={{ scale: [1, 1.08], opacity: [0.35, 0] }}
            transition={{
              duration: 2.2,
              delay: 0.65,
              repeat: Infinity,
              ease: "easeOut",
            }}
          />
        </>
      )}

      <motion.div
        className="relative flex w-full flex-col items-center justify-center overflow-hidden rounded-[1.25rem] bg-gradient-to-br from-[#0B5FFF] via-[#1570ff] to-[#00C2A8] px-2.5 py-3 text-center shadow-[0_14px_36px_-10px_rgba(11,95,255,0.55)] sm:px-3 sm:py-3.5"
        animate={reduce ? undefined : { y: [0, -3, 0] }}
        transition={{ duration: 3.8, repeat: Infinity, ease: "easeInOut" }}
      >
        {!reduce && (
          <motion.div
            aria-hidden
            className="pointer-events-none absolute inset-0 bg-gradient-to-r from-transparent via-white/15 to-transparent"
            animate={{ x: ["-120%", "120%"] }}
            transition={{
              duration: 2.6,
              repeat: Infinity,
              repeatDelay: 2.4,
              ease: "easeInOut",
            }}
          />
        )}

        {/* Icon block — perfectly centered */}
        <div className="relative mx-auto flex h-11 w-11 items-center justify-center rounded-2xl bg-white shadow-inner sm:h-12 sm:w-12">
          <svg
            viewBox="0 0 48 48"
            className="h-7 w-7 text-[#0B5FFF] sm:h-8 sm:w-8"
            fill="none"
            aria-hidden
          >
            <rect
              x="12"
              y="8"
              width="24"
              height="32"
              rx="4"
              fill="currentColor"
              fillOpacity="0.1"
              stroke="currentColor"
              strokeWidth="2.2"
            />
            <path
              d="M18 18h12M18 24h9M18 30h11"
              stroke="currentColor"
              strokeWidth="2.2"
              strokeLinecap="round"
              opacity="0.55"
            />
          </svg>
          <span className="absolute -bottom-0.5 -right-0.5 flex h-5 w-5 items-center justify-center rounded-full bg-gradient-to-br from-teal-400 to-emerald-500 text-white shadow-md ring-2 ring-white">
            <Lock className="h-2.5 w-2.5" strokeWidth={2.75} />
          </span>
        </div>

        {/* Title — single line, centered */}
        <p className="relative mt-2 w-full text-center text-[11px] font-bold leading-none tracking-wide text-white sm:mt-2.5 sm:text-xs">
          Your vault
        </p>

        {/* Subtitle — two clean centered lines (no awkward wrap) */}
        <div className="relative mt-1.5 flex w-full flex-col items-center gap-0.5">
          <span className="inline-flex items-center justify-center gap-1 text-[9px] font-medium leading-none text-white/95 sm:text-[10px]">
            <ShieldCheck className="h-3 w-3 shrink-0 opacity-90" />
            Encrypted
          </span>
          <span className="text-[9px] font-medium leading-none text-white/85 sm:text-[10px]">
            You control
          </span>
        </div>
      </motion.div>
    </motion.div>
  );
}
