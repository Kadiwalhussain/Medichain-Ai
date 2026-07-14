import * as React from "react";
import type { LucideIcon, LucideProps } from "lucide-react";

import { cn } from "@/lib/utils";

/** Standard icon sizes for consistent UI density */
export type IconSize = "xs" | "sm" | "md" | "lg" | "xl";

const sizeMap: Record<IconSize, string> = {
  xs: "h-3.5 w-3.5",
  sm: "h-4 w-4",
  md: "h-5 w-5",
  lg: "h-6 w-6",
  xl: "h-7 w-7",
};

export type IconProps = Omit<LucideProps, "ref" | "size"> & {
  icon: LucideIcon;
  size?: IconSize;
  /** Decorative icons should set aria-hidden (default true when no label) */
  label?: string;
};

/**
 * Shared Lucide icon wrapper — stroke-width 1.75, size tokens, color inheritance.
 * Always prefer this over raw Lucide usage for alignment consistency.
 */
export function Icon({
  icon: LucideIconComponent,
  size = "md",
  className,
  label,
  strokeWidth = 1.75,
  ...props
}: IconProps) {
  return (
    <LucideIconComponent
      className={cn(
        "shrink-0 text-current",
        sizeMap[size],
        className
      )}
      strokeWidth={strokeWidth}
      aria-hidden={label ? undefined : true}
      aria-label={label}
      role={label ? "img" : undefined}
      {...props}
    />
  );
}

/** Flex row: icon + text with standard gap */
export function IconLabel({
  icon,
  children,
  size = "sm",
  className,
  iconClassName,
}: {
  icon: LucideIcon;
  children: React.ReactNode;
  size?: IconSize;
  className?: string;
  iconClassName?: string;
}) {
  return (
    <span className={cn("inline-flex items-center gap-2", className)}>
      <Icon icon={icon} size={size} className={iconClassName} />
      {children}
    </span>
  );
}
