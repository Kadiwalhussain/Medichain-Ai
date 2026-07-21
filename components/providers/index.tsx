"use client";

import * as React from "react";
import NextTopLoader from "nextjs-toploader";
import { Toaster } from "sonner";

import { DeferredWeb3 } from "@/components/providers/deferred-web3";
import { QueryProvider } from "@/components/providers/query-provider";
import { SessionProvider } from "@/components/providers/session-provider";
import { ThemeProvider } from "@/components/providers/theme-provider";

export function Providers({ children }: { children: React.ReactNode }) {
  return (
    <ThemeProvider
      attribute="class"
      defaultTheme="system"
      enableSystem
      disableTransitionOnChange
    >
      <SessionProvider>
        <QueryProvider>
          {/* Instant feedback on every Link / router navigation */}
          <NextTopLoader
            color="#0B5FFF"
            height={3}
            showSpinner={false}
            crawlSpeed={120}
            speed={200}
            shadow="0 0 10px #0B5FFF,0 0 5px #0B5FFF"
          />
          <DeferredWeb3>
            {children}
            <Toaster
              richColors
              position="top-right"
              closeButton
              expand
              visibleToasts={5}
              toastOptions={{
                duration: 4500,
                classNames: {
                  toast: "border border-border/60 shadow-soft-lg",
                },
              }}
              style={{ zIndex: 99999 }}
            />
          </DeferredWeb3>
        </QueryProvider>
      </SessionProvider>
    </ThemeProvider>
  );
}
