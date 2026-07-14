"use client";

/**
 * Lightweight wrapper — full Framer remount animations made every
 * dashboard click feel laggy. Prefer CSS fade for snappiness.
 */
export function PageTransition({ children }: { children: React.ReactNode }) {
  return (
    <div className="min-h-[calc(100vh-4rem)] w-full max-w-full animate-in fade-in duration-150">
      {children}
    </div>
  );
}
