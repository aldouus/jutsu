import { Effect } from "effect";
import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import { extractRateLimitError, type RateLimitError } from "@/lib/api/client";
import { query } from "@/lib/api/runner";
import { getCurrentUser } from "@/lib/auth";
import { getAuthHeaders } from "@/lib/auth/server";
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

interface UserEmailData {
  id: string;
  email: string;
  verified: boolean;
  is_primary: boolean;
  created_at: string;
}

const fetchUserWithAvatar = (userId: string) =>
  query((client) =>
    client.GET("/users/{id}", { params: { path: { id: userId } } }),
  ).pipe(
    Effect.map(unwrapUserResponse),
    Effect.catchAll(() => Effect.succeed(null)),
  );

const fetchUserEmails = () =>
  query((client) => client.GET("/auth/emails")).pipe(
    Effect.map((res) => {
      const data = res as { emails?: UserEmailData[] };
      return data.emails ?? [];
    }),
    Effect.catchAll(() => Effect.succeed([] as UserEmailData[])),
  );

async function fetchShowPrivateContributions(userId: string): Promise<boolean> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const headers = yield* getAuthHeaders;
      const apiUrl =
        process.env.API_URL ||
        process.env.NEXT_PUBLIC_API_URL ||
        "http://jutsu.local/api";

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/users/${userId}/preferences`, {
          headers: { Authorization: headers.Authorization ?? "" },
          cache: "no-store",
        }),
      );

      if (!response.ok) return yield* Effect.fail("fetch failed");

      const json = yield* Effect.tryPromise(() => response.json());
      return json.data?.show_private_contributions as boolean;
    }),
  );

  if (result._tag === "Success" && typeof result.value === "boolean") {
    return result.value;
  }

  return false;
}

async function ProfileContent() {
  await connection();

  let rateLimitError: RateLimitError | null = null;

  const user = await Effect.runPromise(
    getCurrentUser.pipe(Effect.catchAll(() => Effect.succeed(null))),
  );

  if (!user) {
    redirect("/login");
  }

  const userId = user.id ?? "";

  const [fullUser, showPrivateContributions, fetchedEmails] = await Promise.all(
    [
      Effect.runPromise(
        fetchUserWithAvatar(userId).pipe(
          Effect.catchAll((e) => {
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.succeed(null);
          }),
        ),
      ),
      fetchShowPrivateContributions(userId),
      Effect.runPromise(fetchUserEmails()),
    ],
  );

  const userEmail = user.email ?? "";
  const emailInList = fetchedEmails.some((e) => e.email === userEmail);
  const emails =
    emailInList || !userEmail
      ? fetchedEmails
      : [
          {
            id: `primary-${userId}`,
            email: userEmail,
            verified: true,
            is_primary: true,
            created_at: "",
          },
          ...fetchedEmails,
        ];

  const avatarUrl =
    fullUser?.avatar_urls?.["512"] ?? fullUser?.avatar_urls?.["64"];

  return (
    <>
      <RateLimitToast error={rateLimitError} />
      <ProfileSettingsClient
        user={{
          id: userId,
          username: user.username ?? "",
          email: user.email ?? "",
          firstName: user.first_name ?? "",
          lastName: user.last_name ?? "",
          avatarUrl,
          totpEnabled: user.totp_enabled ?? false,
        }}
        showPrivateContributions={showPrivateContributions}
        emails={emails}
      />
    </>
  );
}

function ProfileSkeleton() {
  return (
    <main className="container mx-auto max-w-2xl px-6 py-10">
      <div className="mb-10 h-8 w-48 animate-pulse rounded bg-muted" />
      <div className="space-y-10">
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
