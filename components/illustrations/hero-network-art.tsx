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
 * Clean 3×3 hub layout — nothing absolute-scattered:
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
        "relative mx-auto w-full max-w-[420px] select-none",
        className
      )}
      role="img"
      aria-label="Your encrypted vault at the center, connected to hospital, lab, doctor, and specialist with permission"
    >
      {/* Atmosphere */}
      <div
        aria-hidden
        className="pointer-events-none absolute inset-0 rounded-2xl bg-[radial-gradient(ellipse_at_center,_rgba(11,95,255,0.22)_0%,_transparent_65%)]"
      />

      {/*
        Fixed aspect box. SVG uses same 100×100 space as the grid overlay,
        so lines always hit node centers.
      */}
      <div className="relative aspect-square w-full">
        {/* Connection lines — exact geometry */}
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

          {/* Soft orbit rings around hub */}
          <circle
            cx="50"
            cy="50"
            r="22"
            stroke="rgba(59,130,246,0.18)"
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

          {/*
            Node centers (grid cell midpoints in 100-space):
            TL Hospital  ~ 18, 18
            TR Lab       ~ 82, 18
            Hub vault    ~ 50, 50
            BL Doctor    ~ 18, 82
            BR Specialist~ 82, 82
          */}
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
                  strokeWidth="2.2"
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
                    r="1.6"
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

        {/* Floor glow under vault */}
        <div
          aria-hidden
          className="pointer-events-none absolute left-1/2 top-[72%] h-8 w-[42%] -translate-x-1/2 rounded-[100%] bg-primary/30 blur-2xl"
        />

        {/*
          3×3 grid locks every piece into a cell — no scatter.
          Corners = providers, center = vault.
        */}
        <div className="relative z-[1] grid h-full w-full grid-cols-3 grid-rows-3 place-items-center p-2 sm:p-3">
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

          {/* Center vault — spans middle cell only */}
          <div className="col-start-2 row-start-2 flex items-center justify-center">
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
      className={cn("w-[88%] max-w-[6.5rem]", className)}
      initial={reduce ? false : { opacity: 0, scale: 0.75 }}
      animate={{ opacity: 1, scale: 1 }}
      transition={{ duration: 0.5, delay, ease: [0.22, 1, 0.36, 1] }}
      whileHover={reduce ? undefined : { scale: 1.05 }}
    >
      <div className="rounded-2xl border border-white/10 bg-slate-900/85 p-2 shadow-[0_8px_24px_-8px_rgba(0,0,0,0.55)] backdrop-blur-md sm:p-2.5">
        <div
          className={cn(
            "mx-auto flex h-9 w-9 items-center justify-center rounded-xl bg-gradient-to-br text-white shadow-md sm:h-10 sm:w-10",
            accent
          )}
        >
          <Icon className="h-4 w-4 sm:h-5 sm:w-5" strokeWidth={2} />
        </div>
        <p className="mt-1.5 text-center text-[10px] font-semibold leading-tight text-white sm:text-[11px]">
          {label}
        </p>
        <p className="mt-0.5 text-center text-[8px] font-semibold uppercase tracking-[0.12em] text-slate-400 sm:text-[9px]">
          Permissioned
        </p>
      </div>
    </motion.div>
  );
}

function VaultHub({ reduce }: { reduce: boolean }) {
  return (
    <motion.div
      className="relative w-[min(100%,7.75rem)] sm:w-[8.5rem]"
      initial={reduce ? false : { opacity: 0, scale: 0.7 }}
      animate={{ opacity: 1, scale: 1 }}
      transition={{ duration: 0.65, ease: [0.22, 1, 0.36, 1] }}
    >
      {/* Pulse rings — clipped to hub area */}
      {!reduce && (
        <>
          <motion.span
            aria-hidden
            className="absolute inset-[-14%] rounded-[1.75rem] border border-blue-400/35"
            animate={{ scale: [1, 1.14], opacity: [0.45, 0] }}
            transition={{ duration: 2.2, repeat: Infinity, ease: "easeOut" }}
          />
          <motion.span
            aria-hidden
            className="absolute inset-[-6%] rounded-[1.6rem] border border-teal-400/30"
            animate={{ scale: [1, 1.1], opacity: [0.4, 0] }}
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
        className="relative overflow-hidden rounded-[1.35rem] bg-gradient-to-br from-[#0B5FFF] via-[#1570ff] to-[#00C2A8] p-3 shadow-[0_16px_40px_-10px_rgba(11,95,255,0.65)] sm:p-3.5"
        animate={
          reduce
            ? undefined
            : {
                y: [0, -4, 0],
              }
        }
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

        <div className="relative mx-auto flex h-12 w-12 items-center justify-center rounded-2xl bg-white shadow-inner sm:h-14 sm:w-14">
          <svg
            viewBox="0 0 48 48"
            className="h-8 w-8 text-[#0B5FFF] sm:h-9 sm:w-9"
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
          <span className="absolute -bottom-1 -right-1 flex h-5 w-5 items-center justify-center rounded-full bg-gradient-to-br from-teal-400 to-emerald-500 text-white shadow-md ring-2 ring-white sm:h-6 sm:w-6">
            <Lock className="h-2.5 w-2.5 sm:h-3 sm:w-3" strokeWidth={2.75} />
          </span>
        </div>

        <p className="relative mt-2 text-center text-[11px] font-bold tracking-wide text-white sm:mt-2.5 sm:text-xs">
          Your vault
        </p>
        <p className="relative mt-0.5 flex items-center justify-center gap-1 text-[8px] font-medium text-white/90 sm:text-[9px]">
          <ShieldCheck className="h-2.5 w-2.5 shrink-0 sm:h-3 sm:w-3" />
          <span>Encrypted · You control</span>
        </p>
      </motion.div>
    </motion.div>
  );
}
