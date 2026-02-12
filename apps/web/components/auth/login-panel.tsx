"use client";

import { effectTsResolver } from "@hookform/resolvers/effect-ts";
import { useRouter } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { useForm } from "react-hook-form";
import { loginAction } from "@/app/(auth)/actions";
import { type LoginFormData, LoginSchema } from "@/app/(auth)/schemas";
import { useBottomBar } from "@/components/layout/bottom-bar/context";
import { Button } from "@/components/ui/button";
import { Field, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { toastManager } from "@/components/ui/toast";
import { Toolbar, ToolbarButton, ToolbarGroup } from "@/components/ui/toolbar";

interface LoginPanelProps {
  onClose: () => void;
  onSwitchToRegister: () => void;
}

export function LoginPanel({ onClose, onSwitchToRegister }: LoginPanelProps) {
  const router = useRouter();
  const emailInputRef = useRef<HTMLInputElement>(null);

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
      onClose();
      router.refresh();
    }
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
              (
                emailInputRef as React.MutableRefObject<HTMLInputElement | null>
              ).current = el;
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
              onClick={onSwitchToRegister}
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
  const { setPanelContent } = useBottomBar();
  const [isOpen, setIsOpen] = useState(false);

  const open = () => setIsOpen(true);
  const close = () => setIsOpen(false);

  const switchToRegister = () => {
    close();
    // Dispatch custom event to open register panel
    window.dispatchEvent(new CustomEvent("openRegisterPanel"));
  };

  useEffect(() => {
    if (isOpen) {
      setPanelContent(
        <LoginPanel onClose={close} onSwitchToRegister={switchToRegister} />,
      );
    } else {
      setPanelContent(null);
    }

    return () => {
      setPanelContent(null);
    };
  }, [isOpen, setPanelContent, close, switchToRegister]);

  useEffect(() => {
    const handler = () => open();
    window.addEventListener("openLoginPanel", handler);
    return () => window.removeEventListener("openLoginPanel", handler);
  }, [open]);

  return { isOpen, open, close };
}
