"use client";

import * as React from "react";
import { Check, Copy } from "lucide-react";
import { toast } from "sonner";

import { Icon } from "@/components/ui/icon";
import {
  formatCid,
  formatTxHash,
  formatWallet,
  truncateMiddle,
} from "@/lib/format-address";
import { cn } from "@/lib/utils";

type AddressKind = "wallet" | "tx" | "cid" | "hash" | "raw";

function formatByKind(value: string, kind: AddressKind): string {
  switch (kind) {
    case "wallet":
      return formatWallet(value);
    case "tx":
      return formatTxHash(value);
    case "cid":
      return formatCid(value);
    case "hash":
      return truncateMiddle(value, 10, 8);
    default:
      return truncateMiddle(value, 8, 6);
  }
}

/**
 * Monospace chain identifier with middle ellipsis + copy control.
 * Use for wallets, tx hashes, IPFS CIDs, and contract data.
 */
export function AddressMono({
  value,
  kind = "wallet",
  className,
  showCopy = true,
  fullOnHover = true,
}: {
  value: string;
  kind?: AddressKind;
  className?: string;
  showCopy?: boolean;
  fullOnHover?: boolean;
}) {
  const [copied, setCopied] = React.useState(false);
  const display = formatByKind(value, kind);

  async function copy() {
    try {
      await navigator.clipboard.writeText(value);
      setCopied(true);
      toast.success("Copied to clipboard");
      window.setTimeout(() => setCopied(false), 1500);
    } catch {
      toast.error("Could not copy");
    }
  }

  return (
    <span
      className={cn(
        "inline-flex max-w-full items-center gap-1.5 font-mono text-xs tracking-tight text-muted-foreground",
        className
      )}
      title={fullOnHover ? value : undefined}
    >
      <span className="min-w-0 truncate">{display}</span>
      {showCopy && (
        <button
          type="button"
          onClick={copy}
          className="inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-soft text-muted-foreground transition-colors hover:bg-muted hover:text-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
          aria-label={copied ? "Copied" : `Copy ${kind} to clipboard`}
        >
          <Icon icon={copied ? Check : Copy} size="sm" />
        </button>
      )}
    </span>
  );
}
