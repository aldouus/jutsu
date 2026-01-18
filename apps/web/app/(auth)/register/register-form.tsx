"use client";

import { effectTsResolver } from "@hookform/resolvers/effect-ts";
import Link from "next/link";
import { useForm } from "react-hook-form";
import { toastManager } from "@/components/ui/toast";
import { Button } from "@/components/ui/button";
import { Field, FieldDescription, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { PasswordInput } from "@/components/ui/password-input";
import { registerAction } from "../actions";
import { type RegisterFormData, RegisterSchema } from "../schemas";

export function RegisterForm() {
  const {
    register,
    handleSubmit,
    formState: { isSubmitting },
  } = useForm<RegisterFormData>({
    resolver: effectTsResolver(RegisterSchema),
  });

  const onSubmit = async (data: RegisterFormData) => {
    const result = await registerAction(data);

    if (!result.success && result.error) {
      toastManager.add({ title: result.error, type: "error" });
    }
  };

  return (
    <form
      onSubmit={handleSubmit(onSubmit)}
      className="w-full max-w-sm space-y-4"
    >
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
      </Field>

      <Field>
        <FieldLabel>Password</FieldLabel>
        <PasswordInput
          placeholder="Create a password"
          autoComplete="new-password"
          disabled={isSubmitting}
          showStrength
          {...register("password")}
        />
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
