import type { Metadata } from "next";
import { Suspense } from "react";
import { ResetPasswordForm } from "./reset-password-form";

export const metadata: Metadata = {
  title: "Reset Password - Jutsu",
};

export default function ResetPasswordPage() {
  return (
    <>
      <h1 className="font-semibold text-2xl">Set new password</h1>
      <Suspense>
        <ResetPasswordForm />
      </Suspense>
    </>
  );
}
