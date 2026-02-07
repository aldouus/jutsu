import type { Metadata } from "next";
import { Suspense } from "react";
import { VerifyEmailContent } from "./verify-email-content";

export const metadata: Metadata = {
  title: "Verify Email - Jutsu",
};

export default function VerifyEmailPage() {
  return (
    <Suspense
      fallback={
        <p className="text-muted-foreground text-sm">Verifying email...</p>
      }
    >
      <VerifyEmailContent />
    </Suspense>
  );
}
