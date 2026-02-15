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
        <main className="container mx-auto flex max-w-md flex-col items-center gap-4 p-12">
          <div className="size-8 animate-spin rounded-full border-2 border-muted border-t-primary" />
          <p className="text-muted-foreground text-sm">Verifying email...</p>
        </main>
      }
    >
      <VerifyEmailContent />
    </Suspense>
  );
}
