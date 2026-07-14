"use client";

import * as React from "react";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { zodResolver } from "@hookform/resolvers/zod";
import { motion } from "framer-motion";
import { getSession, signIn } from "next-auth/react";
import { useForm } from "react-hook-form";
import { Loader2 } from "lucide-react";
import { z } from "zod";

import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { dashboardPathForRole } from "@/lib/routing";
import { loginSchema } from "@/lib/validations/auth";
import type { Role } from "@prisma/client";

type LoginValues = z.infer<typeof loginSchema>;

export function LoginForm() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const callbackUrl = searchParams.get("callbackUrl");
  const [serverError, setServerError] = React.useState<string | null>(null);
  const [submitting, setSubmitting] = React.useState(false);

  const form = useForm<LoginValues>({
    resolver: zodResolver(loginSchema),
    defaultValues: { email: "", password: "" },
  });

  async function onSubmit(values: LoginValues) {
    setSubmitting(true);
    setServerError(null);

    try {
      const result = await signIn("credentials", {
        email: values.email.trim(),
        password: values.password,
        redirect: false,
      });

      if (result?.error) {
        setServerError("Invalid email or password.");
        setSubmitting(false);
        return;
      }

      // getSession is faster than a raw /api/auth/session round-trip
      const session = await getSession();

      if (!session?.user) {
        setServerError("Signed in, but session failed to load. Try again.");
        setSubmitting(false);
        return;
      }

      let dest = dashboardPathForRole(session.user.role as Role);
      if (
        callbackUrl &&
        callbackUrl.startsWith("/") &&
        !callbackUrl.startsWith("//")
      ) {
        dest =
          callbackUrl.startsWith("/dashboard") && !session.user.walletAddress
            ? "/onboarding/wallet"
            : callbackUrl;
      } else if (!session.user.walletAddress) {
        dest = "/onboarding/wallet";
      }

      // replace avoids back-stack lag; skip full RSC refresh when possible
      router.replace(dest);
    } catch {
      setServerError("Something went wrong. Please try again.");
      setSubmitting(false);
    }
  }

  return (
    <motion.form
      initial={{ opacity: 0, y: 8 }}
      animate={{ opacity: 1, y: 0 }}
      transition={{ duration: 0.3 }}
      onSubmit={form.handleSubmit(onSubmit)}
      className="space-y-4"
    >
      <div className="space-y-2">
        <Label htmlFor="email">Email</Label>
        <Input
          id="email"
          type="email"
          autoComplete="email"
          placeholder="patient@demo.medichain"
          {...form.register("email")}
        />
        {form.formState.errors.email && (
          <p className="text-xs text-destructive">
            {form.formState.errors.email.message}
          </p>
        )}
      </div>
      <div className="space-y-2">
        <Label htmlFor="password">Password</Label>
        <Input
          id="password"
          type="password"
          autoComplete="current-password"
          placeholder="Demo1234"
          {...form.register("password")}
        />
        {form.formState.errors.password && (
          <p className="text-xs text-destructive">
            {form.formState.errors.password.message}
          </p>
        )}
      </div>

      {serverError && (
        <p className="rounded-soft bg-destructive/10 px-3 py-2 text-xs text-destructive">
          {serverError}
        </p>
      )}

      <Button type="submit" className="w-full" disabled={submitting}>
        {submitting ? (
          <>
            <Loader2 className="h-4 w-4 animate-spin" />
            Signing in…
          </>
        ) : (
          "Sign in"
        )}
      </Button>

      <div className="rounded-soft border border-border/60 bg-muted/40 px-3 py-2 text-xs text-muted-foreground">
        <p className="font-medium text-foreground">Demo accounts</p>
        <p className="mt-1">
          Password for all: <span className="font-mono">Demo1234</span>
        </p>
        <ul className="mt-1 space-y-0.5 font-mono text-[11px]">
          <li>patient@demo.medichain (patient)</li>
          <li>doctor@demo.medichain (doctor)</li>
          <li>hospital@demo.medichain (hospital)</li>
        </ul>
      </div>

      <p className="text-center text-sm text-muted-foreground">
        New to MediChain?{" "}
        <Link
          href="/register"
          className="font-medium text-primary hover:underline"
        >
          Create an account
        </Link>
      </p>
    </motion.form>
  );
}
