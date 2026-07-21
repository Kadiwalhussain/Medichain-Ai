import Link from "next/link";

import { BrandLogo } from "@/components/shared/brand-mark";
import { Separator } from "@/components/ui/separator";

const footerLinks = {
  product: [
    { href: "#features", label: "Features" },
    { href: "#how-it-works", label: "How it works" },
    { href: "#security", label: "Trust" },
    { href: "/register", label: "Get started" },
  ],
  resources: [
    { href: "#problem", label: "Why MediChain" },
    { href: "#philosophy", label: "Our promise" },
    { href: "/login", label: "Demo login" },
  ],
  legal: [
    { href: "#security", label: "Privacy" },
    { href: "#philosophy", label: "Patient control" },
    { href: "/register", label: "Create account" },
  ],
};

export function Footer() {
  return (
    <footer className="mt-auto border-t border-border/60 bg-muted/40 dark:bg-muted/20">
      <div className="mx-auto max-w-7xl px-4 py-12 sm:px-6 lg:px-8">
        <div className="grid gap-10 sm:grid-cols-2 lg:grid-cols-4">
          <div className="space-y-4">
            <Link href="/" aria-label="MediChain AI home">
              <BrandLogo markSize={32} />
            </Link>
            <p className="max-w-prose-sm text-sm leading-relaxed text-muted-foreground">
              Private medical records for everyone — patients, doctors, and
              hospitals. Secure by design. Simple by default.
            </p>
          </div>

          {(
            [
              ["Product", footerLinks.product],
              ["Resources", footerLinks.resources],
              ["Get help", footerLinks.legal],
            ] as const
          ).map(([title, links]) => (
            <div key={title}>
              <h3 className="mb-3 text-sm font-semibold text-foreground">
                {title}
              </h3>
              <ul className="space-y-2">
                {links.map((link) => (
                  <li key={link.href + link.label}>
                    <Link
                      href={link.href}
                      className="text-sm text-muted-foreground transition-colors hover:text-primary"
                    >
                      {link.label}
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </div>

        <Separator className="my-8" />

        <div className="flex flex-col items-center justify-between gap-3 sm:flex-row">
          <p className="text-xs text-muted-foreground">
            © {new Date().getFullYear()} MediChain AI. All rights reserved.
          </p>
          <p className="text-xs text-muted-foreground">
            Day & night modes · Built for people, not just tech experts
          </p>
        </div>
      </div>
    </footer>
  );
}
