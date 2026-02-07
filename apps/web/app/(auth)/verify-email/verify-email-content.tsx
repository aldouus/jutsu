"use client";

import { CheckCircle2Icon, XCircleIcon } from "lucide-react";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { verifyEmailAction } from "./actions";

export function VerifyEmailContent() {
  const searchParams = useSearchParams();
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

    verifyEmailAction(token).then((result) => {
      if (result.success) {
        setStatus("success");
      } else {
        setStatus("error");
        setErrorMessage(result.error ?? "Verification failed");
      }
    });
  }, [token]);

  if (status === "loading") {
    return <p className="text-muted-foreground text-sm">Verifying email...</p>;
  }

  if (status === "success") {
    return (
      <div className="flex flex-col items-center gap-4">
        <CheckCircle2Icon className="size-12 text-green-600" />
        <h1 className="font-semibold text-2xl">Email verified</h1>
        <p className="text-muted-foreground text-sm">
          Your email has been verified successfully.
        </p>
        <Link
          href="/login"
          className="text-primary text-sm underline-offset-4 hover:underline"
        >
          Sign in
        </Link>
      </div>
    );
  }

  return (
    <div className="flex flex-col items-center gap-4">
      <XCircleIcon className="size-12 text-destructive" />
      <h1 className="font-semibold text-2xl">Verification failed</h1>
      <p className="text-muted-foreground text-sm">{errorMessage}</p>
      <Link
        href="/login"
        className="text-primary text-sm underline-offset-4 hover:underline"
      >
        Back to sign in
      </Link>
    </div>
  );
}
