import Image from "next/image";

import { cn } from "@/lib/utils";

/**
 * MediChain brand mark — uses the official logo asset in the app bar & footer.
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
        "relative inline-flex shrink-0 items-center justify-center overflow-hidden rounded-full shadow-glow-primary ring-1 ring-primary/20",
        className
      )}
      style={{ width: size, height: size }}
      aria-hidden
    >
      <Image
        src="/brand-logo.png"
        alt=""
        width={size}
        height={size}
        className="h-full w-full object-cover"
        priority
      />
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
