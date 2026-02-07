"use client";

import { effectTsResolver } from "@hookform/resolvers/effect-ts";
import Link from "next/link";
import { useState } from "react";
import { useForm } from "react-hook-form";
import { toastManager } from "@/components/ui/toast";
import { Button } from "@/components/ui/button";
import { Field, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { PasswordInput } from "@/components/ui/password-input";
import { loginAction, verify2faAction } from "../actions";
import { type LoginFormData, LoginSchema } from "../schemas";

export function LoginForm() {
  const [twoFactorState, setTwoFactorState] = useState<{
    email: string;
    password: string;
  } | null>(null);
  const [totpCode, setTotpCode] = useState("");
  const [isVerifying, setIsVerifying] = useState(false);

  const {
    register,
    handleSubmit,
    formState: { isSubmitting },
  } = useForm<LoginFormData>({
    resolver: effectTsResolver(LoginSchema),
  });

  const onSubmit = async (data: LoginFormData) => {
    const result = await loginAction(data);

    if (!result.success && result.error) {
      if (result.error === "Two-factor authentication required") {
        setTwoFactorState({ email: data.email, password: data.password });
      } else {
        toastManager.add({ title: result.error, type: "error" });
      }
    }
  };

  const handleVerify2fa = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!twoFactorState || !totpCode.trim()) return;

    setIsVerifying(true);
    const result = await verify2faAction({
      email: twoFactorState.email,
      password: twoFactorState.password,
      code: totpCode.trim(),
    });

    if (!result.success && result.error) {
      toastManager.add({ title: result.error, type: "error" });
    }
    setIsVerifying(false);
  };

  if (twoFactorState) {
    return (
      <form
        onSubmit={handleVerify2fa}
        className="w-full max-w-sm space-y-4"
      >
        <p className="text-center text-muted-foreground text-sm">
          Enter the code from your authenticator app.
        </p>

        <Field>
          <FieldLabel>Authentication code</FieldLabel>
          <Input
            type="text"
            inputMode="numeric"
            pattern="[0-9]*"
            autoComplete="one-time-code"
            placeholder="000000"
            maxLength={6}
            value={totpCode}
            onChange={(e) => setTotpCode(e.target.value)}
            disabled={isVerifying}
            autoFocus
          />
        </Field>

        <Button type="submit" className="w-full" disabled={isVerifying || totpCode.length < 6}>
          {isVerifying ? "Verifying..." : "Verify"}
        </Button>

        <button
          type="button"
          onClick={() => {
            setTwoFactorState(null);
            setTotpCode("");
          }}
          className="w-full text-center text-muted-foreground text-sm underline-offset-4 hover:text-primary hover:underline"
        >
          Back to sign in
        </button>
      </form>
    );
  }

  return (
    <form
      onSubmit={handleSubmit(onSubmit)}
      className="w-full max-w-sm space-y-4"
    >
      <Field>
        <FieldLabel>Email</FieldLabel>
        <Input
          type="email"
          placeholder="you@example.com"
          autoComplete="email"
          disabled={isSubmitting}
          {...register("email")}
        />
      </Field>

      <Field>
        <FieldLabel>Password</FieldLabel>
        <PasswordInput
          placeholder="Enter your password"
          autoComplete="current-password"
          disabled={isSubmitting}
          {...register("password")}
        />
      </Field>

      <Button type="submit" className="w-full" disabled={isSubmitting}>
        {isSubmitting ? "Signing in..." : "Sign in"}
      </Button>

      <div className="flex flex-col items-center gap-2 text-sm">
        <Link
          href="/forgot-password"
          className="text-muted-foreground underline-offset-4 hover:text-primary hover:underline"
        >
          Forgot your password?
        </Link>
        <p className="text-muted-foreground">
          Don&apos;t have an account?{" "}
          <Link
            href="/register"
            className="text-primary underline-offset-4 hover:underline"
          >
            Sign up
          </Link>
        </p>
      </div>
    </form>
  );
}
