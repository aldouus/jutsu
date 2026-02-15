"use client";

import { CheckCircleIcon, XCircleIcon } from "lucide-react";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { verifyAdditionalEmailAction } from "./actions";

export function VerifyEmailContent() {
  const searchParams = useSearchParams();
  const router = useRouter();
  const token = searchParams.get("token");
  const [status, setStatus] = useState<"loading" | "success" | "error">(
    token ? "loading" : "error",
  );
  const [errorMessage, setErrorMessage] = useState(
    token ? "" : "Missing verification token",
  );
  const verifiedRef = useRef(false);

  useEffect(() => {
    if (!token || verifiedRef.current) return;
    verifiedRef.current = true;

    verifyAdditionalEmailAction(token).then((result) => {
      if (result.success) {
        setStatus("success");
        setTimeout(() => {
          router.push("/settings/profile");
        }, 2000);
      } else {
        setStatus("error");
        setErrorMessage(result.error ?? "Verification failed");
      }
    });
  }, [token, router]);

  if (status === "loading") {
    return (
      <main className="container mx-auto flex max-w-md flex-col items-center gap-4 p-12">
        <div className="size-8 animate-spin rounded-full border-2 border-muted border-t-primary" />
        <p className="text-muted-foreground text-sm">Verifying email...</p>
      </main>
    );
  }

  if (status === "success") {
    return (
      <main className="container mx-auto flex max-w-md flex-col items-center gap-4 p-12">
        <CheckCircleIcon className="size-12 text-green-600" />
        <h1 className="font-semibold text-2xl">Email verified</h1>
        <p className="text-muted-foreground text-sm">
          Your email has been verified. Redirecting to settings...
        </p>
        <Link
          href="/settings/profile"
          className="text-primary text-sm underline-offset-4 hover:underline"
        >
          Go to profile settings
        </Link>
      </main>
    );
  }

  return (
    <main className="container mx-auto flex max-w-md flex-col items-center gap-4 p-12">
      <XCircleIcon className="size-12 text-destructive" />
      <h1 className="font-semibold text-2xl">Verification failed</h1>
      <p className="text-muted-foreground text-sm">{errorMessage}</p>
      <Link
        href="/settings/profile"
        className="text-primary text-sm underline-offset-4 hover:underline"
      >
        Back to profile settings
      </Link>
    </main>
  );
}
