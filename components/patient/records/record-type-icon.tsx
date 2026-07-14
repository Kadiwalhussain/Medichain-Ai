import {
  FileImage,
  FileText,
  FlaskConical,
  Pill,
  type LucideIcon,
} from "lucide-react";

import type { RecordType } from "@/types/patient";
import { cn } from "@/lib/utils";

const map: Record<
  RecordType,
  { Icon: LucideIcon; className: string }
> = {
  prescription: {
    Icon: Pill,
    className: "bg-violet-500/10 text-violet-600 dark:text-violet-300",
  },
  lab: {
    Icon: FlaskConical,
    className: "bg-teal-500/10 text-teal-600 dark:text-teal-300",
  },
  imaging: {
    Icon: FileImage,
    className: "bg-primary/10 text-primary",
  },
  discharge: {
    Icon: FileText,
    className: "bg-amber-500/10 text-amber-700 dark:text-amber-300",
  },
  other: {
    Icon: FileText,
    className: "bg-muted text-muted-foreground",
  },
};

export function RecordTypeIcon({
  type,
  className,
  size = "md",
}: {
  type: RecordType;
  className?: string;
  size?: "sm" | "md" | "lg";
}) {
  const { Icon, className: accent } = map[type];
  return (
    <span
      className={cn(
        "inline-flex items-center justify-center rounded-soft",
        accent,
        size === "sm" && "h-8 w-8",
        size === "md" && "h-11 w-11",
        size === "lg" && "h-14 w-14",
        className
      )}
    >
      <Icon
        className={cn(
          size === "sm" && "h-4 w-4",
          size === "md" && "h-5 w-5",
          size === "lg" && "h-6 w-6"
        )}
      />
    </span>
  );
}
