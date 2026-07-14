import Link from "next/link";

import { BrandLogo } from "@/components/shared/brand-mark";
import { Separator } from "@/components/ui/separator";

const footerLinks = {
  product: [
    { href: "#features", label: "Features" },
    { href: "#how-it-works", label: "How it works" },
    { href: "#security", label: "Security" },
    { href: "/register", label: "Get started" },
  ],
  resources: [
    { href: "#problem", label: "The problem" },
    { href: "#philosophy", label: "Philosophy" },
    { href: "#how-it-works", label: "Architecture" },
  ],
  legal: [
    { href: "#security", label: "Privacy model" },
    { href: "#philosophy", label: "Patient control" },
    { href: "/register", label: "Compliance path" },
  ],
};

export function Footer() {
  return (
    <footer className="mt-auto border-t border-border/60 bg-muted/30">
      <div className="mx-auto max-w-7xl px-4 py-12 sm:px-6 lg:px-8">
        <div className="grid gap-10 sm:grid-cols-2 lg:grid-cols-4">
          <div className="space-y-4">
            <Link href="/" aria-label="MediChain AI home">
              <BrandLogo markSize={32} />
            </Link>
            <p className="max-w-prose-sm text-sm leading-relaxed text-muted-foreground">
              Secure, decentralized medical records with AI-powered insights.
              Built for patients, providers, and trust.
            </p>
          </div>

          <div>
            <h3 className="mb-3 text-sm font-semibold text-foreground">
              Product
            </h3>
            <ul className="space-y-2">
              {footerLinks.product.map((link) => (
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

          <div>
            <h3 className="mb-3 text-sm font-semibold text-foreground">
              Resources
            </h3>
            <ul className="space-y-2">
              {footerLinks.resources.map((link) => (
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

          <div>
            <h3 className="mb-3 text-sm font-semibold text-foreground">Legal</h3>
            <ul className="space-y-2">
              {footerLinks.legal.map((link) => (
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
        </div>

        <Separator className="my-8" />

        <div className="flex flex-col items-center justify-between gap-3 sm:flex-row">
          <p className="text-xs text-muted-foreground">
            © {new Date().getFullYear()} MediChain AI. All rights reserved.
          </p>
          <p className="text-xs text-muted-foreground">
            Off-chain metadata only · Never store sensitive medical content
            on-chain
          </p>
        </div>
      </div>
    </footer>
  );
}
