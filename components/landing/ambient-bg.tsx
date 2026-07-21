"use client";

/**
 * Soft dual-mode ambient background — works for patients and clinicians.
 * Light: airy medical blues. Dark: calm deep navy (not cyber-neon).
 */
export function AmbientBg() {
  return (
    <div
      aria-hidden
      className="pointer-events-none fixed inset-0 -z-10 overflow-hidden"
    >
      {/* Base follows theme */}
      <div className="absolute inset-0 bg-background" />

      {/* Soft gradient washes */}
      <div className="absolute -left-[20%] top-[-10%] h-[50vh] w-[55vw] rounded-full bg-primary/[0.12] blur-[100px] dark:bg-primary/[0.14]" />
      <div className="absolute -right-[15%] top-[15%] h-[40vh] w-[45vw] rounded-full bg-teal-500/[0.1] blur-[90px] dark:bg-teal-400/[0.08]" />
      <div className="absolute bottom-[-15%] left-[25%] h-[35vh] w-[40vw] rounded-full bg-sky-400/[0.08] blur-[80px] dark:bg-sky-500/[0.06]" />

      {/* Gentle grid — very subtle */}
      <div
        className="absolute inset-0 opacity-[0.4] dark:opacity-[0.25]"
        style={{
          backgroundImage:
            "radial-gradient(circle at 1px 1px, hsl(var(--border)) 1px, transparent 0)",
          backgroundSize: "32px 32px",
          maskImage:
            "radial-gradient(ellipse 80% 70% at 50% 30%, black 20%, transparent 75%)",
        }}
      />
    </div>
  );
}
