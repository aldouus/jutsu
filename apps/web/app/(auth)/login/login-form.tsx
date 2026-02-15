"use client";

import { effectTsResolver } from "@hookform/resolvers/effect-ts";
import type { AuthenticatorTransportFuture } from "@simplewebauthn/browser";
import { startAuthentication } from "@simplewebauthn/browser";
import { Effect } from "effect";
import { KeyRoundIcon } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { useForm } from "react-hook-form";
import { REGEXP_ONLY_DIGITS } from "input-otp";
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
import { PasskeyCancelledError, PasskeyError } from "@/lib/auth/errors";
import {
  getAuthenticationOptions,
  verifyAuthentication,
} from "@/lib/auth/passkey";
import { loginAction, verify2faAction } from "../actions";
import { type LoginFormData, LoginSchema } from "../schemas";

export function LoginForm() {
  const [challengeToken, setChallengeToken] = useState<string | null>(null);
  const [totpCode, setTotpCode] = useState("");
  const [backupCode, setBackupCode] = useState("");
  const [useBackupCode, setUseBackupCode] = useState(false);
  const [isVerifying, setIsVerifying] = useState(false);
  const [isPasskeyLoading, setIsPasskeyLoading] = useState(false);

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

  const {
    register,
    handleSubmit,
    formState: { isSubmitting },
  } = useForm<LoginFormData>({
    resolver: effectTsResolver(LoginSchema),
  });

  const onSubmit = async (data: LoginFormData) => {
    const result = await loginAction(data);

    if (!result.success && result.error) {
      if (result.challengeToken) {
        setChallengeToken(result.challengeToken);
      } else {
        toastManager.add({ title: result.error, type: "error" });
      }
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
    }
    setIsVerifying(false);
  };

  if (challengeToken) {
    return (
      <form onSubmit={handleVerify2fa} className="w-full max-w-sm space-y-4">
        <p className="text-center text-muted-foreground text-sm">
          {useBackupCode
            ? "Enter one of your backup codes."
            : "Enter the code from your authenticator app."}
        </p>

        {useBackupCode ? (
          <Field>
            <FieldLabel>Backup code</FieldLabel>
            <Input
              type="text"
              autoComplete="off"
              placeholder="ABCD1234"
              value={backupCode}
              onChange={(e) => setBackupCode(e.target.value)}
              disabled={isVerifying}
              autoFocus
            />
          </Field>
        ) : (
          <Field>
            <FieldLabel>Authentication code</FieldLabel>
            <InputOTP
              maxLength={6}
              pattern={REGEXP_ONLY_DIGITS}
              value={totpCode}
              onChange={setTotpCode}
              disabled={isVerifying}
              autoFocus
              autoComplete="one-time-code"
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
          </Field>
        )}

        <Button
          type="submit"
          className="w-full"
          disabled={
            isVerifying ||
            (useBackupCode ? !backupCode.trim() : totpCode.length < 6)
          }
        >
          {isVerifying ? "Verifying..." : "Verify"}
        </Button>

        <div className="relative flex items-center py-1">
          <div className="flex-1 border-t" />
          <span className="px-3 text-muted-foreground text-xs">or</span>
          <div className="flex-1 border-t" />
        </div>

        <Button
          type="button"
          variant="outline"
          className="w-full"
          disabled={isPasskeyLoading}
          onClick={handlePasskeyLogin}
        >
          <KeyRoundIcon className="size-4" />
          {isPasskeyLoading ? "Authenticating..." : "Use a passkey"}
        </Button>

        <button
          type="button"
          onClick={() => {
            setUseBackupCode(!useBackupCode);
            setTotpCode("");
            setBackupCode("");
          }}
          className="w-full text-center text-muted-foreground text-sm underline-offset-4 hover:text-primary hover:underline"
        >
          {useBackupCode
            ? "Use authenticator code instead"
            : "Use a backup code instead"}
        </button>

        <button
          type="button"
          onClick={() => {
            setChallengeToken(null);
            setTotpCode("");
            setBackupCode("");
            setUseBackupCode(false);
          }}
          className="w-full text-center text-muted-foreground text-sm underline-offset-4 hover:text-primary hover:underline"
        >
          Back to sign in
        </button>
      </form>
    );
  }

  return (
    <form
      onSubmit={handleSubmit(onSubmit)}
      className="w-full max-w-sm space-y-4"
    >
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
          placeholder="Enter your password"
          autoComplete="current-password"
          disabled={isSubmitting}
          {...register("password")}
        />
      </Field>

      <Button type="submit" className="w-full" disabled={isSubmitting}>
        {isSubmitting ? "Signing in..." : "Sign in"}
      </Button>

      <div className="relative flex items-center py-1">
        <div className="flex-1 border-t" />
        <span className="px-3 text-muted-foreground text-xs">or</span>
        <div className="flex-1 border-t" />
      </div>

      <Button
        type="button"
        variant="outline"
        className="w-full"
        disabled={isPasskeyLoading}
        onClick={handlePasskeyLogin}
      >
        <KeyRoundIcon className="size-4" />
        {isPasskeyLoading ? "Authenticating..." : "Sign in with passkey"}
      </Button>

      <div className="flex flex-col items-center gap-2 text-sm">
        <Link
          href="/forgot-password"
          className="text-muted-foreground underline-offset-4 hover:text-primary hover:underline"
        >
          Forgot your password?
        </Link>
        <p className="text-muted-foreground">
          Don&apos;t have an account?{" "}
          <Link
            href="/register"
            className="text-primary underline-offset-4 hover:underline"
          >
            Sign up
          </Link>
        </p>
      </div>
    </form>
  );
}
