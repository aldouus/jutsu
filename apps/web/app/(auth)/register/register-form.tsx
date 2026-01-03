"use client";

import Link from "next/link";
import { useActionState } from "react";
import { Alert, AlertDescription } from "@/components/ui/alert";
import { Button } from "@/components/ui/button";
import {
  Field,
  FieldDescription,
  FieldError,
  FieldLabel,
} from "@/components/ui/field";
import { Form } from "@/components/ui/form";
import { Input } from "@/components/ui/input";
import { type AuthActionState, registerAction } from "../actions";

const initialState: AuthActionState = {
  success: false,
};

export function RegisterForm() {
  const [state, formAction, isPending] = useActionState(
    registerAction,
    initialState,
  );

  return (
    <Form action={formAction} className="w-full max-w-sm space-y-4">
      {state.error && (
        <Alert variant="error">
          <AlertDescription>{state.error}</AlertDescription>
        </Alert>
      )}

      <Field name="username">
        <FieldLabel>Username</FieldLabel>
        <Input
          type="text"
          name="username"
          placeholder="johndoe"
          autoComplete="username"
          required
          disabled={isPending}
        />
        <FieldDescription>
          This will be your unique identifier on the platform.
        </FieldDescription>
        <FieldError />
      </Field>

      <Field name="name">
        <FieldLabel>Name</FieldLabel>
        <Input
          type="text"
          name="name"
          placeholder="John Doe"
          autoComplete="name"
          disabled={isPending}
        />
        <FieldDescription>Optional. Your display name.</FieldDescription>
        <FieldError />
      </Field>

      <Field name="email">
        <FieldLabel>Email</FieldLabel>
        <Input
          type="email"
          name="email"
          placeholder="you@example.com"
          autoComplete="email"
          required
          disabled={isPending}
        />
        <FieldError />
      </Field>

      <Field name="password">
        <FieldLabel>Password</FieldLabel>
        <Input
          type="password"
          name="password"
          placeholder="Create a password"
          autoComplete="new-password"
          required
          disabled={isPending}
        />
        <FieldError />
      </Field>

      <Button type="submit" className="w-full" disabled={isPending}>
        {isPending ? "Creating account..." : "Create account"}
      </Button>

      <p className="text-center text-muted-foreground text-sm">
        Already have an account?{" "}
        <Link
          href="/login"
          className="text-primary underline-offset-4 hover:underline"
        >
          Sign in
        </Link>
      </p>
    </Form>
  );
}
