import { Effect } from "effect";
import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { getCurrentUser } from "@/lib/auth";

export const metadata: Metadata = {
  title: "Profile Settings",
  description: "Manage your profile settings",
};

async function ProfileContent() {
  await connection();

  const user = await Effect.runPromise(
    getCurrentUser.pipe(Effect.catchAll(() => Effect.succeed(null))),
  );

  if (!user) {
    redirect("/login");
  }

  return (
    <main className="container mx-auto max-w-4xl p-6">
      <h1 className="mb-6 font-semibold text-2xl">Profile Settings</h1>
      <pre className="rounded-lg bg-muted p-4 text-sm">
        {JSON.stringify(user, null, 2)}
      </pre>
    </main>
  );
}

export default function ProfileSettingsPage() {
  return (
    <Suspense fallback={<div className="p-6">Loading profile...</div>}>
      <ProfileContent />
    </Suspense>
  );
}
