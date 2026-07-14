import { cn } from "@/lib/utils";

/**
 * MediChain brand mark: node/link + pulse/cross in deep blue → teal.
 * Use in navbar, footer, auth shells, and dashboard chrome.
 */
export function BrandMark({
  className,
  size = 36,
}: {
  className?: string;
  size?: number;
}) {
  return (
    <span
      className={cn(
        "inline-flex shrink-0 items-center justify-center rounded-soft bg-gradient-medical shadow-glow-primary",
        className
      )}
      style={{ width: size, height: size }}
      aria-hidden
    >
      <svg
        width={Math.round(size * 0.58)}
        height={Math.round(size * 0.58)}
        viewBox="0 0 32 32"
        fill="none"
        xmlns="http://www.w3.org/2000/svg"
      >
        {/* Link nodes */}
        <circle cx="8" cy="16" r="3.5" fill="white" fillOpacity="0.95" />
        <circle cx="24" cy="16" r="3.5" fill="white" fillOpacity="0.95" />
        <path
          d="M11.5 16h9"
          stroke="white"
          strokeWidth="2"
          strokeLinecap="round"
          opacity="0.9"
        />
        {/* Subtle medical cross / pulse */}
        <path
          d="M16 9v6M13 12h6"
          stroke="white"
          strokeWidth="1.75"
          strokeLinecap="round"
          opacity="0.85"
        />
        <path
          d="M6 22h4l2-3 3 6 2-4h5"
          stroke="white"
          strokeWidth="1.5"
          strokeLinecap="round"
          strokeLinejoin="round"
          opacity="0.7"
        />
      </svg>
    </span>
  );
}

export function BrandLogo({
  className,
  markSize = 36,
  showWordmark = true,
}: {
  className?: string;
  markSize?: number;
  showWordmark?: boolean;
}) {
  return (
    <span className={cn("inline-flex items-center gap-2.5", className)}>
      <BrandMark size={markSize} />
      {showWordmark && (
        <span className="font-display text-lg font-semibold tracking-tight text-foreground">
          MediChain<span className="text-primary"> AI</span>
        </span>
      )}
    </span>
  );
}
