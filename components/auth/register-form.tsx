"use client";

import * as React from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { zodResolver } from "@hookform/resolvers/zod";
import { AnimatePresence, motion } from "framer-motion";
import { signIn } from "next-auth/react";
import { useForm } from "react-hook-form";
import { Loader2 } from "lucide-react";
import { z } from "zod";

import { StepIndicator } from "@/components/auth/step-indicator";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { ROLE_OPTIONS } from "@/lib/roles";
import {
  registerStepAccountSchema,
  roleSchema,
  type RoleValue,
} from "@/lib/validations/auth";
import { cn } from "@/lib/utils";

const steps = ["Account", "Role", "Confirm"];

type AccountValues = z.infer<typeof registerStepAccountSchema>;

export function RegisterForm() {
  const router = useRouter();
  const [step, setStep] = React.useState(0);
  const [role, setRole] = React.useState<RoleValue | null>(null);
  const [roleError, setRoleError] = React.useState<string | null>(null);
  const [serverError, setServerError] = React.useState<string | null>(null);
  const [submitting, setSubmitting] = React.useState(false);

  const accountForm = useForm<AccountValues>({
    resolver: zodResolver(registerStepAccountSchema),
    defaultValues: {
      name: "",
      email: "",
      password: "",
      confirmPassword: "",
    },
    mode: "onBlur",
  });

  const accountValues = accountForm.watch();

  async function goNextFromAccount() {
    setServerError(null);
    const valid = await accountForm.trigger();
    if (valid) setStep(1);
  }

  function goNextFromRole() {
    setServerError(null);
    const parsed = roleSchema.safeParse(role);
    if (!parsed.success) {
      setRoleError("Select how you will use MediChain AI");
      return;
    }
    setRoleError(null);
    setStep(2);
  }

  async function onSubmit() {
    if (!role) return;
    setSubmitting(true);
    setServerError(null);

    try {
      const res = await fetch("/api/auth/register", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          ...accountForm.getValues(),
          role,
        }),
      });

      const data = await res.json();

      if (!res.ok) {
        setServerError(data.error || "Registration failed");
        setSubmitting(false);
        return;
      }

      const signInResult = await signIn("credentials", {
        email: accountForm.getValues().email,
        password: accountForm.getValues().password,
        redirect: false,
      });

      if (signInResult?.error) {
        setServerError(
          "Account created, but sign-in failed. Please log in manually."
        );
        setSubmitting(false);
        router.push("/login");
        return;
      }

      router.push("/onboarding/wallet");
      router.refresh();
    } catch {
      setServerError("Something went wrong. Please try again.");
      setSubmitting(false);
    }
  }

  return (
    <div>
      <StepIndicator steps={steps} current={step} />

      <AnimatePresence mode="wait">
        {step === 0 && (
          <motion.div
            key="account"
            initial={{ opacity: 0, x: 24 }}
            animate={{ opacity: 1, x: 0 }}
            exit={{ opacity: 0, x: -24 }}
            transition={{ duration: 0.25 }}
            className="space-y-4"
          >
            <div className="space-y-2">
              <Label htmlFor="name">Full name</Label>
              <Input
                id="name"
                autoComplete="name"
                placeholder="Alex Rivera"
                {...accountForm.register("name")}
              />
              {accountForm.formState.errors.name && (
                <p className="text-xs text-destructive">
                  {accountForm.formState.errors.name.message}
                </p>
              )}
            </div>
            <div className="space-y-2">
              <Label htmlFor="email">Email</Label>
              <Input
                id="email"
                type="email"
                autoComplete="email"
                placeholder="you@example.com"
                {...accountForm.register("email")}
              />
              {accountForm.formState.errors.email && (
                <p className="text-xs text-destructive">
                  {accountForm.formState.errors.email.message}
                </p>
              )}
            </div>
            <div className="space-y-2">
              <Label htmlFor="password">Password</Label>
              <Input
                id="password"
                type="password"
                autoComplete="new-password"
                placeholder="Min. 8 chars, letter + number"
                {...accountForm.register("password")}
              />
              {accountForm.formState.errors.password && (
                <p className="text-xs text-destructive">
                  {accountForm.formState.errors.password.message}
                </p>
              )}
            </div>
            <div className="space-y-2">
              <Label htmlFor="confirmPassword">Confirm password</Label>
              <Input
                id="confirmPassword"
                type="password"
                autoComplete="new-password"
                {...accountForm.register("confirmPassword")}
              />
              {accountForm.formState.errors.confirmPassword && (
                <p className="text-xs text-destructive">
                  {accountForm.formState.errors.confirmPassword.message}
                </p>
              )}
            </div>
            <Button type="button" className="w-full" onClick={goNextFromAccount}>
              Continue
            </Button>
          </motion.div>
        )}

        {step === 1 && (
          <motion.div
            key="role"
            initial={{ opacity: 0, x: 24 }}
            animate={{ opacity: 1, x: 0 }}
            exit={{ opacity: 0, x: -24 }}
            transition={{ duration: 0.25 }}
            className="space-y-4"
          >
            <p className="text-sm text-muted-foreground">
              Choose your role. This sets your dashboard and permission defaults.
            </p>
            <div className="space-y-3">
              {ROLE_OPTIONS.map((option) => {
                const Icon = option.Icon;
                const selected = role === option.value;
                return (
                  <button
                    key={option.value}
                    type="button"
                    onClick={() => {
                      setRole(option.value);
                      setRoleError(null);
                    }}
                    className={cn(
                      "flex w-full items-start gap-3 rounded-2xl border p-4 text-left transition-all",
                      selected
                        ? "border-primary bg-primary/5 shadow-soft"
                        : "border-border/70 bg-background/50 hover:border-primary/40"
                    )}
                  >
                    <span
                      className={cn(
                        "mt-0.5 flex h-10 w-10 shrink-0 items-center justify-center rounded-soft",
                        selected
                          ? "bg-gradient-medical text-white"
                          : "bg-muted text-primary"
                      )}
                    >
                      <Icon className="h-5 w-5" />
                    </span>
                    <span>
                      <span className="block text-sm font-semibold text-foreground">
                        {option.title}
                      </span>
                      <span className="mt-0.5 block text-xs text-muted-foreground">
                        {option.description}
                      </span>
                    </span>
                  </button>
                );
              })}
            </div>
            {roleError && (
              <p className="text-xs text-destructive">{roleError}</p>
            )}
            <div className="flex gap-3">
              <Button
                type="button"
                variant="outline"
                className="flex-1"
                onClick={() => setStep(0)}
              >
                Back
              </Button>
              <Button type="button" className="flex-1" onClick={goNextFromRole}>
                Continue
              </Button>
            </div>
          </motion.div>
        )}

        {step === 2 && (
          <motion.div
            key="confirm"
            initial={{ opacity: 0, x: 24 }}
            animate={{ opacity: 1, x: 0 }}
            exit={{ opacity: 0, x: -24 }}
            transition={{ duration: 0.25 }}
            className="space-y-4"
          >
            <div className="rounded-2xl border border-border/60 bg-muted/40 p-4 text-sm">
              <dl className="space-y-3">
                <div className="flex justify-between gap-4">
                  <dt className="text-muted-foreground">Name</dt>
                  <dd className="font-medium text-foreground">
                    {accountValues.name}
                  </dd>
                </div>
                <div className="flex justify-between gap-4">
                  <dt className="text-muted-foreground">Email</dt>
                  <dd className="break-all font-medium text-foreground">
                    {accountValues.email}
                  </dd>
                </div>
                <div className="flex justify-between gap-4">
                  <dt className="text-muted-foreground">Role</dt>
                  <dd className="font-medium text-foreground">
                    {ROLE_OPTIONS.find((r) => r.value === role)?.title}
                  </dd>
                </div>
              </dl>
            </div>
            <p className="text-xs text-muted-foreground">
              Next you&apos;ll connect a wallet so on-chain permissions can be
              signed from your account. No medical content is stored on-chain.
            </p>
            {serverError && (
              <p className="rounded-soft bg-destructive/10 px-3 py-2 text-xs text-destructive">
                {serverError}
              </p>
            )}
            <div className="flex gap-3">
              <Button
                type="button"
                variant="outline"
                className="flex-1"
                disabled={submitting}
                onClick={() => setStep(1)}
              >
                Back
              </Button>
              <Button
                type="button"
                className="flex-1"
                disabled={submitting}
                onClick={onSubmit}
              >
                {submitting ? (
                  <>
                    <Loader2 className="h-4 w-4 animate-spin" />
                    Creating…
                  </>
                ) : (
                  "Create account"
                )}
              </Button>
            </div>
          </motion.div>
        )}
      </AnimatePresence>

      <p className="mt-6 text-center text-sm text-muted-foreground">
        Already have an account?{" "}
        <Link
          href="/login"
          className="font-medium text-primary hover:underline"
        >
          Sign in
        </Link>
      </p>
    </div>
  );
}
