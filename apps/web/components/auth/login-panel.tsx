"use client";

import { effectTsResolver } from "@hookform/resolvers/effect-ts";
import type { AuthenticatorTransportFuture } from "@simplewebauthn/browser";
import { startAuthentication } from "@simplewebauthn/browser";
import { Effect } from "effect";
import { REGEXP_ONLY_DIGITS } from "input-otp";
import { KeyRoundIcon } from "lucide-react";
import Link from "next/link";
import { AnimatePresence, motion as m } from "motion/react";
import { useRouter } from "next/navigation";
import { type RefObject, useEffect, useRef, useState } from "react";
import { useForm } from "react-hook-form";
import { loginAction, verify2faAction } from "@/app/(auth)/actions";
import { type LoginFormData, LoginSchema } from "@/app/(auth)/schemas";
import { useBottomBar } from "@/components/layout/bottom-bar/context";
import { Button } from "@/components/ui/button";
import { Field, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import {
  InputOTP,
  InputOTPGroup,
  InputOTPSlot,
} from "@/components/ui/input-otp";
import { PasswordInput } from "@/components/ui/password-input";
import { toastManager } from "@/components/ui/toast";
import { Toolbar, ToolbarButton, ToolbarGroup } from "@/components/ui/toolbar";
import { PasskeyCancelledError, PasskeyError } from "@/lib/auth/errors";
import { easeOut } from "@/lib/animations/easings";
import {
  getAuthenticationOptions,
  verifyAuthentication,
} from "@/lib/auth/passkey";

const stepTransition = {
  duration: 0.15,
  ease: easeOut.quart,
};

export function LoginPanel() {
  const router = useRouter();
  const emailInputRef = useRef<HTMLInputElement>(null);
  const { openPanel, closePanel } = useBottomBar();
  const [challengeToken, setChallengeToken] = useState<string | null>(null);
  const [totpCode, setTotpCode] = useState("");
  const [backupCode, setBackupCode] = useState("");
  const [useBackupCode, setUseBackupCode] = useState(false);
  const [isVerifying, setIsVerifying] = useState(false);
  const [isPasskeyLoading, setIsPasskeyLoading] = useState(false);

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

  const handlePasskeyLogin = async () => {
    setIsPasskeyLoading(true);

    await Effect.gen(function* () {
      const optionsResult = yield* Effect.tryPromise({
        try: () => getAuthenticationOptions(),
        catch: () =>
          new PasskeyError({ message: "Failed to start passkey login" }),
      });

      if (!optionsResult.success || !optionsResult.options) {
        return yield* new PasskeyError({
          message: optionsResult.error ?? "Failed to start passkey login",
        });
      }

      const options = optionsResult.options;
      const credential = yield* Effect.tryPromise({
        try: () =>
          startAuthentication({
            optionsJSON: {
              challenge: options.challenge,
              timeout: options.timeout,
              rpId: options.rpId,
              userVerification:
                options.userVerification as UserVerificationRequirement,
              allowCredentials: options.allowCredentials.map((c) => ({
                id: c.id,
                type: c.type as "public-key",
                transports: c.transports as AuthenticatorTransportFuture[],
              })),
            },
          }),
        catch: (error) =>
          error instanceof Error && error.name === "NotAllowedError"
            ? new PasskeyCancelledError()
            : new PasskeyError({ message: "Passkey authentication failed" }),
      });

      const result = yield* Effect.tryPromise({
        try: () =>
          verifyAuthentication(
            options.challenge_id,
            credential as unknown as Record<string, unknown>,
          ),
        catch: (error) => {
          if (error && typeof error === "object" && "digest" in error) {
            throw error;
          }
          return new PasskeyError({
            message: "Passkey authentication failed",
          });
        },
      });

      if (!result.success && result.error) {
        return yield* new PasskeyError({ message: result.error });
      }

      closePanel();
      router.refresh();
    }).pipe(
      Effect.catchTag("PasskeyCancelledError", () => Effect.void),
      Effect.catchTag("PasskeyError", (e) =>
        Effect.sync(() =>
          toastManager.add({ title: e.message, type: "error" }),
        ),
      ),
      Effect.ensuring(Effect.sync(() => setIsPasskeyLoading(false))),
      Effect.runPromise,
    );
  };

  const onSubmit = async (data: LoginFormData) => {
    const result = await loginAction(data);

    if (!result.success && result.error) {
      if (result.challengeToken) {
        setChallengeToken(result.challengeToken);
      } else {
        toastManager.add({ title: result.error, type: "error" });
      }
    } else {
      closePanel();
      router.refresh();
    }
  };

  const handleVerify2fa = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!challengeToken) return;

    const codeValue = useBackupCode ? backupCode.trim() : totpCode.trim();
    if (!codeValue) return;

    setIsVerifying(true);
    const result = await verify2faAction({
      challengeToken,
      ...(useBackupCode ? { backupCode: codeValue } : { code: codeValue }),
    });

    if (!result.success && result.error) {
      toastManager.add({ title: result.error, type: "error" });
      setIsVerifying(false);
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
    <AnimatePresence mode="wait" initial={false}>
      {challengeToken ? (
        <m.form
          key="2fa"
          initial={{ opacity: 0, y: 4 }}
          animate={{ opacity: 1, y: 0 }}
          exit={{ opacity: 0, y: -4 }}
          transition={stepTransition}
          onSubmit={handleVerify2fa}
          className="flex flex-col gap-3 p-3"
        >
          <div>
            <p className="font-medium text-sm">
              {useBackupCode
                ? "Enter backup code"
                : "Two-factor authentication"}
            </p>
            <p className="text-muted-foreground text-xs">
              {useBackupCode
                ? "Enter one of your backup codes to sign in."
                : "Enter the 6-digit code from your authenticator app."}
            </p>
          </div>

          <div className="flex items-center gap-3">
            {useBackupCode ? (
              <Field className="flex-1">
                <FieldLabel className="sr-only">Backup code</FieldLabel>
                <Input
                  type="text"
                  autoComplete="off"
                  placeholder="Backup code"
                  value={backupCode}
                  onChange={(e) => setBackupCode(e.target.value)}
                  disabled={isVerifying}
                  autoFocus
                />
              </Field>
            ) : (
              <InputOTP
                maxLength={6}
                pattern={REGEXP_ONLY_DIGITS}
                value={totpCode}
                onChange={setTotpCode}
                disabled={isVerifying}
                autoFocus
              >
                <InputOTPGroup>
                  <InputOTPSlot index={0} />
                  <InputOTPSlot index={1} />
                  <InputOTPSlot index={2} />
                  <InputOTPSlot index={3} />
                  <InputOTPSlot index={4} />
                  <InputOTPSlot index={5} />
                </InputOTPGroup>
              </InputOTP>
            )}
          </div>

          <Toolbar className="justify-between pl-3">
            <div className="flex items-center gap-3 text-muted-foreground text-xs">
              <button
                type="button"
                onClick={() => {
                  setUseBackupCode(!useBackupCode);
                  setTotpCode("");
                  setBackupCode("");
                }}
                className="text-primary underline-offset-4 hover:underline"
              >
                {useBackupCode ? "Use authenticator" : "Use backup code"}
              </button>
              <button
                type="button"
                onClick={() => {
                  setChallengeToken(null);
                  setTotpCode("");
                  setBackupCode("");
                  setUseBackupCode(false);
                }}
                className="text-primary underline-offset-4 hover:underline"
              >
                Back
              </button>
            </div>
            <ToolbarGroup>
              <ToolbarButton
                render={
                  <Button
                    variant="outline"
                    size="sm"
                    type="button"
                    disabled={isPasskeyLoading}
                    onClick={handlePasskeyLogin}
                  >
                    <KeyRoundIcon className="size-3.5" />
                    {isPasskeyLoading ? "Authenticating..." : "Passkey"}
                  </Button>
                }
              />
              <ToolbarButton
                render={
                  <Button
                    size="sm"
                    type="submit"
                    disabled={
                      isVerifying ||
                      (useBackupCode
                        ? !backupCode.trim()
                        : totpCode.length < 6)
                    }
                  >
                    {isVerifying ? "Verifying..." : "Verify"}
                  </Button>
                }
              />
            </ToolbarGroup>
          </Toolbar>
        </m.form>
      ) : (
        <m.form
          key="login"
          initial={{ opacity: 0, y: 4 }}
          animate={{ opacity: 1, y: 0 }}
          exit={{ opacity: 0, y: -4 }}
          transition={stepTransition}
          onSubmit={handleSubmit(onSubmit)}
          className="flex flex-col gap-3 p-3"
        >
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
              <PasswordInput
                placeholder="Password"
                autoComplete="current-password"
                disabled={isSubmitting}
                {...register("password")}
              />
            </Field>
          </div>

          <Toolbar className="justify-between pl-3">
            <div className="flex items-center gap-3 text-muted-foreground text-xs">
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
              <Link
                href="/forgot-password"
                onClick={closePanel}
                className="text-primary underline-offset-4 hover:underline"
              >
                Forgot password?
              </Link>
            </div>
            <ToolbarGroup>
              <ToolbarButton
                render={
                  <Button
                    variant="outline"
                    size="sm"
                    type="button"
                    disabled={isPasskeyLoading}
                    onClick={handlePasskeyLogin}
                  >
                    <KeyRoundIcon className="size-3.5" />
                    {isPasskeyLoading ? "Authenticating..." : "Passkey"}
                  </Button>
                }
              />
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
        </m.form>
      )}
    </AnimatePresence>
  );
}

export function useLoginPanel() {
  const { openPanel, closePanel } = useBottomBar();

  const open = () => openPanel(<LoginPanel />);

  return { open, close: closePanel };
}
