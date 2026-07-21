"use client";

import { motion } from "framer-motion";
import { Boxes, Link2, Shield } from "lucide-react";

const blocks = [
  { h: "0x9f2c…a1", label: "UPLOAD", color: "from-blue-500 to-cyan-400" },
  { h: "0x3e81…b7", label: "GRANT", color: "from-violet-500 to-blue-400" },
  { h: "0xc04d…e2", label: "PIN", color: "from-teal-400 to-emerald-400" },
  { h: "0x1ab9…88", label: "AUDIT", color: "from-sky-400 to-indigo-400" },
];

/** Animated “blocks” stacking like a mini chain beside hero copy */
export function LiveBlocks() {
  return (
    <div className="mt-8 flex w-full flex-col gap-2 sm:max-w-md">
      <div className="mb-1 flex items-center gap-2 font-mono text-[10px] uppercase tracking-[0.2em] text-sky-300/60">
        <Boxes className="h-3.5 w-3.5" />
        Chain activity · live demo
      </div>
      <div className="relative flex flex-col gap-2">
        {blocks.map((b, i) => (
          <motion.div
            key={b.h}
            initial={{ opacity: 0, x: -24 }}
            animate={{ opacity: 1, x: 0 }}
            transition={{ delay: 0.4 + i * 0.12, duration: 0.5 }}
            className="group relative flex items-center gap-3 overflow-hidden rounded-xl border border-white/10 bg-white/[0.04] px-3 py-2.5 backdrop-blur-md"
          >
            <motion.span
              className={`h-9 w-9 shrink-0 rounded-lg bg-gradient-to-br ${b.color} opacity-90 shadow-lg`}
              animate={{ boxShadow: ["0 0 0 0 rgba(59,130,246,0)", "0 0 16px 2px rgba(59,130,246,0.35)", "0 0 0 0 rgba(59,130,246,0)"] }}
              transition={{ duration: 2.4, repeat: Infinity, delay: i * 0.4 }}
            />
            <div className="min-w-0 flex-1">
              <div className="flex items-center gap-2">
                <span className="rounded-full bg-white/10 px-2 py-0.5 text-[9px] font-bold uppercase tracking-wider text-white/90">
                  {b.label}
                </span>
                <Link2 className="h-3 w-3 text-teal-400/80" />
              </div>
              <p className="mt-0.5 font-mono text-[11px] text-sky-100/70">{b.h}</p>
            </div>
            <Shield className="h-4 w-4 shrink-0 text-teal-400/50" />
            <motion.div
              aria-hidden
              className="pointer-events-none absolute inset-0 bg-gradient-to-r from-transparent via-white/10 to-transparent"
              initial={{ x: "-100%" }}
              animate={{ x: "100%" }}
              transition={{
                duration: 2.2,
                delay: 1 + i * 0.5,
                repeat: Infinity,
                repeatDelay: 3,
              }}
            />
          </motion.div>
        ))}
      </div>
    </div>
  );
}
