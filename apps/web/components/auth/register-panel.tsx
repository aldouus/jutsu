"use client";

import { effectTsResolver } from "@hookform/resolvers/effect-ts";
import { useRouter } from "next/navigation";
import { type RefObject, useEffect, useRef } from "react";
import { useForm } from "react-hook-form";
import { registerAction } from "@/app/(auth)/actions";
import { type RegisterFormData, RegisterSchema } from "@/app/(auth)/schemas";
import { useBottomBar } from "@/components/layout/bottom-bar/context";
import { Button } from "@/components/ui/button";
import { Field, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { PasswordInput } from "@/components/ui/password-input";
import { toastManager } from "@/components/ui/toast";
import { Toolbar, ToolbarButton, ToolbarGroup } from "@/components/ui/toolbar";

export function RegisterPanel() {
  const router = useRouter();
  const usernameInputRef = useRef<HTMLInputElement>(null);
  const { openPanel, closePanel } = useBottomBar();

  const {
    register,
    handleSubmit,
    formState: { isSubmitting },
  } = useForm<RegisterFormData>({
    resolver: effectTsResolver(RegisterSchema),
  });

  useEffect(() => {
    usernameInputRef.current?.focus();
  }, []);

  const onSubmit = async (data: RegisterFormData) => {
    const result = await registerAction(data);

    if (!result.success && result.error) {
      toastManager.add({ title: result.error, type: "error" });
    } else {
      closePanel();
      router.refresh();
    }
  };

  const switchToLogin = () => {
    import("./login-panel").then(({ LoginPanel }) => {
      openPanel(<LoginPanel />);
    });
  };

  const { ref: usernameRef, ...usernameRegister } = register("username");

  return (
    <form onSubmit={handleSubmit(onSubmit)} className="flex flex-col gap-3 p-3">
      <div className="flex items-center gap-3">
        <Field className="flex-1">
          <FieldLabel className="sr-only">Username</FieldLabel>
          <Input
            ref={(el) => {
              usernameRef(el);
              (usernameInputRef as RefObject<HTMLInputElement | null>).current =
                el;
            }}
            type="text"
            placeholder="Username"
            autoComplete="username"
            disabled={isSubmitting}
            {...usernameRegister}
          />
        </Field>

        <Field className="flex-1">
          <FieldLabel className="sr-only">Name</FieldLabel>
          <Input
            type="text"
            placeholder="Name (optional)"
            autoComplete="name"
            disabled={isSubmitting}
            {...register("name")}
          />
        </Field>
      </div>

      <div className="flex items-center gap-3">
        <Field className="flex-1">
          <FieldLabel className="sr-only">Email</FieldLabel>
          <Input
            type="email"
            placeholder="Email"
            autoComplete="email"
            disabled={isSubmitting}
            {...register("email")}
          />
        </Field>

        <Field className="flex-1">
          <FieldLabel className="sr-only">Password</FieldLabel>
          <PasswordInput
            placeholder="Password"
            autoComplete="new-password"
            disabled={isSubmitting}
            showStrength
            {...register("password")}
          />
        </Field>
      </div>

      <Toolbar className="justify-between pl-3">
        <div className="flex items-center gap-2 text-muted-foreground text-xs">
          <span>
            Already have an account?{" "}
            <button
              type="button"
              onClick={switchToLogin}
              className="text-primary underline-offset-4 hover:underline"
            >
              Sign in
            </button>
          </span>
        </div>
        <ToolbarGroup>
          <ToolbarButton
            render={
              <Button
                variant="ghost"
                size="sm"
                type="button"
                onClick={closePanel}
                disabled={isSubmitting}
              >
                Cancel
              </Button>
            }
          />
          <ToolbarButton
            render={
              <Button size="sm" type="submit" disabled={isSubmitting}>
                {isSubmitting ? "Creating..." : "Create account"}
              </Button>
            }
          />
        </ToolbarGroup>
      </Toolbar>
    </form>
  );
}

export function useRegisterPanel() {
  const { openPanel, closePanel } = useBottomBar();

  const open = () => openPanel(<RegisterPanel />);

  return { open, close: closePanel };
}
