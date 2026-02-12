"use client";

import { effectTsResolver } from "@hookform/resolvers/effect-ts";
import { useRouter } from "next/navigation";
import { type RefObject, useEffect, useRef } from "react";
import { useForm } from "react-hook-form";
import { loginAction } from "@/app/(auth)/actions";
import { type LoginFormData, LoginSchema } from "@/app/(auth)/schemas";
import { useBottomBar } from "@/components/layout/bottom-bar/context";
import { Button } from "@/components/ui/button";
import { Field, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { toastManager } from "@/components/ui/toast";
import { Toolbar, ToolbarButton, ToolbarGroup } from "@/components/ui/toolbar";

export function LoginPanel() {
  const router = useRouter();
  const emailInputRef = useRef<HTMLInputElement>(null);
  const { openPanel, closePanel } = useBottomBar();

  const {
    register,
    handleSubmit,
    formState: { isSubmitting },
  } = useForm<LoginFormData>({
    resolver: effectTsResolver(LoginSchema),
  });

  useEffect(() => {
    emailInputRef.current?.focus();
  }, []);

  const onSubmit = async (data: LoginFormData) => {
    const result = await loginAction(data);

    if (!result.success && result.error) {
      toastManager.add({ title: result.error, type: "error" });
    } else {
      closePanel();
      router.refresh();
    }
  };

  const switchToRegister = () => {
    import("./register-panel").then(({ RegisterPanel }) => {
      openPanel(<RegisterPanel />);
    });
  };

  const { ref: emailRef, ...emailRegister } = register("email");

  return (
    <form onSubmit={handleSubmit(onSubmit)} className="flex flex-col gap-3 p-3">
      <div className="flex items-center gap-3">
        <Field className="flex-1">
          <FieldLabel className="sr-only">Email</FieldLabel>
          <Input
            ref={(el) => {
              emailRef(el);
              (emailInputRef as RefObject<HTMLInputElement | null>).current =
                el;
            }}
            type="email"
            placeholder="Email"
            autoComplete="email"
            disabled={isSubmitting}
            {...emailRegister}
          />
        </Field>

        <Field className="flex-1">
          <FieldLabel className="sr-only">Password</FieldLabel>
          <Input
            type="password"
            placeholder="Password"
            autoComplete="current-password"
            disabled={isSubmitting}
            {...register("password")}
          />
        </Field>
      </div>

      <Toolbar className="justify-between pl-3">
        <div className="flex items-center gap-2 text-muted-foreground text-xs">
          <span>
            Don&apos;t have an account?{" "}
            <button
              type="button"
              onClick={switchToRegister}
              className="text-primary underline-offset-4 hover:underline"
            >
              Sign up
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
                {isSubmitting ? "Signing in..." : "Sign in"}
              </Button>
            }
          />
        </ToolbarGroup>
      </Toolbar>
    </form>
  );
}

export function useLoginPanel() {
  const { openPanel, closePanel } = useBottomBar();

  const open = () => openPanel(<LoginPanel />);

  return { open, close: closePanel };
}
