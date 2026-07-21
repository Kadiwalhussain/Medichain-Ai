"use client";

import { motion } from "framer-motion";

const ROWS = [
  [
    "0x7f3a…c91e · GRANT",
    "block #18,442,901",
    "CID bafy…k2m9 pinned",
    "EMERGENCY claim 3600s",
    "AES-GCM wrap · RECORD_KEK",
    "audit: VIEW · doctor",
  ],
  [
    "0x2b11…a04d · REVOKE",
    "ipfsCidHash 0x9e…",
    "Pixtral OCR · lab panel",
    "hasAccess → true",
    "polygon Amoy · confirmed",
    "patient vault · sealed",
  ],
];

function Marquee({
  items,
  reverse,
  duration = 40,
}: {
  items: string[];
  reverse?: boolean;
  duration?: number;
}) {
  const loop = [...items, ...items, ...items];
  return (
    <div className="flex overflow-hidden">
      <motion.div
        className="flex shrink-0 gap-8 whitespace-nowrap py-2 pr-8 font-mono text-[11px] tracking-wide text-sky-200/50 sm:text-xs"
        animate={{ x: reverse ? ["-33.333%", "0%"] : ["0%", "-33.333%"] }}
        transition={{ duration, repeat: Infinity, ease: "linear" }}
      >
        {loop.map((t, i) => (
          <span key={i} className="inline-flex items-center gap-2">
            <span className="h-1 w-1 rounded-full bg-teal-400/70 shadow-[0_0_6px_rgba(45,212,191,0.8)]" />
            {t}
          </span>
        ))}
      </motion.div>
    </div>
  );
}

/** Live-looking dual-row chain activity ticker */
export function ChainTicker() {
  return (
    <div className="relative border-y border-white/5 bg-black/40 backdrop-blur-md">
      <div
        aria-hidden
        className="pointer-events-none absolute inset-y-0 left-0 z-10 w-16 bg-gradient-to-r from-[#030712] to-transparent sm:w-24"
      />
      <div
        aria-hidden
        className="pointer-events-none absolute inset-y-0 right-0 z-10 w-16 bg-gradient-to-l from-[#030712] to-transparent sm:w-24"
      />
      <Marquee items={ROWS[0]!} duration={38} />
      <Marquee items={ROWS[1]!} reverse duration={48} />
    </div>
  );
}
