import { Effect } from "effect";
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { getRepositoryBySlug } from "@/lib/dal/repos/repository";
import { RepoSettingsForm } from "./repo-settings-form";

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
  }>;
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { username, repo } = await params;
  return {
    title: `Settings · ${username}/${repo}`,
    description: `Repository settings for ${username}/${repo}`,
  };
}

async function SettingsContent({ params }: PageProps) {
  await connection();
  const { username, repo } = await params;

  const repository = await Effect.runPromise(
    getRepositoryBySlug(username, repo).pipe(
      Effect.catchTag("ApiError", (e) => {
        if (e.status === 404) {
          notFound();
        }
        return Effect.fail(e);
      }),
    ),
  );

  return <RepoSettingsForm repository={repository} ownerUsername={username} />;
}

function SettingsLoading() {
  return (
    <div className="space-y-10">
      <div className="space-y-4">
        <div className="h-5 w-24 animate-pulse rounded bg-muted" />
        <div className="h-10 animate-pulse rounded bg-muted" />
        <div className="h-10 animate-pulse rounded bg-muted" />
        <div className="h-10 animate-pulse rounded bg-muted" />
      </div>
    </div>
  );
}

export default function RepoSettingsPage({ params }: PageProps) {
  return (
    <Suspense fallback={<SettingsLoading />}>
      <SettingsContent params={params} />
    </Suspense>
  );
}
