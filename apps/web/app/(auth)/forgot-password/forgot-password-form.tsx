"use client";

import Link from "next/link";
import { useState, useTransition } from "react";
import { Button } from "@/components/ui/button";
import { Field, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { toastManager } from "@/components/ui/toast";
import { requestPasswordResetAction } from "./actions";

export function ForgotPasswordForm() {
  const [email, setEmail] = useState("");
  const [sent, setSent] = useState(false);
  const [isPending, startTransition] = useTransition();

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!email.trim()) return;

    startTransition(async () => {
      const result = await requestPasswordResetAction(email.trim());
      if (result.success) {
        setSent(true);
      } else {
        toastManager.add({
          title: result.error ?? "Something went wrong",
          type: "error",
        });
      }
    });
  };

  if (sent) {
    return (
      <div className="w-full max-w-sm space-y-4 text-center">
        <p className="text-sm">
          If an account exists with that email, we&apos;ve sent a password reset
          link. Check your inbox.
        </p>
        <Link
          href="/login"
          className="text-primary text-sm underline-offset-4 hover:underline"
        >
          Back to sign in
        </Link>
      </div>
    );
  }

  return (
    <form onSubmit={handleSubmit} className="w-full max-w-sm space-y-4">
      <Field>
        <FieldLabel>Email</FieldLabel>
        <Input
          type="email"
          placeholder="you@example.com"
          autoComplete="email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          disabled={isPending}
        />
      </Field>

      <Button
        type="submit"
        className="w-full"
        disabled={isPending || !email.trim()}
      >
        {isPending ? "Sending..." : "Send reset link"}
      </Button>

      <p className="text-center text-muted-foreground text-sm">
        <Link
          href="/login"
          className="text-primary underline-offset-4 hover:underline"
        >
          Back to sign in
        </Link>
      </p>
    </form>
  );
}
