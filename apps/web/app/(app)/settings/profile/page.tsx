import { Effect } from "effect";
import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import {
  type RateLimitError,
  extractRateLimitError,
} from "@/lib/api/client";
import { query } from "@/lib/api/runner";
import { getCurrentUser } from "@/lib/auth";
import { ProfileSettingsClient } from "./profile-settings-client";

export const metadata: Metadata = {
  title: "Profile Settings",
  description: "Manage your profile settings",
};

interface UserWithAvatar {
  avatar_urls?: { [key: string]: string };
  first_name?: string;
  last_name?: string;
  username?: string;
  id?: string;
  totp_enabled?: boolean;
}

function unwrapUserResponse(response: unknown): UserWithAvatar | null {
  if (!response) return null;
  const data = response as { data?: UserWithAvatar } | UserWithAvatar;
  if ("data" in data && data.data) {
    return data.data;
  }
  return data as UserWithAvatar;
}

const fetchUserWithAvatar = (userId: string) =>
  query((client) =>
    client.GET("/users/{id}", { params: { path: { id: userId } } }),
  ).pipe(
    Effect.map(unwrapUserResponse),
    Effect.catchAll(() => Effect.succeed(null)),
  );

async function ProfileContent() {
  await connection();

  let rateLimitError: RateLimitError | null = null;

  const user = await Effect.runPromise(
    getCurrentUser.pipe(Effect.catchAll(() => Effect.succeed(null))),
  );

  if (!user) {
    redirect("/login");
  }

  const fullUser = await Effect.runPromise(
    fetchUserWithAvatar(user.id ?? "").pipe(
      Effect.catchAll((e) => {
        const rateLimit = extractRateLimitError(e);
        if (rateLimit) rateLimitError = rateLimit;
        return Effect.succeed(null);
      }),
    ),
  );
  const avatarUrl =
    fullUser?.avatar_urls?.["512"] ?? fullUser?.avatar_urls?.["64"];

  return (
    <>
      <RateLimitToast error={rateLimitError} />
      <ProfileSettingsClient
        user={{
          id: user.id ?? "",
          username: user.username ?? "",
          email: user.email ?? "",
          firstName: user.first_name ?? "",
          lastName: user.last_name ?? "",
          avatarUrl,
          totpEnabled: fullUser?.totp_enabled ?? false,
        }}
      />
    </>
  );
}

function ProfileSkeleton() {
  return (
    <main className="container mx-auto max-w-2xl p-6">
      <div className="mb-8 h-8 w-48 animate-pulse rounded bg-muted" />
      <div className="space-y-6">
        <div className="flex items-center gap-4">
          <div className="size-20 animate-pulse rounded-full bg-muted" />
          <div className="h-10 w-32 animate-pulse rounded bg-muted" />
        </div>
        <div className="space-y-4">
          <div className="h-10 animate-pulse rounded bg-muted" />
          <div className="h-10 animate-pulse rounded bg-muted" />
          <div className="h-10 animate-pulse rounded bg-muted" />
        </div>
      </div>
    </main>
  );
}

export default function ProfileSettingsPage() {
  return (
    <Suspense fallback={<ProfileSkeleton />}>
      <ProfileContent />
    </Suspense>
  );
}
