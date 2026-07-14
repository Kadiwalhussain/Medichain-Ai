"use client";

import { PatientSidebar } from "@/components/patient/sidebar";
import { PatientTopbar } from "@/components/patient/topbar";
import { PageTransition } from "@/components/patient/page-transition";
import { ErrorBoundary } from "@/components/shared/error-boundary";

export function PatientShell({
  children,
  title,
}: {
  children: React.ReactNode;
  title?: string;
}) {
  return (
    <div className="flex min-h-screen bg-muted/20">
      <PatientSidebar />
      <div className="flex min-w-0 flex-1 flex-col">
        <PatientTopbar title={title} />
        <main className="flex-1 overflow-x-hidden px-4 py-6 sm:px-6 lg:px-8">
          <ErrorBoundary>
            <PageTransition>{children}</PageTransition>
          </ErrorBoundary>
        </main>
      </div>
    </div>
  );
}
