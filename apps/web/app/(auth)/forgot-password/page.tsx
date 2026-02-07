import type { Metadata } from "next";
import { ForgotPasswordForm } from "./forgot-password-form";

export const metadata: Metadata = {
  title: "Forgot Password - Jutsu",
};

export default function ForgotPasswordPage() {
  return (
    <>
      <h1 className="font-semibold text-2xl">Reset your password</h1>
      <p className="text-center text-muted-foreground text-sm">
        Enter your email address and we&apos;ll send you a reset link.
      </p>
      <ForgotPasswordForm />
    </>
  );
}
