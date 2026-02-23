import { Effect } from "effect";
import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { getCurrentUser } from "@/lib/auth";
import { getAuthHeaders } from "@/lib/auth/server";
import type { BottomBarDisplayMode } from "@/lib/types/preferences";
import { AppearanceSettingsClient } from "./appearance-client";

export const metadata: Metadata = {
  title: "Appearance Settings",
  description: "Customize the appearance of your workspace",
};

async function fetchDisplayMode(userId: string): Promise<BottomBarDisplayMode> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const headers = yield* getAuthHeaders;
      const apiUrl =
        process.env.API_URL ||
        process.env.NEXT_PUBLIC_API_URL ||
        "http://jutsu.local/api";

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/users/${userId}/preferences`, {
          headers: {
            Authorization: headers.Authorization ?? "",
          },
          cache: "no-store",
        }),
      );

      if (!response.ok) {
        return yield* Effect.fail("fetch failed");
      }

      const json = yield* Effect.tryPromise(() => response.json());
      return json.data?.bottom_bar_display_mode as BottomBarDisplayMode;
    }),
  );

  if (result._tag === "Success" && result.value) {
    return result.value;
  }

  return "text_and_icons";
}

async function AppearanceContent() {
  await connection();

  const user = await Effect.runPromise(
    getCurrentUser.pipe(Effect.catchAll(() => Effect.succeed(null))),
  );

  if (!user) {
    redirect("/login");
  }

  const currentMode = await fetchDisplayMode(user.id ?? "");

  return (
    <AppearanceSettingsClient
      userId={user.id ?? ""}
      currentMode={currentMode}
    />
  );
}

function AppearanceSkeleton() {
  return (
    <main className="container mx-auto max-w-2xl p-6">
      <div className="mb-8 h-8 w-48 animate-pulse rounded bg-muted" />
      <div className="space-y-6">
        <div className="h-6 w-64 animate-pulse rounded bg-muted" />
        <div className="h-12 animate-pulse rounded bg-muted" />
        <div className="space-y-3">
          <div className="h-16 animate-pulse rounded bg-muted" />
          <div className="h-16 animate-pulse rounded bg-muted" />
          <div className="h-16 animate-pulse rounded bg-muted" />
        </div>
      </div>
    </main>
  );
}

export default function AppearanceSettingsPage() {
  return (
    <Suspense fallback={<AppearanceSkeleton />}>
      <AppearanceContent />
    </Suspense>
  );
}
