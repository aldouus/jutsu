"use client";

import { effectTsResolver } from "@hookform/resolvers/effect-ts";
import { useRouter } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { useForm } from "react-hook-form";
import { toastManager } from "@/components/ui/toast";
import { registerAction } from "@/app/(auth)/actions";
import { type RegisterFormData, RegisterSchema } from "@/app/(auth)/schemas";
import { useBottomBar } from "@/components/layout/bottom-bar/context";
import { Button } from "@/components/ui/button";
import { Field, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { PasswordInput } from "@/components/ui/password-input";
import { Toolbar, ToolbarButton, ToolbarGroup } from "@/components/ui/toolbar";

interface RegisterPanelProps {
  onClose: () => void;
  onSwitchToLogin: () => void;
}

export function RegisterPanel({
  onClose,
  onSwitchToLogin,
}: RegisterPanelProps) {
  const router = useRouter();
  const usernameInputRef = useRef<HTMLInputElement>(null);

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
      onClose();
      router.refresh();
    }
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
              (
                usernameInputRef as React.MutableRefObject<HTMLInputElement | null>
              ).current = el;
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
              onClick={onSwitchToLogin}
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
                onClick={onClose}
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
  const { setPanelContent } = useBottomBar();
  const [isOpen, setIsOpen] = useState(false);

  const open = () => setIsOpen(true);
  const close = () => setIsOpen(false);

  const switchToLogin = () => {
    close();
    // Dispatch custom event to open login panel
    window.dispatchEvent(new CustomEvent("openLoginPanel"));
  };

  useEffect(() => {
    if (isOpen) {
      setPanelContent(
        <RegisterPanel onClose={close} onSwitchToLogin={switchToLogin} />,
      );
    } else {
      setPanelContent(null);
    }

    return () => {
      setPanelContent(null);
    };
  }, [isOpen, setPanelContent, close, switchToLogin]);

  useEffect(() => {
    const handler = () => open();
    window.addEventListener("openRegisterPanel", handler);
    return () => window.removeEventListener("openRegisterPanel", handler);
  }, [open]);

  return { isOpen, open, close };
}
