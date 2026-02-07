"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useState, useTransition } from "react";
import { toastManager } from "@/components/ui/toast";
import { Button } from "@/components/ui/button";
import { Field, FieldLabel } from "@/components/ui/field";
import { PasswordInput } from "@/components/ui/password-input";
import { resetPasswordAction } from "./actions";

export function ResetPasswordForm() {
  const searchParams = useSearchParams();
  const token = searchParams.get("token");

  const [password, setPassword] = useState("");
  const [confirmPassword, setConfirmPassword] = useState("");
  const [done, setDone] = useState(false);
  const [isPending, startTransition] = useTransition();

  if (!token) {
    return (
      <div className="w-full max-w-sm space-y-4 text-center">
        <p className="text-destructive-foreground text-sm">
          Invalid or missing reset token.
        </p>
        <Link
          href="/forgot-password"
          className="text-primary text-sm underline-offset-4 hover:underline"
        >
          Request a new reset link
        </Link>
      </div>
    );
  }

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (password.length < 8) {
      toastManager.add({
        title: "Password must be at least 8 characters",
        type: "error",
      });
      return;
    }
    if (password !== confirmPassword) {
      toastManager.add({ title: "Passwords do not match", type: "error" });
      return;
    }

    startTransition(async () => {
      const result = await resetPasswordAction(token, password);
      if (result.success) {
        setDone(true);
      } else {
        toastManager.add({
          title: result.error ?? "Failed to reset password",
          type: "error",
        });
      }
    });
  };

  if (done) {
    return (
      <div className="w-full max-w-sm space-y-4 text-center">
        <p className="text-sm">
          Your password has been reset successfully.
        </p>
        <Link
          href="/login"
          className="text-primary text-sm underline-offset-4 hover:underline"
        >
          Sign in with your new password
        </Link>
      </div>
    );
  }

  return (
    <form onSubmit={handleSubmit} className="w-full max-w-sm space-y-4">
      <Field>
        <FieldLabel>New password</FieldLabel>
        <PasswordInput
          placeholder="At least 8 characters"
          autoComplete="new-password"
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          disabled={isPending}
        />
      </Field>

      <Field>
        <FieldLabel>Confirm password</FieldLabel>
        <PasswordInput
          placeholder="Confirm your password"
          autoComplete="new-password"
          value={confirmPassword}
          onChange={(e) => setConfirmPassword(e.target.value)}
          disabled={isPending}
        />
      </Field>

      <Button type="submit" className="w-full" disabled={isPending}>
        {isPending ? "Resetting..." : "Reset password"}
      </Button>
    </form>
  );
}
