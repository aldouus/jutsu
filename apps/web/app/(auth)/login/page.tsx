import { Effect } from "effect";
import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { getSession } from "@/lib/auth";
import { LoginForm } from "./login-form";

export const metadata: Metadata = {
  title: "Sign In - Jutsu",
  description: "Sign in to your Jutsu account",
};

async function LoginContent() {
  await connection();
  const session = await Effect.runPromise(getSession);

  if (session) {
    redirect("/");
  }

  return (
    <>
      <div className="flex flex-col gap-2 text-center">
        <h1 className="font-semibold text-2xl tracking-tight">Welcome back</h1>
        <p className="text-muted-foreground text-sm">
          Enter your credentials to sign in to your account
        </p>
      </div>
      <LoginForm />
    </>
  );
}

export default function LoginPage() {
  return (
    <Suspense fallback={null}>
      <LoginContent />
    </Suspense>
  );
}
