"use client";

import { effectTsResolver } from "@hookform/resolvers/effect-ts";
import Link from "next/link";
import { useState } from "react";
import { useForm } from "react-hook-form";
import { Alert, AlertDescription } from "@/components/ui/alert";
import { Button } from "@/components/ui/button";
import { Field, FieldDescription, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { registerAction } from "../actions";
import { type RegisterFormData, RegisterSchema } from "../schemas";

export function RegisterForm() {
  const [serverError, setServerError] = useState<string | null>(null);

  const {
    register,
    handleSubmit,
    formState: { errors, isSubmitting },
  } = useForm<RegisterFormData>({
    resolver: effectTsResolver(RegisterSchema),
  });

  const onSubmit = async (data: RegisterFormData) => {
    setServerError(null);

    const result = await registerAction(data);

    if (!result.success && result.error) {
      setServerError(result.error);
    }
  };

  return (
    <form
      onSubmit={handleSubmit(onSubmit)}
      className="w-full max-w-sm space-y-4"
    >
      {serverError && (
        <Alert variant="error">
          <AlertDescription>{serverError}</AlertDescription>
        </Alert>
      )}

      <Field>
        <FieldLabel>Username</FieldLabel>
        <Input
          type="text"
          placeholder="johndoe"
          autoComplete="username"
          disabled={isSubmitting}
          {...register("username")}
        />
        <FieldDescription>
          This will be your unique identifier on the platform.
        </FieldDescription>
        {errors.username && (
          <span className="text-destructive-foreground text-xs">
            {errors.username.message}
          </span>
        )}
      </Field>

      <Field>
        <FieldLabel>Name</FieldLabel>
        <Input
          type="text"
          placeholder="John Doe"
          autoComplete="name"
          disabled={isSubmitting}
          {...register("name")}
        />
        <FieldDescription>Optional. Your display name.</FieldDescription>
        {errors.name && (
          <span className="text-destructive-foreground text-xs">
            {errors.name.message}
          </span>
        )}
      </Field>

      <Field>
        <FieldLabel>Email</FieldLabel>
        <Input
          type="email"
          placeholder="you@example.com"
          autoComplete="email"
          disabled={isSubmitting}
          {...register("email")}
        />
        {errors.email && (
          <span className="text-destructive-foreground text-xs">
            {errors.email.message}
          </span>
        )}
      </Field>

      <Field>
        <FieldLabel>Password</FieldLabel>
        <Input
          type="password"
          placeholder="Create a password"
          autoComplete="new-password"
          disabled={isSubmitting}
          {...register("password")}
        />
        {errors.password && (
          <span className="text-destructive-foreground text-xs">
            {errors.password.message}
          </span>
        )}
      </Field>

      <Button type="submit" className="w-full" disabled={isSubmitting}>
        {isSubmitting ? "Creating account..." : "Create account"}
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
    </form>
  );
}
